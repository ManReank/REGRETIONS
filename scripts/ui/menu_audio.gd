
extends Node

const MENU_MUSIC: AudioStream = preload("res://assets/audio/bgm/menu bgm.mp3")
const CLICK_SFX_PATH: String = "res://assets/audio/sfx/click.mp3"

const MIN_VOLUME_DB: float = -40.0

@export var music_volume_db: float = 0.0
@export var click_volume_db: float = 0.0

var _music: AudioStreamPlayer
var _click: AudioStreamPlayer
var _fade_tween: Tween = null


func _ready() -> void:
	_music = AudioStreamPlayer.new()
	_music.stream = MENU_MUSIC
	_music.volume_db = music_volume_db
	add_child(_music)

	_music.finished.connect(func() -> void:
		_music.play()
	)

	_click = AudioStreamPlayer.new()
	_click.volume_db = click_volume_db
	add_child(_click)

	if ResourceLoader.exists(CLICK_SFX_PATH):
		_click.stream = load(CLICK_SFX_PATH)
	else:
		push_warning(
			"MenuAudio: file klik tidak ditemukan: %s"
			% CLICK_SFX_PATH
		)


func play_menu_music() -> void:
	_kill_fade()

	_music.volume_db = music_volume_db

	if not _music.playing:
		_music.play()


func stop_menu_music(fade_time: float = 0.4) -> void:
	if not _music.playing:
		return

	_kill_fade()

	if fade_time <= 0.0:
		_music.stop()
		_music.volume_db = music_volume_db
		return

	_fade_tween = create_tween()
	_fade_tween.tween_property(
		_music,
		"volume_db",
		MIN_VOLUME_DB,
		fade_time
	)
	_fade_tween.tween_callback(_music.stop)


func fade_out_menu_music(duration: float = 1.0) -> void:
	if _music == null or not _music.playing:
		return

	_kill_fade()

	_fade_tween = create_tween()
	_fade_tween.tween_property(
		_music,
		"volume_db",
		MIN_VOLUME_DB,
		duration
	)

	await _fade_tween.finished

	_music.stop()
	_music.volume_db = music_volume_db
	_fade_tween = null

	print("[MenuAudio] Menu music faded out.")


func play_click() -> void:
	if _click.stream != null:
		_click.play()


func _kill_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()

	_fade_tween = null
