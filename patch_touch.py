#!/usr/bin/env python3
"""Pasang kontrol sentuh. Jalankan dari root project, Godot ditutup:
    python3 patch_touch.py
Idempotent; backup ke /tmp/touch_backup."""
import os, shutil, sys

BK = "/tmp/touch_backup"
os.makedirs(BK, exist_ok=True)


def patch(path, fn):
    s = open(path, encoding="utf-8").read()
    n = fn(s)
    if n is None:
        print(f"  lewati (sudah dipatch/anchor tidak ketemu): {path}")
        return
    shutil.copy(path, os.path.join(BK, path.replace("/", "__")))
    open(path, "w", encoding="utf-8").write(n)
    print(f"  diubah: {path}")


# 1) main.gd -> pasang touch controls di perangkat sentuh
def p_main(s):
    if "_setup_touch_controls" in s:
        return None
    if "\tGameManager.start_new_game()\n" not in s:
        return None
    s = s.replace("extends Node2D\n", 'extends Node2D\n\nconst TOUCH_CONTROLS: GDScript = preload("res://scripts/ui/touch_controls.gd")\n', 1)
    s = s.replace("\tGameManager.start_new_game()\n", "\tGameManager.start_new_game()\n\t_setup_touch_controls()\n", 1)
    s += '''

func _setup_touch_controls() -> void:
	# Tampil di HP/tablet. Di desktop hanya kalau "Emulate Touch From Mouse"
	# diaktifkan di Project Settings (untuk uji coba).
	var emulate: bool = bool(ProjectSettings.get_setting(
		"input_devices/pointing/emulate_touch_from_mouse", false
	))

	if not (OS.has_feature("mobile") or (OS.is_debug_build() and emulate)):
		return

	var ui: Node = get_node_or_null("UI")
	if ui == null:
		return

	var controls: Control = TOUCH_CONTROLS.new()
	ui.add_child(controls)

	# Letakkan di bawah FadeUI supaya ikut tertutup saat fade hitam.
	var fade: Node = ui.get_node_or_null("FadeUI")
	if fade != null:
		ui.move_child(controls, fade.get_index())
'''
    return s


# 2) narration_ui.gd -> masuk group agar terdeteksi tombol sentuh
def p_narr(s):
    if 'add_to_group("narration_ui")' in s:
        return None
    a = "func _ready() -> void:\n\thide()\n"
    if a not in s:
        return None
    return s.replace(a, 'func _ready() -> void:\n\tadd_to_group("narration_ui")\n\thide()\n', 1)


# 3) dialogue_ui.gd -> baris pilihan bisa di-tap
def p_dlg(s):
    if "_on_choice_row_input" in s:
        return None
    a = "\trow.mouse_filter = Control.MOUSE_FILTER_IGNORE\n"
    if s.count(a) != 1 or "func _clear_choice_rows() -> void:" not in s:
        return None
    s = s.replace(a, "\trow.mouse_filter = Control.MOUSE_FILTER_STOP\n\trow.gui_input.connect(_on_choice_row_input.bind(choice_rows.size()))\n", 1)
    s = s.replace("func _clear_choice_rows() -> void:", '''func _on_choice_row_input(event: InputEvent, index: int) -> void:
	if not (event is InputEventMouseButton):
		return

	var mouse_event: InputEventMouseButton = event

	if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
		selected_choice_index = index
		_update_selection_visual()
		_confirm_selection()
		accept_event()


func _clear_choice_rows() -> void:''', 1)
    return s


if not os.path.exists("project.godot"):
    sys.exit("Jalankan dari root project.")
if not os.path.exists("scripts/ui/touch_controls.gd"):
    sys.exit("Salin touch_controls.gd ke scripts/ui/ dulu.")

patch("scenes/main/main.gd", p_main)
patch("scripts/ui/narration_ui.gd", p_narr)
patch("scripts/ui/dialogue_ui.gd", p_dlg)
print("Selesai.")
