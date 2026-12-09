
extends Node2D

const MAIN_SCENE := "res://scenes/main/main.tscn"
const FADE_DURATION: float = 1.0

var ending_started := false
var fade_rect: ColorRect


func _ready() -> void:
	GameManager.player_controls_enabled = false

	_create_fade_overlay()
	SoundManager.play_hall_music()

	var trigger := get_node_or_null("Lorong/EndingTrigger")

	if trigger == null:
		push_error("[BadEnding] EndingTrigger tidak ditemukan.")
		return

	trigger.body_entered.connect(_on_ending_trigger_body_entered)

	await _fade_in()

	GameManager.player_controls_enabled = true


func _create_fade_overlay() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 100
	add_child(canvas)

	fade_rect = ColorRect.new()
	fade_rect.color = Color.BLACK
	fade_rect.color.a = 1.0
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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


func _on_ending_trigger_body_entered(body: Node2D) -> void:
	if ending_started:
		return

	if body.name != "Eira":
		return

	ending_started = true
	GameManager.player_controls_enabled = false

	print("[BadEnding] Eira reached the end of the corridor.")

	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, 2.0)
	await tween.finished

	var error := get_tree().change_scene_to_file(MAIN_SCENE)

	if error != OK:
		GameManager.player_controls_enabled = true
		ending_started = false
		fade_rect.color.a = 0.0

		push_error(
			"[BadEnding] Failed to load Main Scene: %s"
			% error
		)
		return

	print("[BadEnding] Returning to Main Scene.")
