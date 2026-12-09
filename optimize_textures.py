#!/usr/bin/env python3
"""Perkecil texture raksasa tanpa mengubah tampilan/ukuran di game.

Jalankan dari root project (Godot editor DITUTUP):
    python3 optimize_textures.py

- Texture polos (lantai, dinding, lorong): dikecilkan, scale node dikalikan faktor.
- Sprite sheet / UI atlas: tiap AtlasTexture dipotong jadi PNG sendiri pada
  resolusi ASLI (ukuran piksel tidak berubah, jadi kode/layout aman).
- File asli tidak disentuh. Scene yang diubah dibackup ke /tmp/optimize_backup.
"""
import glob, os, re, shutil, sys
from PIL import Image

Image.MAX_IMAGE_PIXELS = None
OUT = "assets/optimized"
BACKUP = "/tmp/optimize_backup"

PLAIN = {  # path : pembagi ukuran
    "assets/environment/Preview Floor Tileset 24 x 36.png": 3,
    "assets/environment/derived/Pagar Kanan.png": 4,
    "assets/environment/derived/Pagar Kiri.png": 4,
    "assets/environment/derived/LORONG GABUNGAN)-pixel-snapper-export.png": 2,
}
SHEETS = [
    "assets/characters/CHR-01_Anak.png",
    "assets/characters/CHR-01_Diri Masa Lalu.png",
    "assets/characters/CHR-01_Eira.png",
    "assets/characters/CHR-01_Suami Eira.png",
    "assets/characters/Sprite_EIRA - Diagonal.png",
    "assets/ui/UI.png",
]

EXT_RE = re.compile(r'^\[ext_resource [^\]]*\]$')
ID_RE = re.compile(r'\sid="([^"]+)"')
PATH_RE = re.compile(r'path="res://([^"]+)"')
_img_cache = {}


def img(path):
    if path not in _img_cache:
        _img_cache[path] = Image.open(path).convert("RGBA")
    return _img_cache[path]


def slug(s):
    return re.sub(r'[^A-Za-z0-9]+', '_', s).strip('_')


def nums(line):
    inner = line[line.index("(") + 1:line.rindex(")")]
    return [float(v) for v in inner.split(",")]


def fmt(v):
    r = round(v, 6)
    return str(int(r)) if r == int(r) else repr(r)


