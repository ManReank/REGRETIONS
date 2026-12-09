#!/usr/bin/env python3
"""Memasang aset idle (assets/characters/IDLE) ke semua karakter dan NPC.

Jalankan dari folder root proyek:
    python3 scripts/tools/build_idle_frames.py

Yang dilakukan:
1. Membaca sheet idle asli (tidak diubah) lalu mengekspor strip yang sudah
   dinormalkan ke assets/characters/idle_frames/<karakter>_idle_<arah>.png.
   Sheet raksasa (sampai 15360 px) diperkecil ke sel maksimal 256 px supaya
   tidak melebihi batas tekstur GPU Android.
2. Mengganti animasi idle_down/up/left/right di *_frames.tres dengan animasi
   idle baru (berulang). Animasi walk_* tidak disentuh.
3. Menghitung pengali skala + offset kaki supaya idle baru tampil dengan
   tinggi dan posisi kaki yang sama seperti sprite idle lama. Hasilnya ditulis
   ke scripts/tools/idle_fit.json.

CATATAN: nama file asli "kanan" dan "kiri" tertukar. File "kanan" sebenarnya
menghadap KIRI layar dan "kiri" menghadap KANAN layar, jadi dipetakan
berdasarkan arah hadap sebenarnya.
"""
import json
import os
import re
import statistics

from PIL import Image

SRC = "assets/characters/IDLE"
OUT = "assets/characters/idle_frames"
OUT_RES = "res://assets/characters/idle_frames"
IDLE_FPS = 6.0
MAX_CELL = 256
ALPHA = 16

# karakter -> (folder sumber, {arah game: nama file}, tres, sheet lama)
CHARACTERS = {
    "eira": ("EIRA IDLE", {
        "down": "idle depan.png", "up": "idle belakang.png",
        "left": "idle kanan.png", "right": "idle kiri.png"},
        "scenes/eira/eira_frames.tres", "assets/characters/CHR-01_Eira.png"),
    "suami": ("SUAMI IDLE", {
        "down": "idle depan.png", "up": "idle belakang.png",
        "left": "kanan.png", "right": "kiri.png"},
        "scenes/npc/suami_frames.tres", "assets/characters/CHR-01_Suami Eira.png"),
    "diri_masa_lalu": ("DIRI MASA LALU IDLE", {
        "down": "idle depan.png", "up": "idle belakang.png",
        "left": "idle kanan.png", "right": "idle kiri.png"},
        "scenes/npc/diri_masa_lalu_frames.tres",
        "assets/characters/CHR-01_Diri Masa Lalu.png"),
    "anak": ("ANAK IDLE", {
        "down": "depan.png", "up": "belakang.png",
        "left": "kanan.png", "right": "kiri.png"},
        "scenes/npc/anak_frames.tres", "assets/characters/CHR-01_Anak.png"),
}
DIRS = ["down", "up", "left", "right"]

# Eira: sprite lama diatur oleh scripts/player/eira.gd
EIRA_BASE_SCALE = 0.15
EIRA_FEET = {"down": -546, "up": -502, "left": -509, "right": -437}
# NPC: skala dan offset dari scene (satu nilai untuk semua arah)
NPC_BASE = {"suami": (0.12, -419.0), "diri_masa_lalu": (0.105, -436.5),
            "anak": (0.107, -299.0)}


