
extends Control

const HALL_SCENES: Dictionary = {
	"denial": "res://scenes/endings/hall_bad.tscn",
	"self_blame": "res://scenes/endings/hall_true.tscn",
	"acceptance": "res://scenes/endings/hall_good.tscn",
}

var transition_started: bool = false


func _ready() -> void:
	GameManager.player_controls_enabled = false

	if not HALL_SCENES.has(GameManager.ending_result):
		push_error(
			"[HallTransition] Ending tidak valid: %s"
			% GameManager.ending_result
		)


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

	var error := get_tree().change_scene_to_file(target_scene)

	if error != OK:
		transition_started = false
		push_error(
			"[HallTransition] Gagal membuka scene: %s"
			% target_scene
		)
