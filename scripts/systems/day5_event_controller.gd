
extends Node

const CONFRONTATION_PATH: String = (
	"res://data/dialogue/day5_confrontation.json"
)

const GLITCH_VIDEO: VideoStream = preload(
	"res://assets/ui/glitch.ogv"
)

const DAY5_EVENT_AUDIO: AudioStream = preload(
	"res://assets/audio/sfx/event_day_5.ogg"
)

const EVENT_AUDIO_VOLUME_DB: float = -13.0

@export_group("Husband Movement")
@export var outside_offset: Vector2 = Vector2(0, -110)
@export var doorway_offset: Vector2 = Vector2(0, 65)
@export var past_self_offset: Vector2 = Vector2(28, 0)
@export var walk_speed: float = 90.0

@onready var door_controller: StaticBody2D = get_node(
	"../WorldObjects/Furniture/Door"
)

@onready var husband: StaticBody2D = get_node(
	"../Characters/NPCs/Husband"
)

@onready var past_self: StaticBody2D = get_node(
	"../Characters/NPCs/PastSelf"
)

@onready var door_animation: Node2D = get_node(
	"../WorldObjects/Interactables/DoorScene"
)

@onready var husband_sprite: AnimatedSprite2D = husband.get_node(
	"AnimatedSprite2D"
)

@onready var husband_collision: CollisionPolygon2D = husband.get_node(
	"CollisionPolygon2D"
)

@onready var husband_interact_area: Area2D = husband.get_node(
	"InteractArea"
)

var event_started: bool = false
var confrontation_dialogue_active: bool = false
var event_finished: bool = false

var event_audio_player: AudioStreamPlayer

var video_layer: CanvasLayer
var video_player: VideoStreamPlayer


func _ready() -> void:
	StoryObjectManager.story_object_completed.connect(
		_on_story_object_completed
	)

	DialogueManager.dialogue_finished.connect(
		_on_dialogue_finished
	)


func _on_story_object_completed(object_id: String) -> void:
	if GameManager.current_day != 5:
		return

	if object_id != "wedding_ring":
		return

	if event_started or event_finished:
		return

	_start_event()


func _load_confrontation_lines() -> Array[String]:
	var result: Array[String] = []

	if not FileAccess.file_exists(CONFRONTATION_PATH):
		push_error(
			"[Day5Event] File dialog tidak ditemukan: "
			+ CONFRONTATION_PATH
		)
		return result

	var file := FileAccess.open(
		CONFRONTATION_PATH,
		FileAccess.READ
	)

	if file == null:
		push_error("[Day5Event] Gagal membuka file dialog.")
		return result

	var parsed: Variant = JSON.parse_string(file.get_as_text())

	if not parsed is Dictionary:
		push_error("[Day5Event] Format JSON tidak valid.")
		return result

	var raw_lines: Variant = parsed.get("lines", [])

	if not raw_lines is Array:
		push_error("[Day5Event] Field lines harus berupa Array.")
		return result

	for line in raw_lines:
		var text_line := str(line).strip_edges()

		if not text_line.is_empty():
			result.append(text_line)

	return result


# Audio bergantian: Past Self, Husband, Past Self, Husband.
func _build_day5_audio_profiles(
	line_count: int
) -> Array[String]:
	var profiles: Array[String] = []

	for i in range(line_count):
		if i % 2 == 0:
			profiles.append("middle")
		else:
			profiles.append("husband")

	return profiles


func _start_event() -> void:
	var lines := _load_confrontation_lines()

	if lines.is_empty():
		push_warning(
			"[Day5Event] Dialog konfrontasi belum tersedia. "
			+ "Event tidak dimulai."
		)
		return

	event_started = true
	GameManager.player_controls_enabled = false

	print("[Day5Event] Starting Day 5 confrontation.")

	_play_event_audio()
	_disable_husband_interaction()

	door_controller.open_for_day5()

	await door_controller.day5_door_opened

	if not is_inside_tree():
		return

	await _animate_husband_entering()

	if not is_inside_tree():
		return

	confrontation_dialogue_active = true

	var audio_profiles := _build_day5_audio_profiles(
		lines.size()
	)

	DialogueManager.start_dialogue_with_audio_profiles(
		lines,
		audio_profiles
	)


