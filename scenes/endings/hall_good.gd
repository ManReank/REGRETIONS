
extends Node2D

const GRAVEYARD_SCENE := "res://scenes/endings/graveyard.tscn"

const FADE_DURATION: float = 1.0
const AUDIO_FADE_DURATION: float = 1.0

var ending_started := false
var fade_rect: ColorRect


func _ready() -> void:
	GameManager.player_controls_enabled = false

	_create_fade_overlay()
	SoundManager.play_hall_music()

	var trigger := get_node_or_null("Lorong/EndingTrigger")

	if trigger == null:
		push_error("[GoodEnding] EndingTrigger tidak ditemukan.")
		return

	trigger.body_entered.connect(
		_on_ending_trigger_body_entered
	)

	await _fade_in()

	GameManager.player_controls_enabled = true


func _create_fade_overlay() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 100
	add_child(canvas)

	fade_rect = ColorRect.new()
	fade_rect.color = Color.WHITE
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


func _on_ending_trigger_body_entered(body: Node2D) -> void:
	if ending_started or body.name != "Eira":
		return

	ending_started = true
	GameManager.player_controls_enabled = false

	print("[GoodEnding] Eira reached the light.")

	var tween := create_tween()
	tween.tween_property(
		fade_rect,
		"color:a",
		1.0,
		2.0
	)

	await tween.finished

	await SoundManager.fade_out_hall_music(
		AUDIO_FADE_DURATION
	)

	var error := get_tree().change_scene_to_file(
		GRAVEYARD_SCENE
	)

	if error != OK:
		GameManager.player_controls_enabled = true
		fade_rect.color.a = 0.0
		ending_started = false

		push_error(
			"[GoodEnding] Failed to load Graveyard: %d"
			% error
		)
		return

	print("[GoodEnding] Entering Graveyard.")
