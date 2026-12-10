extends Node2D
# Bad Ending (denial): Eira sampai ujung lorong -> layar menghitam, musik lorong memudar
# -> looping.ogv -> gameplay baru dari Day 1.

const MAIN_SCENE := "res://scenes/main/main.tscn"
const LOOP_VIDEO_PATH := "res://assets/endings/looping.ogv"

const FADE_DURATION: float = 1.0
const FADE_TO_BLACK_DURATION: float = 2.0
const VIDEO_REVEAL_DURATION: float = 0.6
const VIDEO_END_FADE_DURATION: float = 0.8
# Pengaman: kalau sinyal "finished" video tidak pernah datang.
const VIDEO_TIMEOUT: float = 30.0

var ending_started := false
var fade_rect: ColorRect

var _video_done := false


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


func _fade_in(duration: float = FADE_DURATION) -> void:
	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 0.0, duration)
	await tween.finished


func _fade_out(duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, duration)
	await tween.finished


func _on_ending_trigger_body_entered(body: Node2D) -> void:
	if ending_started:
		return

	if body.name != "Eira":
		return

	ending_started = true
	GameManager.player_controls_enabled = false

	print("[BadEnding] Eira reached the end of the corridor.")

	# Musik lorong memudar bersamaan dengan layar menghitam.
	SoundManager.fade_out_hall_music(FADE_TO_BLACK_DURATION)
	await _fade_out(FADE_TO_BLACK_DURATION)

	# Muat game di thread lain selagi video diputar.
	ResourceLoader.load_threaded_request(MAIN_SCENE)

	if not _start_video():
		_enter_game()
		return

	await _fade_in(VIDEO_REVEAL_DURATION)

	# Pengaman bila video tidak mengirim sinyal selesai.
	await get_tree().create_timer(VIDEO_TIMEOUT).timeout
	_on_video_finished()


func _start_video() -> bool:
	if not ResourceLoader.exists(LOOP_VIDEO_PATH):
		push_error("[BadEnding] Video tidak ditemukan: %s" % LOOP_VIDEO_PATH)
		return false

	var stream: VideoStream = load(LOOP_VIDEO_PATH) as VideoStream

	if stream == null:
		push_error("[BadEnding] Gagal memuat video: %s" % LOOP_VIDEO_PATH)
		return false

	# Layer 99: di bawah fade_rect (layer 100) supaya fade tetap menutupi video.
	var video_layer := CanvasLayer.new()
	video_layer.layer = 99
	add_child(video_layer)

	var background := ColorRect.new()
	background.color = Color.BLACK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	video_layer.add_child(background)

	var player := VideoStreamPlayer.new()
	player.name = "LoopVideo"
	player.stream = stream
	player.expand = true
	player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player.finished.connect(_on_video_finished)
	video_layer.add_child(player)

	player.play()

	print("[BadEnding] Loop video started.")
	return true


func _on_video_finished() -> void:
	if _video_done:
		return

	_video_done = true

	print("[BadEnding] Loop video finished.")

	await _fade_out(VIDEO_END_FADE_DURATION)

	_enter_game()


func _enter_game() -> void:
	# Pastikan tidak ada musik yang tersisa sebelum gameplay baru.
	SoundManager.stop_hall_music()
	SoundManager.stop_ending_music()

	var packed: PackedScene = null

	if ResourceLoader.load_threaded_get_status(MAIN_SCENE) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		packed = ResourceLoader.load_threaded_get(MAIN_SCENE) as PackedScene

	var error: Error = FAILED

	if packed != null:
		error = get_tree().change_scene_to_packed(packed)
	else:
		error = get_tree().change_scene_to_file(MAIN_SCENE)

	if error != OK:
		GameManager.player_controls_enabled = true
		ending_started = false
		_video_done = false
		fade_rect.color.a = 0.0

		push_error("[BadEnding] Failed to load Main Scene: %s" % error)
		return

	print("[BadEnding] Returning to Main Scene.")
