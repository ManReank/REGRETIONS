#!/usr/bin/env python3
"""Ubah kontrol sentuh jadi autoload (berlaku di semua scene). Jalankan dari root project,
Godot ditutup, SETELAH touch_controls.gd (versi baru) dan touch_manager.gd disalin ke scripts/ui/."""
import os, re, shutil, sys

if not os.path.exists("project.godot"):
    sys.exit("Jalankan dari root project.")
for f in ("scripts/ui/touch_controls.gd", "scripts/ui/touch_manager.gd"):
    if not os.path.exists(f):
        sys.exit(f"Salin {f} dulu.")

BK = "/tmp/touch_backup"
os.makedirs(BK, exist_ok=True)

# 1) buang pemasangan lama dari main.gd (kalau patch_touch.py sudah dijalankan)
p = "scenes/main/main.gd"
s = open(p, encoding="utf-8").read()
if "_setup_touch_controls" in s:
    shutil.copy(p, os.path.join(BK, "main.gd.v2.bak"))
    s = s.replace('\nconst TOUCH_CONTROLS: GDScript = preload("res://scripts/ui/touch_controls.gd")\n', "", 1)
    s = s.replace("\t_setup_touch_controls()\n", "", 1)
    s = re.sub(r"\n\nfunc _setup_touch_controls\(\) -> void:.*\Z", "\n", s, flags=re.S)
    open(p, "w", encoding="utf-8").write(s)
    print("  main.gd dibersihkan")

# 2) daftarkan autoload
p = "project.godot"
s = open(p, encoding="utf-8").read()
if "TouchManager=" in s:
    print("  autoload sudah ada")
else:
    shutil.copy(p, os.path.join(BK, "project.godot.v2.bak"))
    line = 'TouchManager="*res://scripts/ui/touch_manager.gd"\n'
    m = re.search(r"^\[autoload\]\n(?:.*\n)*?(?=\n\[|\Z)", s, flags=re.M)
    if not m:
        sys.exit("Section [autoload] tidak ketemu.")
    s = s[:m.end()].rstrip("\n") + "\n" + line + s[m.end():]
    open(p, "w", encoding="utf-8").write(s)
    print("  autoload TouchManager ditambah")
print("Selesai.")
