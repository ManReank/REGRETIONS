#!/usr/bin/env python3
"""Pisahkan UI/interaksi Android vs desktop lewat helper Platform.
Jalankan dari root project (Godot ditutup) setelah platform.gd disalin ke scripts/systems/."""
import os, shutil, sys

if not os.path.exists("scripts/systems/platform.gd"):
    sys.exit("Salin platform.gd ke scripts/systems/ dulu.")
BK = "/tmp/platform_backup"; os.makedirs(BK, exist_ok=True)

def edit(path, old, new, marker):
    s = open(path, encoding="utf-8").read()
    if marker in s:
        print("  sudah:", path); return
    if old not in s:
        print("  anchor tidak ketemu:", path); return
    shutil.copy(path, os.path.join(BK, path.replace("/", "__")))
    open(path, "w", encoding="utf-8").write(s.replace(old, new, 1))
    print("  diubah:", path)

# HUD: di HP hint huruf "E" disembunyikan (sudah ada tombol bulat di layar)
edit("scripts/ui/hud.gd",
     '\tinteraction_hint.text = " E "\n',
     '\tif Platform.is_touch():\n\t\tinteraction_hint.hide()\n\t\treturn\n\n\tinteraction_hint.text = " E "\n',
     "Platform.is_touch")
# Dialog: pilihan tidak bisa di-tap di perangkat sentuh
edit("scripts/ui/dialogue_ui.gd",
     '\tif not OS.has_feature("mobile"):\n',
     '\tif not Platform.is_touch():\n',
     "Platform.is_touch")
# TouchManager: satu sumber kebenaran
s = open("scripts/ui/touch_manager.gd", encoding="utf-8").read()
if "Platform.is_touch" not in s:
    a = s.index("\tvar desktop_test: bool")
    b = s.index("\tif desktop_test:")
    new = ('\tvar desktop_test: bool = not OS.has_feature("mobile") and Platform.is_touch()\n\n'
           '\tif not Platform.is_touch():\n\t\tset_process(false)\n\t\tset_process_input(false)\n\t\treturn\n\n')
    shutil.copy("scripts/ui/touch_manager.gd", os.path.join(BK, "touch_manager.gd"))
    open("scripts/ui/touch_manager.gd", "w", encoding="utf-8").write(s[:a] + new + s[b:])
    print("  diubah: scripts/ui/touch_manager.gd")
else:
    print("  sudah: scripts/ui/touch_manager.gd")
print("Selesai.")
