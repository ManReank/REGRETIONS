#!/usr/bin/env python3
"""Perbaiki urutan gambar pintu terbuka. Jalankan dari root project, Godot ditutup,
setelah door_open_depth.gd disalin ke scripts/systems/."""
import os, shutil, sys

p = "scenes/furniture/door_open.tscn"
if not os.path.exists("scripts/systems/door_open_depth.gd"):
    sys.exit("Salin door_open_depth.gd ke scripts/systems/ dulu.")
s = open(p, encoding="utf-8").read()
if "door_open_depth.gd" in s:
    sys.exit("sudah dipatch")
shutil.copy(p, "/tmp/door_open.tscn.bak")

lines = s.split("\n")
last_ext = max(i for i, l in enumerate(lines) if l.startswith("[ext_resource"))
lines.insert(last_ext + 1,
    '[ext_resource type="Script" path="res://scripts/systems/door_open_depth.gd" id="3_depth"]')
root = next(i for i, l in enumerate(lines) if l.startswith('[node name="Door Open"'))
lines.insert(root + 1, 'script = ExtResource("3_depth")')
open(p, "w", encoding="utf-8").write("\n".join(lines))
print("OK")
