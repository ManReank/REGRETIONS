
extends Control

const FADE_DURATION: float = 1.0

const HALL_SCENES: Dictionary = {
	"denial": "res://scenes/endings/hall_bad.tscn",
	"self_blame": "res://scenes/endings/hall_true.tscn",
	"acceptance": "res://scenes/endings/hall_good.tscn",
}

var transition_started: bool = true
var fade_rect: ColorRect


func _ready() -> void:
	GameManager.player_controls_enabled = false

	_create_transition_overlay()

	SoundManager.play_hall_music()

	if not HALL_SCENES.has(GameManager.ending_result):
		push_error(
			"[HallTransition] Ending tidak valid: %s"
			% GameManager.ending_result
		)
		return

	await _fade_in()

	transition_started = false

	print("[HallTransition] Hall transition ready.")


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


func _unhandled_input(event: InputEvent) -> void:
	if transition_started:
		return

	if not event.is_action_pressed("interact"):
		return

	if not HALL_SCENES.has(GameManager.ending_result):
		return

	transition_started = true
	get_viewport().set_input_as_handled()

	var target_scene: String = HALL_SCENES[GameManager.ending_result]

	print(
		"[HallTransition] Ending: ",
		GameManager.ending_result,
		" -> ",
		target_scene
	)

	await _fade_out()

	var error := get_tree().change_scene_to_file(target_scene)

	if error != OK:
		transition_started = false
		fade_rect.color.a = 0.0

		push_error(
			"[HallTransition] Gagal membuka scene: %s"
			% target_scene
		)
