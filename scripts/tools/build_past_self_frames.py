#!/usr/bin/env python3
"""Membuat SpriteFrames untuk Diri Masa Lalu (Eira yang lama).

Jalankan dari folder root proyek:
    python3 scripts/tools/build_past_self_frames.py
"""
import os

# Region (x, y, lebar, tinggi) tiap frame. Indeks: [baris][kolom].
# Baris: 0 depan, 1 belakang, 2 kiri, 3 kanan.
PAST_SELF = [
    [(160, 278, 286, 873), (564, 278, 300, 873), (941, 278, 296, 873)],
    [(164, 1284, 290, 873), (587, 1284, 300, 873), (1000, 1284, 298, 873)],
    [(138, 2369, 374, 873), (571, 2369, 292, 873), (985, 2369, 254, 873)],
    [(177, 3391, 248, 873), (542, 3391, 294, 873), (872, 3391, 374, 873)],
]

WALK_SPEED = 4.0
TEXTURE = "res://assets/characters/CHR-01_Diri Masa Lalu.png"
OUTPUT = "scenes/npc/diri_masa_lalu_frames.tres"


def pair(direction, row, stand, a, b):
    return [
        ("idle_" + direction, row, [stand], 1.0),
        ("walk_" + direction, row, [a, stand, b, stand], WALK_SPEED),
    ]


anims = []
anims += pair("down", 0, 0, 1, 2)
anims += pair("up", 1, 0, 1, 2)
anims += pair("left", 2, 2, 0, 1)
anims += pair("right", 3, 0, 1, 2)

used = sorted({(row, c) for _, row, cols, _ in anims for c in cols})
lines = ['[gd_resource type="SpriteFrames" format=3]', ""]
lines.append('[ext_resource type="Texture2D" path="%s" id="1_tex"]' % TEXTURE)
lines.append("")
for r, c in used:
    x, y, w, h = PAST_SELF[r][c]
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

os.makedirs(os.path.dirname(OUTPUT), exist_ok=True)
with open(OUTPUT, "w", encoding="utf-8") as f:
    f.write("\n".join(lines))
print("ditulis:", OUTPUT)
