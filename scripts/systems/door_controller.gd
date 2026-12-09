
extends StaticBody2D

signal day5_door_opened

const HALL_TRANSITION_DURATION: float = 1.0

var ending_started: bool = false
var door_is_open: bool = false
var transition_started: bool = false

var day4_event_ready: bool = false
var day4_event_completed: bool = false
var day4_dialogue_active: bool = false
var knocking_started: bool = false

var day5_opening: bool = false

var transition_overlay: ColorRect

@onready var door_animation: Node2D = get_node(
	"../../Interactables/DoorScene"
)

@onready var opened_visual: Node2D = get_node(
	"../Door Open"
)

@onready var exit_interaction: Area2D = get_node(
	"../Door Open/ExitInteraction"
)

@onready var physical_door_sprite: Sprite2D = $Sprite2D
@onready var physical_collision: CollisionPolygon2D = $CollisionPolygon2D
@onready var sleep_area: Area2D = $SleepArea
@onready var knock_audio: AudioStreamPlayer = door_animation.get_node(
	"Bang"
)


func _ready() -> void:
	visible = true
	door_animation.visible = false
	opened_visual.visible = false

	sleep_area.monitoring = false
	sleep_area.monitorable = true

	exit_interaction.monitorable = false

	sleep_area.interacted.connect(_on_door_interacted)

	StoryObjectManager.story_object_completed.connect(
		_on_story_object_completed
	)

	DialogueManager.dialogue_finished.connect(
		_on_dialogue_finished
	)

	door_animation.door_opened.connect(
		_on_door_animation_finished
	)

	exit_interaction.interacted.connect(
		_on_exit_door_interacted
	)

	GameManager.day_started.connect(_on_day_started)

	_create_transition_overlay()


func _create_transition_overlay() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 100
	get_tree().current_scene.call_deferred("add_child", canvas)

	transition_overlay = ColorRect.new()
	transition_overlay.color = Color.BLACK
	transition_overlay.color.a = 0.0
	transition_overlay.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)
	transition_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(transition_overlay)


func _on_day_started(day: int) -> void:
	if day != 6:
		return

	_reset_door()


func _reset_door() -> void:
	ending_started = false
	door_is_open = false
	transition_started = false
	day5_opening = false

	visible = true
	physical_door_sprite.visible = true

	physical_collision.set_deferred("disabled", false)

	door_animation.reset_door()
	door_animation.visible = false

	opened_visual.visible = false
	exit_interaction.monitorable = false

	print("[DoorController] Door reset for Day 6.")


func open_for_day5() -> void:
	if day5_opening or door_is_open:
		return

	if GameManager.current_day != 5:
		return

	day5_opening = true
	GameManager.player_controls_enabled = false

	visible = false
	door_animation.visible = true

	print("[DoorController] Starting silent Day 5 door animation.")

	door_animation.open_door_for_day5()


func _on_story_object_completed(object_id: String) -> void:
	if GameManager.current_day == 4:
		if object_id == "blood_stain":
			_start_day4_knocking()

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


func _start_day4_knocking() -> void:
	if knocking_started or day4_event_completed:
		return

	knocking_started = true

	print("[DoorController] Day 4 door event started.")

	var base_position: Vector2 = physical_door_sprite.position
	var tween: Tween = create_tween()

	for i in range(3):
		tween.tween_callback(
			func() -> void:
				knock_audio.play()
		)

		tween.tween_property(
			physical_door_sprite,
			"position",
			base_position + Vector2(-3, 0),
			0.06
		)

		tween.tween_property(
			physical_door_sprite,
			"position",
			base_position + Vector2(3, 0),
			0.06
		)

		tween.tween_property(
			physical_door_sprite,
			"position",
			base_position,
			0.06
		)

		tween.tween_interval(0.15)

	await tween.finished

	if not is_inside_tree():
		return

	physical_door_sprite.position = base_position
	day4_event_ready = true

	print("[DoorController] Day 4 door interaction unlocked.")


func _on_door_interacted(object_id: String) -> void:
	if object_id != "door":
		return

	if GameManager.current_day == 4:
		if day4_event_ready and not day4_event_completed:
			_start_day4_dialogue()
			return

	_start_default_door_dialogue()


func _start_day4_dialogue() -> void:
	if day4_dialogue_active:
		return

	var lines: Array[String] = (
		DialogueManager.get_interaction_lines("door", 4)
	)

	if lines.is_empty():
		push_warning(
			"[DoorController] Dialog khusus hari 4 kosong."
		)
		return

	day4_dialogue_active = true
	DialogueManager.start_dialogue(lines)

	print("[DoorController] Day 4 door dialogue started.")


func _start_default_door_dialogue() -> void:
	var lines: Array[String] = (
		DialogueManager.get_interaction_lines(
			"door",
			GameManager.current_day
		)
	)

	if lines.is_empty():
		return

	DialogueManager.start_dialogue(lines)


func _on_dialogue_finished() -> void:
	if not day4_dialogue_active:
		return

	day4_dialogue_active = false
	day4_event_completed = true

	DayProgress.complete_event_source("door_day4")

	print("[DoorController] Day 4 door event completed.")


func _on_door_animation_finished() -> void:
	if day5_opening:
		day5_opening = false
		door_is_open = true

		door_animation.visible = false
		opened_visual.visible = true

		physical_collision.set_deferred("disabled", true)

		day5_door_opened.emit()

		print("[DoorController] Day 5 door opened.")
		return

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

	print("[DoorController] Fading out before entering hallway.")

	var tween := create_tween()
	tween.tween_property(
		transition_overlay,
		"color:a",
		1.0,
		HALL_TRANSITION_DURATION
	)

	await tween.finished

	if not is_inside_tree():
		return

	var error := get_tree().change_scene_to_file(
		"res://scenes/endings/hallpng.tscn"
	)

	if error != OK:
		transition_started = false
		GameManager.player_controls_enabled = true
		transition_overlay.color.a = 0.0

		push_error(
			"Gagal membuka hallpng.tscn. Error: " + str(error)
		)