func _play_event_audio() -> void:
	if is_instance_valid(event_audio_player):
		event_audio_player.stop()
		event_audio_player.queue_free()

	event_audio_player = AudioStreamPlayer.new()
	event_audio_player.name = "Day5EventAudio"
	event_audio_player.stream = DAY5_EVENT_AUDIO
	event_audio_player.bus = "Master"
	event_audio_player.volume_db = EVENT_AUDIO_VOLUME_DB
	event_audio_player.process_mode = Node.PROCESS_MODE_ALWAYS

	add_child(event_audio_player)

	event_audio_player.finished.connect(
		_on_event_audio_finished
	)

	event_audio_player.play()

	print("[Day5Event] Playing event background audio.")


func _on_event_audio_finished() -> void:
	if not is_instance_valid(event_audio_player):
		return

	event_audio_player.queue_free()
	event_audio_player = null

	print("[Day5Event] Event audio finished.")


func _disable_husband_interaction() -> void:
	husband.collision_layer = 0
	husband.collision_mask = 0

	husband_collision.set_deferred("disabled", true)

	husband_interact_area.set_deferred(
		"monitoring",
		false
	)

	husband_interact_area.set_deferred(
		"monitorable",
		false
	)


func _animate_husband_entering() -> void:
	var door_position: Vector2 = door_animation.global_position

	var outside_position: Vector2 = (
		door_position + outside_offset
	)

	var doorway_position: Vector2 = (
		door_position + doorway_offset
	)

	var approach_position: Vector2 = (
		past_self.global_position + past_self_offset
	)

	husband.visible = true
	husband.global_position = outside_position

	husband_sprite.play("walk_down")

	await _move_husband_to(doorway_position)

	if not is_inside_tree():
		return

	husband_sprite.play("walk_left")

	await _move_husband_to(approach_position)

	if not is_inside_tree():
		return

	husband_sprite.play("idle_left")

	print("[Day5Event] Husband reached PastSelf.")


func _move_husband_to(
	target_position: Vector2
) -> void:
	var distance: float = husband.global_position.distance_to(
		target_position
	)

	var duration: float = maxf(
		distance / walk_speed,
		0.1
	)

	var tween := create_tween()

	tween.tween_property(
		husband,
		"global_position",
		target_position,
		duration
	).set_trans(Tween.TRANS_LINEAR)

	await tween.finished


func _on_dialogue_finished() -> void:
	if not confrontation_dialogue_active:
		return

	confrontation_dialogue_active = false

	_play_glitch_video()


func _play_glitch_video() -> void:
	if event_finished:
		return

	video_layer = CanvasLayer.new()
	video_layer.name = "Day5GlitchLayer"
	video_layer.layer = 100
	add_child(video_layer)

	var background := ColorRect.new()
	background.color = Color.BLACK
	background.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	video_layer.add_child(background)

	video_player = VideoStreamPlayer.new()
	video_player.name = "GlitchVideo"
	video_player.stream = GLITCH_VIDEO
	video_player.expand = true

	video_player.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	video_player.finished.connect(_on_glitch_finished)

	video_layer.add_child(video_player)

	print("[Day5Event] Playing fullscreen glitch video.")

	video_player.play()


func _on_glitch_finished() -> void:
	if event_finished:
		return

	event_finished = true

	print("[Day5Event] Glitch video finished.")

	if is_instance_valid(video_layer):
		video_layer.queue_free()

	if is_instance_valid(event_audio_player):
		event_audio_player.stop()
		event_audio_player.queue_free()
		event_audio_player = null

	DayProgress.day_transition_from_black_requested.emit()
