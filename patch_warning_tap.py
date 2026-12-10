#!/usr/bin/env python3
"""Layar peringatan di HP: ketuk di mana saja untuk mulai (tidak bergantung pada klik tombol).
Jalankan dari root project, Godot ditutup."""
import shutil, sys, os

p = "scripts/ui/main_menu.gd"
s = open(p, encoding="utf-8").read()
if "_is_touch_device" in s:
    sys.exit("sudah dipatch")
old = '''func _on_warning_narration_finished() -> void:
	warning_buttons.show()
	warning_start_button.grab_focus()
'''
new = '''func _on_warning_narration_finished() -> void:
	warning_buttons.show()
	warning_start_button.grab_focus()

	if _is_touch_device():
		var start_label: Label = warning_start_button.get_node_or_null("Label")
		if start_label != null:
			start_label.text = "KETUK UNTUK MULAI"


func _is_touch_device() -> bool:
	return OS.has_feature("mobile") or (
		OS.is_debug_build() and OS.get_cmdline_user_args().has("--touch")
	)


# Di perangkat sentuh: ketukan di mana saja pada layar peringatan = mulai.
# Memakai InputEventScreenTouch langsung, jadi tetap jalan walau konversi
# sentuhan -> klik mouse tidak bekerja pada tombol.
func _input(event: InputEvent) -> void:
	if not _is_touch_device():
		return

	if not (warning_overlay.visible and warning_buttons.visible):
		return

	if event is InputEventScreenTouch and event.pressed:
		get_viewport().set_input_as_handled()
		_on_warning_start_pressed()
'''
if old not in s:
    sys.exit("anchor tidak ketemu (main_menu.gd sudah berubah?)")
shutil.copy(p, "/tmp/main_menu.gd.tapbak")
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
print("OK")
