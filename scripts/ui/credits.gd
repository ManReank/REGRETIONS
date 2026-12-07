
extends Control

const MAIN_MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"

var _returning: bool = false


func _ready() -> void:
	# Musik menu dilanjutkan, bukan diulang dari awal
	MenuAudio.play_menu_music()


func _unhandled_input(event: InputEvent) -> void:
	if _returning:
		return

	if not event.is_action_pressed("ui_accept") \
	and not event.is_action_pressed("ui_cancel"):
		return

	get_viewport().set_input_as_handled()
	_return_to_main_menu()


func _return_to_main_menu() -> void:
	if _returning:
		return

	_returning = true
	MenuAudio.play_click()

	var error: Error = get_tree().change_scene_to_file(
		MAIN_MENU_SCENE_PATH
	)

	if error != OK:
		_returning = false
		push_error(
			"Gagal kembali ke Main Menu. Error: %d" % error
		)