def process(path):
    text = open(path, encoding="utf-8").read()
    lines = text.split("\n")
    changed = False

    # ---- peta ext_resource ----
    ext = {}  # id -> (index baris, path)
    for i, ln in enumerate(lines):
        if EXT_RE.match(ln):
            pm, im = PATH_RE.search(ln), ID_RE.search(ln)
            if pm and im:
                ext[im.group(1)] = (i, pm.group(1))

    # ---- A) texture polos ----
    plain_ids = {}
    for rid, (i, p) in ext.items():
        if p in PLAIN:
            k = PLAIN[p]
            new_rel = f"{OUT}/{slug(os.path.splitext(os.path.basename(p))[0])}.png"
            if not os.path.exists(new_rel):
                im = img(p)
                os.makedirs(OUT, exist_ok=True)
                im.resize((im.width // k, im.height // k), Image.LANCZOS).save(new_rel)
                print(f"  dikecilkan: {p} -> {new_rel} ({im.width}x{im.height} -> {im.width//k}x{im.height//k})")
            ln = re.sub(r'\s*uid="[^"]*"', '', lines[i])
            ln = re.sub(r'path="[^"]*"', f'path="res://{new_rel}"', ln)
            lines[i] = ln
            plain_ids[rid] = k
            changed = True

    if plain_ids:
        # cari blok node yang memakai texture tsb
        starts = [i for i, ln in enumerate(lines) if ln.startswith("[")] + [len(lines)]
        for a, b in zip(starts, starts[1:]):
            if not lines[a].startswith("[node"):
                continue
            tex_idx, k = None, None
            for j in range(a + 1, b):
                m = re.match(r'texture = ExtResource\("([^"]+)"\)', lines[j])
                if m and m.group(1) in plain_ids:
                    tex_idx, k = j, plain_ids[m.group(1)]
            if tex_idx is None:
                continue
            if 'type="Sprite2D"' not in lines[a]:
                print(f"  PERINGATAN: node bukan Sprite2D, cek manual: {lines[a]} di {path}")
                continue
            scale_idx = off_idx = None
            for j in range(a + 1, b):
                if lines[j].startswith("scale = Vector2("):
                    scale_idx = j
                if lines[j].startswith("offset = Vector2("):
                    off_idx = j
                if lines[j].startswith("region_enabled = true"):
                    print(f"  PERINGATAN: region_rect terdeteksi, cek manual: {lines[a]}")
            if scale_idx is not None:
                x, y = nums(lines[scale_idx])[:2]
                lines[scale_idx] = f"scale = Vector2({fmt(x*k)}, {fmt(y*k)})"
            else:
                lines.insert(tex_idx, f"scale = Vector2({k}, {k})")
                # sisip menggeser indeks; hentikan loop dan ulangi file ini
                return process_text_again(path, lines, True)
            if off_idx is not None:
                x, y = nums(lines[off_idx])[:2]
                lines[off_idx] = f"offset = Vector2({fmt(x/k)}, {fmt(y/k)})"

    # ---- B) sprite sheet -> potongan per region ----
    sheet_ids = {rid: p for rid, (i, p) in ext.items() if p in SHEETS}
    new_ext = []
    if sheet_ids:
        starts = [i for i, ln in enumerate(lines) if ln.startswith("[")] + [len(lines)]
        made = {}
        for a, b in zip(starts, starts[1:]):
            if not lines[a].startswith("[sub_resource type=\"AtlasTexture\""):
                continue
            at_idx = reg_idx = None
            rid = None
            for j in range(a + 1, b):
                m = re.match(r'atlas = ExtResource\("([^"]+)"\)', lines[j])
                if m and m.group(1) in sheet_ids:
                    at_idx, rid = j, m.group(1)
                if lines[j].startswith("region = Rect2("):
                    reg_idx = j
            if at_idx is None or reg_idx is None:
                continue
            x, y, w, h = nums(lines[reg_idx])[:4]
            sheet = sheet_ids[rid]
            stem = slug(os.path.splitext(os.path.basename(sheet))[0])
            fn = f"{OUT}/atlas/{stem}/{int(x)}_{int(y)}_{int(w)}_{int(h)}.png"
            new_id = f"opt_{stem}_{int(x)}_{int(y)}_{int(w)}_{int(h)}"
            k = 1
            while max(w, h) / k > 4096:
                k += 1
            if k > 1:
                # potongan masih >4096 px: kecilkan (aman untuk TextureRect yang di-stretch)
                w2, h2 = int(w) // k, int(h) // k
                fn = f"{OUT}/atlas/{stem}/{int(x)}_{int(y)}_{int(w)}_{int(h)}_div{k}.png"
                new_id += f"_div{k}"
                print(f"  PERINGATAN: potongan {int(w)}x{int(h)} dikecilkan /{k} ({lines[a]}); pastikan node-nya di-stretch")
            else:
                w2, h2 = int(w), int(h)
            if not os.path.exists(fn):
                os.makedirs(os.path.dirname(fn), exist_ok=True)
                c = img(sheet).crop((int(x), int(y), int(x + w), int(y + h)))
                if k > 1:
                    c = c.resize((w2, h2), Image.LANCZOS)
                c.save(fn)
            if new_id not in made:
                made[new_id] = fn
                new_ext.append(f'[ext_resource type="Texture2D" path="res://{fn}" id="{new_id}"]')
            lines[at_idx] = f'atlas = ExtResource("{new_id}")'
            lines[reg_idx] = f"region = Rect2(0, 0, {w2}, {h2})"
            changed = True

        if new_ext:
            last_ext = max(i for i, ln in enumerate(lines) if EXT_RE.match(ln))
            lines[last_ext + 1:last_ext + 1] = new_ext
            # buang ext_resource sheet lama kalau tidak dipakai lagi
            body = "\n".join(l for l in lines if not EXT_RE.match(l))
            lines = [l for l in lines if not (
                EXT_RE.match(l) and (m := ID_RE.search(l)) and m.group(1) in sheet_ids
                and f'ExtResource("{m.group(1)}")' not in body)]

    if changed:
        os.makedirs(BACKUP, exist_ok=True)
        shutil.copy(path, os.path.join(BACKUP, path.replace("/", "__")))
        open(path, "w", encoding="utf-8").write("\n".join(lines))
        print(f"  diubah: {path}")


def process_text_again(path, lines, _):
    # tulis ulang sementara lalu proses ulang dari awal (kasus node tanpa baris scale)
    open(path, "w", encoding="utf-8").write("\n".join(lines))
    process(path)


def main():
    if not os.path.exists("project.godot"):
        sys.exit("Jalankan dari root project (folder yang ada project.godot).")
    files = [f for f in glob.glob("**/*.tscn", recursive=True) + glob.glob("**/*.tres", recursive=True)
             if not f.startswith(("addons/", "assets/optimized/"))]
    for f in sorted(files):
        t = open(f, encoding="utf-8", errors="ignore").read()
        if any(p in t for p in list(PLAIN) + SHEETS):
            process(f)
    print("Selesai. Buka Godot, tunggu reimport, lalu cek scene Main, Hall, Menu, dan animasi Eira/NPC.")


main()
