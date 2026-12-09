
extends Node2D

const TRUE_ENDING_AUDIO := "res://assets/audio/sfx/true_ending.wav"
const TRUE_ENDING_SCENE := "res://scenes/endings/trueendpng.tscn"

const FADE_DURATION: float = 1.0
const AUDIO_FADE_DURATION: float = 1.0

var ending_started := false
var fade_rect: ColorRect
var audio_player: AudioStreamPlayer


func _ready() -> void:
	GameManager.player_controls_enabled = false

	InteractionManager.interaction_triggered.connect(
		_on_interaction_triggered
	)

	_create_ending_overlay()

	SoundManager.play_hall_music()

	await _fade_in()

	GameManager.player_controls_enabled = true


func _create_ending_overlay() -> void:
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

	audio_player = AudioStreamPlayer.new()
	add_child(audio_player)


func _fade_in() -> void:
	var tween := create_tween()

	tween.tween_property(
		fade_rect,
		"color:a",
		0.0,
		FADE_DURATION
	)

	await tween.finished


func _on_interaction_triggered(object_id: String) -> void:
	if ending_started or object_id != "kursi":
		return

	if not ResourceLoader.exists(TRUE_ENDING_AUDIO):
		push_error(
			"[TrueEnding] Audio tidak ditemukan: %s"
			% TRUE_ENDING_AUDIO
		)
		return

	ending_started = true
	GameManager.player_controls_enabled = false

	print("[TrueEnding] Chair interaction started.")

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

	print("[TrueEnding] Hall music faded out.")

	audio_player.stream = load(TRUE_ENDING_AUDIO)
	audio_player.play()

	print("[TrueEnding] Ending SFX started.")

	await audio_player.finished

	print("[TrueEnding] Ending SFX finished. Loading final scene.")

	var error := get_tree().change_scene_to_file(
		TRUE_ENDING_SCENE
	)

	if error != OK:
		push_error(
			"[TrueEnding] Failed to load: %s"
			% TRUE_ENDING_SCENE
		)

		GameManager.player_controls_enabled = true
		fade_rect.color.a = 0.0
		ending_started = false
