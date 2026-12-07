
extends Control


func _ready() -> void:
	GameManager.player_controls_enabled = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return

	get_viewport().set_input_as_handled()

	GameManager.player_controls_enabled = true

	print("[HallTransition] Player continues into the hallway.")

	var error := get_tree().change_scene_to_file(
		"res://scenes/endings/hall.tscn"
	)

	if error != OK:
		GameManager.player_controls_enabled = false
		push_error("Gagal membuka hall.tscn. Error: " + str(error))

