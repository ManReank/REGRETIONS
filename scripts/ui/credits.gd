
extends Control

const MAIN_MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"

const FADE_DURATION: float = 1.5
const AUDIO_FADE_DURATION: float = 1.0

var _returning: bool = false
var _fade_rect: ColorRect


func _ready() -> void:
	_create_transition_overlay()

	print("[Credits] Continuing previous music.")

	await _fade_in()


func _create_transition_overlay() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 100
	add_child(canvas)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color.BLACK
	_fade_rect.color.a = 1.0
	_fade_rect.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	canvas.add_child(_fade_rect)


func _fade_in() -> void:
	var tween := create_tween()

	tween.tween_property(
		_fade_rect,
		"color:a",
		0.0,
		FADE_DURATION
	)

	await tween.finished


func _fade_out() -> void:
	var tween := create_tween()

	tween.tween_property(
		_fade_rect,
		"color:a",
		1.0,
		FADE_DURATION
	)

	await tween.finished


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

	await _fade_out()

	await SoundManager.fade_out_ending_music(
		AUDIO_FADE_DURATION
	)

	await MenuAudio.fade_out_menu_music(
		AUDIO_FADE_DURATION
	)

	var error := get_tree().change_scene_to_file(
		MAIN_MENU_SCENE_PATH
	)

	if error != OK:
		_returning = false
		_fade_rect.color.a = 0.0

		push_error(
			"Gagal kembali ke Main Menu. Error: %d"
			% error
		)
