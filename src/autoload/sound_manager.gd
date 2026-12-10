
extends Node

const HALL_MUSIC_PATH: String = "res://assets/audio/bgm/lorong.wav"
const TRUE_ENDING_MUSIC_PATH: String = "res://assets/audio/bgm/true ending.wav"
const GOOD_ENDING_MUSIC_PATH: String = "res://assets/audio/bgm/goodend.ogg"

const MIN_VOLUME_DB: float = -40.0

@export_group("Hall BGM")
@export var hall_music_volume_db: float = -25.0

@export_group("Ending BGM")
@export var true_ending_volume_db: float = -15
@export var good_ending_volume_db: float = -5

var _hall_music: AudioStreamPlayer
var _ending_music: AudioStreamPlayer


func _ready() -> void:
	_hall_music = AudioStreamPlayer.new()
	_hall_music.name = "HallMusicPlayer"
	_hall_music.volume_db = hall_music_volume_db
	add_child(_hall_music)

	var hall_stream := load(HALL_MUSIC_PATH) as AudioStreamWAV

	if hall_stream == null:
		push_error(
			"[SoundManager] Gagal memuat musik Hall: %s"
			% HALL_MUSIC_PATH
		)
	else:
		hall_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_hall_music.stream = hall_stream

	_ending_music = AudioStreamPlayer.new()
	_ending_music.name = "EndingMusicPlayer"
	_ending_music.volume_db = MIN_VOLUME_DB
	add_child(_ending_music)

	_ending_music.finished.connect(_on_ending_music_finished)


func play_hall_music() -> void:
	if _hall_music == null or _hall_music.stream == null:
		push_error("[SoundManager] Hall music tidak tersedia.")
		return

	if _hall_music.playing:
		return

	_hall_music.volume_db = hall_music_volume_db
	_hall_music.play()

	print("[SoundManager] Hall music started.")


func fade_out_hall_music(duration: float = 1.0) -> void:
	if _hall_music == null or not _hall_music.playing:
		return

	var tween := create_tween()
	tween.tween_property(
		_hall_music,
		"volume_db",
		MIN_VOLUME_DB,
		duration
	)

	await tween.finished

	_hall_music.stop()
	_hall_music.volume_db = hall_music_volume_db

	print("[SoundManager] Hall music faded out.")


func stop_hall_music() -> void:
	if _hall_music == null:
		return

	_hall_music.stop()
	_hall_music.volume_db = hall_music_volume_db


func play_ending_music(
	music_path: String,
	volume_db: float = -10.0
) -> void:
	if _ending_music == null:
		push_error("[SoundManager] Ending player tidak tersedia.")
		return

	if not ResourceLoader.exists(music_path):
		push_error(
			"[SoundManager] BGM ending tidak ditemukan: %s"
			% music_path
		)
		return

	var stream := load(music_path) as AudioStream

	if stream == null:
		push_error(
			"[SoundManager] Gagal memuat BGM ending: %s"
			% music_path
		)
		return

	if stream.get_length() <= 0.0:
		push_error(
			"[SoundManager] Durasi BGM tidak valid: %s"
			% music_path
		)
		return

	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV

		if wav.loop_mode != AudioStreamWAV.LOOP_FORWARD:
			push_warning(
				"[SoundManager] WAV belum dikonfigurasi untuk Forward Loop. Periksa Import Settings: %s"
				% music_path
			)

	elif stream is AudioStreamMP3:
		var mp3 := stream as AudioStreamMP3
		mp3.loop = true

	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true

	else:
		push_error(
			"[SoundManager] Format BGM tidak didukung untuk looping: %s"
			% music_path
		)
		return

	if _ending_music.playing:
		if (
			_ending_music.stream != null
			and _ending_music.stream.resource_path == music_path
		):
			return

		_ending_music.stop()

	stop_hall_music()

	_ending_music.stream = stream
	_ending_music.volume_db = volume_db
	_ending_music.play()

	if not _ending_music.playing:
		push_error(
			"[SoundManager] Gagal memulai BGM ending: %s"
			% music_path
		)
		return

	print(
		"[SoundManager] Ending music started | Path: %s | Length: %.2f s | Loop: enabled | Volume: %.1f dB"
		% [
			music_path,
			stream.get_length(),
			volume_db
		]
	)


func _on_ending_music_finished() -> void:
	print(
		"[SoundManager] Ending playback finished | Stream: %s"
		% (
			_ending_music.stream.resource_path
			if _ending_music.stream != null
			else "null"
		)
	)


func play_true_ending_music() -> void:
	play_ending_music(
		TRUE_ENDING_MUSIC_PATH,
		true_ending_volume_db
	)


func play_good_ending_music() -> void:
	play_ending_music(
		GOOD_ENDING_MUSIC_PATH,
		good_ending_volume_db
	)


func fade_out_ending_music(duration: float = 1.0) -> void:
	if _ending_music == null or not _ending_music.playing:
		return

	var tween := create_tween()
	tween.tween_property(
		_ending_music,
		"volume_db",
		MIN_VOLUME_DB,
		duration
	)

	await tween.finished

	_ending_music.stop()
	_ending_music.stream = null
	_ending_music.volume_db = MIN_VOLUME_DB

	print("[SoundManager] Ending music faded out.")


func stop_ending_music() -> void:
	if _ending_music == null:
		return

	_ending_music.stop()
	_ending_music.stream = null
	_ending_music.volume_db = MIN_VOLUME_DB