def split_frames(im):
    w, h = im.size
    cols, rows = (3, 3) if w == h else (w // h, 1)
    fw, fh = w // cols, h // rows
    return [im.crop((c * fw, r * fh, (c + 1) * fw, (r + 1) * fh))
            for r in range(rows) for c in range(cols)]


def normalize(frames):
    """Perkecil sel > MAX_CELL. Nearest jika ini upscale bersih, Lanczos jika tidak."""
    fw = frames[0].size[0]
    if fw <= MAX_CELL:
        return frames
    for n in (128, 256):
        probe = frames[0].resize((n, n), Image.NEAREST).resize(frames[0].size, Image.NEAREST)
        if probe.tobytes() == frames[0].tobytes():
            return [f.resize((n, n), Image.NEAREST) for f in frames]
    return [f.resize((MAX_CELL, MAX_CELL), Image.LANCZOS) for f in frames]


def bbox(im):
    return im.getchannel("A").point(lambda a: 255 if a > ALPHA else 0).getbbox()


def parse_tres(path):
    text = open(path, encoding="utf-8").read()
    regions = {}
    for m in re.finditer(r'\[sub_resource type="AtlasTexture" id="(\w+)"\]\n'
                         r'atlas = ExtResource\("\w+"\)\n'
                         r'region = Rect2\(([\d., -]+)\)', text):
        regions[m.group(1)] = tuple(int(float(v)) for v in m.group(2).split(","))
    anims = re.findall(r'\{\n"frames": \[(.*?)\],\n"loop": (\w+),\n"name": &"(\w+)",\n"speed": ([\d.]+)\n\}',
                       text, re.S)
    return text, regions, anims


# Region idle LAMA (x, y, lebar, tinggi) di sheet CHR-01_*.png. Disimpan di sini
# karena setelah dipatch, *_frames.tres tidak lagi memuat idle lama. Suami tidak
# punya idle_right lama, jadi dipakai region idle_left sebagai acuan ukuran.
OLD_IDLE = {
    "eira": {"down": (0, 0, 600, 1400), "up": (0, 1400, 600, 1400),
             "left": (1200, 2800, 600, 1400), "right": (0, 4200, 600, 1400)},
    "suami": {"down": (92, 171, 318, 838), "up": (118, 1172, 308, 838),
              "left": (991, 2103, 188, 838), "right": (991, 2103, 188, 838)},
    "diri_masa_lalu": {"down": (160, 278, 286, 873), "up": (164, 1284, 290, 873),
                       "left": (985, 2369, 254, 873), "right": (177, 3391, 248, 873)},
    "anak": {"down": (160, 400, 252, 598), "up": (196, 1365, 262, 598),
             "left": (978, 3308, 288, 598), "right": (183, 2330, 288, 598)},
}


def patch_tres(path, char, strips):
    text, _, anims = parse_tres(path)
    # buang sisa build lama
    text = re.sub(r'\[ext_resource type="Texture2D" path="%s/%s_idle_\w+\.png" id="idle_tex_\w+"\]\n'
                  % (re.escape(OUT_RES), char), "", text)
    text = re.sub(r'\[sub_resource type="AtlasTexture" id="Idle_\w+"\]\natlas = ExtResource\("idle_tex_\w+"\)\n'
                  r'region = Rect2\([\d., -]+\)\n\n', "", text)
    ext, subs, new_entries = [], [], {}
    for d in DIRS:
        n, cell = strips[d]
        tex_id = "idle_tex_" + d
        ext.append('[ext_resource type="Texture2D" path="%s/%s_idle_%s.png" id="%s"]'
                   % (OUT_RES, char, d, tex_id))
        frame_refs = []
        for i in range(n):
            sid = "Idle_%s_%d" % (d, i)
            subs.append('[sub_resource type="AtlasTexture" id="%s"]\natlas = ExtResource("%s")\n'
                        'region = Rect2(%d, 0, %d, %d)\n' % (sid, tex_id, i * cell[0], cell[0], cell[1]))
            frame_refs.append('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % sid)
        new_entries["idle_" + d] = (",\n".join(frame_refs), "true", "idle_" + d, str(IDLE_FPS))
    # sisipkan ext_resource setelah ext_resource terakhir, sub_resource sebelum [resource]
    last_ext = list(re.finditer(r'\[ext_resource [^\n]*\]\n', text))[-1]
    text = text[:last_ext.end()] + "\n".join(ext) + "\n" + text[last_ext.end():]
    text = text.replace("[resource]\n", "\n".join(subs) + "\n[resource]\n", 1)
    entries = []
    for frames, loop, name, speed in anims:
        entries.append(new_entries.pop(name, (frames, loop, name, speed)))
    entries += list(new_entries.values())  # idle yang belum ada (mis. Suami idle_right)
    body = ", ".join('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}' % e
                     for e in entries)
    text = text.rstrip() + "\n"
    text = re.sub(r"animations = \[.*\]\n$", lambda _: "animations = [" + body + "]\n", text, flags=re.S)
    open(path, "w", encoding="utf-8", newline="\n").write(text)


def main():
    os.makedirs(OUT, exist_ok=True)
    fit = {}
    for char, (folder, files, tres, old_sheet) in CHARACTERS.items():
        sheet = Image.open(old_sheet).convert("RGBA")
        strips, fit[char] = {}, {}
        for d in DIRS:
            frames = normalize(split_frames(Image.open(os.path.join(SRC, folder, files[d])).convert("RGBA")))
            cw, ch = frames[0].size
            strip = Image.new("RGBA", (cw * len(frames), ch))
            for i, f in enumerate(frames):
                strip.paste(f, (i * cw, 0))
            strip.save("%s/%s_idle_%s.png" % (OUT, char, d))
            strips[d] = (len(frames), (cw, ch))

            boxes = [bbox(f) for f in frames]
            nb = [statistics.median(b[i] for b in boxes) for i in range(4)]
            nh, ncx, nby = nb[3] - nb[1], (nb[0] + nb[2]) / 2, nb[3]

            x, y, w, h = OLD_IDLE[char][d]
            ob = bbox(sheet.crop((x, y, x + w, y + h)))
            oh, ocx, oby = ob[3] - ob[1], (ob[0] + ob[2]) / 2, ob[3]
            base_scale, oy_old = ((EIRA_BASE_SCALE, EIRA_FEET[d]) if char == "eira" else NPC_BASE[char])
            k = oh / nh
            fit[char][d] = {
                "scale_mult": round(k, 4),
                "offset": [round((ocx - w / 2) / k - (ncx - cw / 2), 2),
                           round((oby - h / 2 + oy_old) / k - (nby - ch / 2), 2)],
            }
        patch_tres(tres, char, strips)
    json.dump(fit, open("scripts/tools/idle_fit.json", "w"), indent=2)
    print(json.dumps(fit, indent=2))


if __name__ == "__main__":
    main()
