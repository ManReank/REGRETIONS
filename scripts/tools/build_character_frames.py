#!/usr/bin/env python3
"""Membuat SpriteFrames (.tres) untuk Eira diagonal, Anak, dan Suami.

Jalankan dari folder root proyek:
    python3 scripts/tools/build_character_frames.py

Tidak butuh library tambahan. Aset PNG asli tidak diubah: setiap frame
dipotong lewat AtlasTexture dengan region yang sudah dihitung supaya kaki
semua frame sejajar (alas karakter = tepi bawah region).
"""
import os

# Region (x, y, lebar, tinggi) tiap frame. Indeks: [baris][kolom].
DIAG = [
    [(434, 32, 392, 1238), (1594, 32, 422, 1238), (2954, 32, 432, 1238)],
    [(434, 1312, 432, 1238), (1604, 1312, 422, 1238), (2934, 1312, 402, 1238)],
    [(424, 2582, 452, 1238), (1684, 2582, 462, 1238), (2894, 2582, 472, 1238)],
    [(414, 3842, 452, 1238), (1684, 3842, 452, 1238), (2884, 3842, 452, 1238)],
]

ANAK = [
    [(160, 400, 252, 598), (585, 400, 252, 598), (1010, 400, 258, 598)],
    [(196, 1365, 262, 598), (601, 1365, 270, 598), (1002, 1365, 272, 598)],
    [(183, 2330, 288, 598), (576, 2330, 292, 598), (952, 2330, 302, 598)],
    [(194, 3308, 302, 598), (597, 3308, 290, 598), (978, 3308, 288, 598)],
]

SUAMI = [
    [(92, 171, 318, 838), (509, 171, 316, 838), (906, 171, 316, 838)],
    [(118, 1172, 308, 838), (525, 1172, 310, 838), (924, 1172, 312, 838)],
    [(114, 2103, 348, 838), (508, 2103, 422, 838), (991, 2103, 188, 838)],
    [(174, 3108, 192, 838), (433, 3108, 428, 838), (888, 3108, 356, 838)],
]

WALK_SPEED = 4.0


def cycle(stand, a, b):
    """Urutan jalan: langkah A, diam, langkah B, diam."""
    return [a, stand, b, stand]


def write_tres(path, texture_path, rects, anims):
    """anims: daftar (nama, baris, [kolom...], speed)."""
    used = {}
    for _, row, cols, _ in anims:
        for c in cols:
            used[(row, c)] = None
    lines = ["[gd_resource type=\"SpriteFrames\" format=3]", ""]
    lines.append('[ext_resource type="Texture2D" path="%s" id="1_tex"]' % texture_path)
    lines.append("")
    for (r, c) in sorted(used):
        x, y, w, h = rects[r][c]
        lines.append('[sub_resource type="AtlasTexture" id="AtlasTexture_r%dc%d"]' % (r, c))
        lines.append('atlas = ExtResource("1_tex")')
        lines.append("region = Rect2(%d, %d, %d, %d)" % (x, y, w, h))
        lines.append("")
    entries = []
    for name, row, cols, speed in anims:
        frames = ",\n".join(
            '{\n"duration": 1.0,\n"texture": SubResource("AtlasTexture_r%dc%d")\n}' % (row, c)
            for c in cols
        )
        entries.append(
            '{\n"frames": [%s],\n"loop": true,\n"name": &"%s",\n"speed": %s\n}'
            % (frames, name, speed)
        )
    lines.append("[resource]")
    lines.append("animations = [" + ", ".join(entries) + "]")
    lines.append("")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    print("ditulis:", path)


def anim_pair(direction, row, stand, a, b):
    return [
        ("idle_" + direction, row, [stand], 1.0),
        ("walk_" + direction, row, cycle(stand, a, b), WALK_SPEED),
    ]


# --- Eira diagonal ---
# Baris sprite -> arah. Kalau arahnya terbalik di game, tukar nama di sini.
eira_diag = []
eira_diag += anim_pair("down_right", 0, 0, 1, 2)
eira_diag += anim_pair("down_left", 1, 2, 0, 1)
eira_diag += anim_pair("up_left", 2, 0, 1, 2)
eira_diag += anim_pair("up_right", 3, 0, 1, 2)
write_tres(
    "scenes/eira/eira_diagonal_frames.tres",
    "res://assets/characters/Sprite_EIRA - Diagonal.png",
    DIAG,
    eira_diag,
)

# --- Anak ---
anak = []
anak += anim_pair("down", 0, 0, 1, 2)
anak += anim_pair("up", 1, 0, 1, 2)
anak += anim_pair("right", 2, 0, 1, 2)
anak += anim_pair("left", 3, 2, 0, 1)
write_tres(
    "scenes/npc/anak_frames.tres",
    "res://assets/characters/CHR-01_Anak.png",
    ANAK,
    anak,
)

# --- Suami (aset hanya punya sisi kiri; sisi kanan = flip_h di npc.gd) ---
suami = []
suami += anim_pair("down", 0, 0, 1, 2)
suami += anim_pair("up", 1, 0, 1, 2)
suami += anim_pair("left", 2, 2, 0, 1)
write_tres(
    "scenes/npc/suami_frames.tres",
    "res://assets/characters/CHR-01_Suami Eira.png",
    SUAMI,
    suami,
)
