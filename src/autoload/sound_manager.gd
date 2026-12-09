
extends Node

const HALL_MUSIC_PATH: String = "res://assets/audio/bgm/lorong.wav"

@export var hall_music_volume_db: float = -4.191

var _hall_music: AudioStreamPlayer


func _ready() -> void:
	_hall_music = AudioStreamPlayer.new()
	_hall_music.name = "HallMusicPlayer"
	_hall_music.volume_db = hall_music_volume_db
	add_child(_hall_music)

	var stream := load(HALL_MUSIC_PATH) as AudioStreamWAV

	if stream == null:
		push_error(
			"[SoundManager] Gagal memuat musik Hall: %s"
			% HALL_MUSIC_PATH
		)
		return

	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_hall_music.stream = stream


func play_hall_music() -> void:
	if _hall_music == null:
		return

	if _hall_music.stream == null:
		return

	if _hall_music.playing:
		print("[SoundManager] Hall music is already playing.")
		return

	_hall_music.play()

	print("[SoundManager] Hall music started.")


func stop_hall_music() -> void:
	if _hall_music == null:
		return

	_hall_music.stop()
	print("[SoundManager] Hall music stopped.")
