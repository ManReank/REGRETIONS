
extends Node2D

const CREDITS_SCENE := "res://scenes/credits/credits.tscn"
const TRUE_ENDING_BGM := "res://assets/audio/bgm/true ending.wav"

const WAIT_DURATION: float = 15.0
const FADE_DURATION: float = 1.5

var can_continue := false
var transition_started := false

var fade_rect: ColorRect


func _ready() -> void:
	_create_transition_overlay()

	SoundManager.play_true_ending_music()

	await _fade_in()

	print("[TrueEnding] Waiting 15 seconds before allowing input.")

	await get_tree().create_timer(WAIT_DURATION).timeout

	can_continue = true
	print("[TrueEnding] Press ENTER to continue to credits.")


func _create_transition_overlay() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 100
	add_child(canvas)

	fade_rect = ColorRect.new()
	fade_rect.color = Color.BLACK
	fade_rect.color.a = 1.0
	fade_rect.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	canvas.add_child(fade_rect)


func _fade_in() -> void:
	var tween := create_tween()

	tween.tween_property(
		fade_rect,
		"color:a",
		0.0,
		FADE_DURATION
	)

	await tween.finished


func _fade_out() -> void:
	var tween := create_tween()

	tween.tween_property(
		fade_rect,
		"color:a",
		1.0,
		FADE_DURATION
	)

	await tween.finished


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
	can_continue = false
	get_viewport().set_input_as_handled()

	print("[TrueEnding] Fading screen before credits.")

	await _fade_out()

	var error := get_tree().change_scene_to_file(CREDITS_SCENE)

	if error != OK:
		transition_started = false
		can_continue = true
		fade_rect.color.a = 0.0

		push_error("[TrueEnding] Failed to load credits scene.")
