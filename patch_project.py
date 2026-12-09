#!/usr/bin/env python3
"""Pengaturan project untuk Android. Jalankan dari root project, Godot ditutup."""
import shutil, sys, os

if not os.path.exists("project.godot"):
    sys.exit("Jalankan dari root project.")

SETTINGS = {
    "display": [("window/handheld/orientation", "6")],  # 6 = sensor landscape
    "rendering": [
        ('renderer/rendering_method.mobile', '"gl_compatibility"'),  # hanya Android; desktop tetap
        ("textures/vram_compression/import_etc2_astc", "true"),     # wajib untuk Android
    ],
}

shutil.copy("project.godot", "/tmp/project.godot.bak")
lines = open("project.godot", encoding="utf-8").read().split("\n")

for section, items in SETTINGS.items():
    header = f"[{section}]"
    if header not in lines:
        lines += ["", header, ""]
    for key, val in items:
        if any(l.startswith(key + "=") for l in lines):
            print("  sudah ada:", key)
            continue
        i = lines.index(header)
        lines.insert(i + 1, f"{key}={val}")
        print("  ditambah:", key)

open("project.godot", "w", encoding="utf-8").write("\n".join(lines))
print("Selesai.")
