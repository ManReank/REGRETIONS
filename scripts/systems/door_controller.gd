
extends StaticBody2D

var ending_started: bool = false
var door_is_open: bool = false
var transition_started: bool = false

@onready var door_animation: Node2D = get_node(
	"../../Interactables/DoorScene"
)

@onready var opened_visual: Node2D = get_node(
	"../Door Open"
)

@onready var exit_interaction: Area2D = get_node(
	"../Door Open/ExitInteraction"
)

@onready var physical_collision: CollisionPolygon2D = $CollisionPolygon2D
@onready var sleep_area: Area2D = $SleepArea


func _ready() -> void:
	visible = true
	door_animation.visible = false
	opened_visual.visible = false

	sleep_area.monitoring = false
	sleep_area.monitorable = false

	exit_interaction.monitorable = false

	StoryObjectManager.story_object_completed.connect(
		_on_story_object_completed
	)

	door_animation.door_opened.connect(
		_on_door_animation_finished
	)

	exit_interaction.interacted.connect(
		_on_exit_door_interacted
	)


func _on_story_object_completed(object_id: String) -> void:
	if object_id != "mirror":
		return

	if GameManager.current_day != 7:
		return

	if ending_started:
		return

	if not InterpretationManager.has_locked_interpretation("mirror"):
		return

	ending_started = true
	GameManager.resolve_ending()
	GameManager.player_controls_enabled = false

	print("[DoorController] Mirror completed. Starting door animation.")

	visible = false
	door_animation.visible = true
	door_animation.open_door_dramatic()


func _on_door_animation_finished() -> void:
	if not ending_started or door_is_open:
		return

	door_is_open = true

	door_animation.visible = false
	opened_visual.visible = true

	physical_collision.set_deferred("disabled", true)

	exit_interaction.monitorable = true

	GameManager.player_controls_enabled = true

	print("[DoorController] Door opened. Exit interaction enabled.")


func _on_exit_door_interacted(object_id: String) -> void:
	if object_id != "exit_door":
		return

	if not door_is_open or transition_started:
		return

	print("[DoorController] Eira interacted with opened door.")

	_start_hall_transition()


func _start_hall_transition() -> void:
	if transition_started:
		return

	transition_started = true
	GameManager.player_controls_enabled = false

	print("[DoorController] Entering hallway transition.")

	var error := get_tree().change_scene_to_file(
		"res://scenes/endings/hallpng.tscn"
	)

	if error != OK:
		transition_started = false
		GameManager.player_controls_enabled = true

		push_error(
			"Gagal membuka hallpng.tscn. Error: " + str(error)
		)
