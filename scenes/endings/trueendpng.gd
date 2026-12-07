
extends Node2D

const CREDITS_SCENE := "res://scenes/credits/credits.tscn"
const WAIT_DURATION := 15.0

var can_continue := false
var transition_started := false


func _ready() -> void:
	print("[TrueEnding] Waiting 15 seconds before allowing input.")

	await get_tree().create_timer(WAIT_DURATION).timeout

	can_continue = true
	print("[TrueEnding] Press ENTER to continue to credits.")


func _input(event: InputEvent) -> void:
	if not can_continue or transition_started:
		return

	if not event is InputEventKey:
		return

	if not event.pressed or event.echo:
		return

	if event.keycode not in [KEY_ENTER, KEY_KP_ENTER]:
		return

	transition_started = true
	get_viewport().set_input_as_handled()

	print("[TrueEnding] Loading credits.")

	var error := get_tree().change_scene_to_file(CREDITS_SCENE)

	if error != OK:
		transition_started = false
		push_error("[TrueEnding] Failed to load credits scene.")

