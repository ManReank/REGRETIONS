extends Node2D

const GOOD_ENDING_SCENE := "res://scenes/endings/goodendpng.tscn"

var ending_started := false
var fade_rect: ColorRect


func _ready() -> void:
	GameManager.player_controls_enabled = true

	InteractionManager.interaction_triggered.connect(
		_on_interaction_triggered
	)

	_create_fade_overlay()


func _create_fade_overlay() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 100
	add_child(canvas)

	fade_rect = ColorRect.new()
	fade_rect.color = Color.WHITE
	fade_rect.color.a = 0.0
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(fade_rect)


func _on_interaction_triggered(object_id: String) -> void:
	if ending_started or object_id != "nisan":
		return

	ending_started = true
	GameManager.player_controls_enabled = false

	print("[GoodEnding] Eira interacts with the gravestone.")

	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, 2.0)
	await tween.finished

	var error := get_tree().change_scene_to_file(GOOD_ENDING_SCENE)

	if error != OK:
		GameManager.player_controls_enabled = true
		fade_rect.color.a = 0.0
		ending_started = false
		push_error("[GoodEnding] Failed to load Good Ending: %s" % error)
		return

	print("[GoodEnding] Good Ending scene loaded.")
