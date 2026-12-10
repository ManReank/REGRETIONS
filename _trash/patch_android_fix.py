#!/usr/bin/env python3
"""Perbaikan Android: menu tidak bisa diklik, pilihan interpretasi hanya via joystick.
Jalankan dari root project, Godot ditutup, SETELAH touch_controls.gd & touch_manager.gd
yang baru disalin ke scripts/ui/."""
import os, re, shutil, sys

if not os.path.exists("project.godot"):
    sys.exit("Jalankan dari root project.")

BK = "/tmp/android_fix_backup"
os.makedirs(BK, exist_ok=True)

def backup(p):
    shutil.copy(p, os.path.join(BK, p.replace("/", "__")))

# 1) project.godot: matikan emulate_touch_from_mouse (itu setting uji coba PC)
p = "project.godot"
s = open(p, encoding="utf-8").read()
backup(p)
if "pointing/emulate_touch_from_mouse=true" in s:
    s = s.replace("pointing/emulate_touch_from_mouse=true", "pointing/emulate_touch_from_mouse=false")
    print("  emulate_touch_from_mouse -> false")
if "pointing/emulate_mouse_from_touch" not in s:
    s = s.replace("[input_devices]\n", "[input_devices]\n\npointing/emulate_mouse_from_touch=true", 1)
    print("  emulate_mouse_from_touch=true ditambah")
for section, key, val in [
    ("display", "window/handheld/orientation", "6"),
    ("rendering", "renderer/rendering_method.mobile", '"gl_compatibility"'),
]:
    if key not in s:
        hdr = f"[{section}]\n"
        if hdr in s:
            s = s.replace(hdr, hdr + f"\n{key}={val}", 1)
        else:
            s += f"\n{hdr}\n{key}={val}\n"
        print("  ditambah:", key)
open(p, "w", encoding="utf-8").write(s)

# 2) dialogue_ui.gd: baris pilihan TIDAK bisa di-tap di HP (pakai joystick)
p = "scripts/ui/dialogue_ui.gd"
s = open(p, encoding="utf-8").read()
old = "\trow.mouse_filter = Control.MOUSE_FILTER_STOP\n\trow.gui_input.connect(_on_choice_row_input.bind(choice_rows.size()))\n"
new = ("\trow.mouse_filter = Control.MOUSE_FILTER_IGNORE\n"
       "\tif not OS.has_feature(\"mobile\"):\n"
       "\t\trow.mouse_filter = Control.MOUSE_FILTER_STOP\n"
       "\t\trow.gui_input.connect(_on_choice_row_input.bind(choice_rows.size()))\n")
if old in s:
    backup(p)
    open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
    print("  dialogue_ui.gd: tap pilihan dimatikan di HP")
else:
    print("  dialogue_ui.gd: sudah diubah / anchor tidak ketemu")
print("Selesai.")
