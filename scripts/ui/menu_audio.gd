extends Node
# Autoload "MenuAudio": musik menu + suara klik tombol.
# Karena autoload tidak ikut hilang saat pindah scene, musik menu
# tetap berjalan saat Main Menu -> Credits -> Main Menu (tidak mengulang dari awal).

const MENU_MUSIC: AudioStream = preload("res://assets/audio/bgm/bgm menu.wav")
# GANTI path ini dengan file suara klik Anda:
const CLICK_SFX_PATH: String = "res://assets/audio/sfx/click.mp3"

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
	# Ulang otomatis kalau lagu selesai (tidak bergantung setting loop di Import)
	_music.finished.connect(func() -> void: _music.play())

	_click = AudioStreamPlayer.new()
	_click.volume_db = click_volume_db
	add_child(_click)
	if ResourceLoader.exists(CLICK_SFX_PATH):
		_click.stream = load(CLICK_SFX_PATH)
	else:
		push_warning("MenuAudio: file klik tidak ditemukan: %s" % CLICK_SFX_PATH)


# Aman dipanggil berkali-kali dari scene mana pun: kalau sudah main, tidak diulang.
func play_menu_music() -> void:
	_kill_fade()
	_music.volume_db = music_volume_db
	if not _music.playing:
		_music.play()


# Panggil saat masuk gameplay agar musik menu berhenti.
func stop_menu_music(fade_time: float = 0.4) -> void:
	if not _music.playing:
		return
	_kill_fade()
	if fade_time <= 0.0:
		_music.stop()
		return
	_fade_tween = create_tween()
	_fade_tween.tween_property(_music, "volume_db", -40.0, fade_time)
	_fade_tween.tween_callback(_music.stop)


func play_click() -> void:
	if _click.stream != null:
		_click.play()


func _kill_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
