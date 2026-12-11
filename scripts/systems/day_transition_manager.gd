extends ColorRect

const FADE_DURATION: float = 1.0
const AMBIENCE_FADE_DURATION: float = 1.0

# Suara ketikan: diputar selama narasi sedang diketik, berhenti saat teks selesai.
const TYPE_SFX_PATH: String = "res://assets/audio/sfx/type.mp3"
const TYPE_SFX_VOLUME_DB: float = -8.0

const DAY_AMBIENCE_VOLUMES: Dictionary = {
	1: -10.5,
	2: -10.5,
	3: -10.5,
	4: -8,
	5: -8,
	6: 0,
	7: 0
}

const NARRATION_UI_SCENE: PackedScene = preload(
	"res://scenes/ui/narration_ui.tscn"
)

const DAY_NARRATIVES: Dictionary = {
	2: ["Yang telah tiada takan bisa kembali."],
	3: ["Begitu mudah untuk menyakiti, maka begitu mudah untuk mengkhianati"],
	4: ["Jika luka tak pernah terbuka."],
	5: ["The truth is buried beneath the things we choose to forget."],
	6: [],
	7: ["Pada akhirnya, yang tersisa hanyalah dirimu sendiri."]
}

const DAY_AMBIENCES: Dictionary = {
	1: preload("res://assets/audio/bgm/day 1.wav"),
	2: preload("res://assets/audio/bgm/day 2.wav"),
	3: preload("res://assets/audio/bgm/day 3.wav"),
	4: preload("res://assets/audio/bgm/day 4.wav"),
	5: preload("res://assets/audio/bgm/day 5.wav"),
	6: preload("res://assets/audio/sfx/ambients day 6.ogg"),
	7: preload("res://assets/audio/sfx/ambients day 7.ogg")
}

var transition_active: bool = false
var waiting_for_narrative: bool = false

var narration_ui: Control
var ambience_player: AudioStreamPlayer
var ambience_tween: Tween
var type_player: AudioStreamPlayer


func _ready() -> void:
	color = Color(0, 0, 0, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_setup_ambience()
	_setup_type_sfx()

	narration_ui = NARRATION_UI_SCENE.instantiate()
	add_child(narration_ui)

	narration_ui.narration_finished.connect(
		_on_narration_finished
	)

	DayProgress.day_transition_requested.connect(
		_start_transition
	)

	DayProgress.day_transition_from_black_requested.connect(
		_start_transition_from_black
	)

	_play_day_ambience(GameManager.current_day, false)


func _process(_delta: float) -> void:
	_update_type_sfx()


func _setup_type_sfx() -> void:
	if not ResourceLoader.exists(TYPE_SFX_PATH):
		push_warning(
			"[DayTransition] File suara ketikan tidak ditemukan: %s"
			% TYPE_SFX_PATH
		)
		return

	type_player = AudioStreamPlayer.new()
	type_player.name = "TypeSfx"
	type_player.stream = load(TYPE_SFX_PATH)
	type_player.volume_db = TYPE_SFX_VOLUME_DB
	type_player.bus = "Master"
	type_player.process_mode = Node.PROCESS_MODE_ALWAYS

	add_child(type_player)


func _update_type_sfx() -> void:
	if type_player == null or narration_ui == null:
		return

	# Hanya membaca status dari NarrationUI, tanpa mengubah skripnya.
	var is_typing: bool = (
		bool(narration_ui.get("is_active"))
		and bool(narration_ui.get("is_typing"))
	)

	if is_typing and not type_player.playing:
		type_player.play()
	elif not is_typing and type_player.playing:
		type_player.stop()


func _setup_ambience() -> void:
	ambience_player = AudioStreamPlayer.new()
	ambience_player.name = "DayAmbience"
	ambience_player.volume_db = -80.0
	ambience_player.bus = "Master"
	ambience_player.process_mode = Node.PROCESS_MODE_ALWAYS

	add_child(ambience_player)


func _play_day_ambience(
	day: int,
	use_fade: bool = true
) -> void:
	var stream: AudioStream = DAY_AMBIENCES.get(day)
	var target_volume_db: float = float(
		DAY_AMBIENCE_VOLUMES.get(day, -8.0)
	)

	_stop_ambience_tween()

	if stream == null:
		ambience_player.stop()
		ambience_player.stream = null
		ambience_player.volume_db = -80.0

		print(
			"[DayTransition] Tidak ada ambience untuk hari ",
			day
		)
		return

	ambience_player.stop()
	ambience_player.stream = stream
	ambience_player.volume_db = -80.0
	ambience_player.play()

	print(
		"[DayTransition] Memutar ambience hari ",
		day,
		" | Volume: ",
		target_volume_db,
		" dB"
	)

	if use_fade:
		_fade_ambience_to(target_volume_db)
	else:
		ambience_player.volume_db = target_volume_db


func _fade_ambience_to(target_db: float) -> void:
	_stop_ambience_tween()

	ambience_tween = create_tween()
	ambience_tween.tween_property(
		ambience_player,
		"volume_db",
		target_db,
		AMBIENCE_FADE_DURATION
	)


func _stop_ambience_tween() -> void:
	if ambience_tween != null and ambience_tween.is_running():
		ambience_tween.kill()

	ambience_tween = null


func _fade_out_ambience() -> void:
	if not ambience_player.playing:
		return

	_stop_ambience_tween()

	ambience_tween = create_tween()
	ambience_tween.tween_property(
		ambience_player,
		"volume_db",
		-80.0,
		AMBIENCE_FADE_DURATION
	)


func _wait_for_ambience_fade() -> void:
	if ambience_tween != null and ambience_tween.is_running():
		await ambience_tween.finished

	ambience_player.stop()


func _start_transition() -> void:
	if transition_active:
		return

	if DialogueManager.is_dialogue_active:
		return

	transition_active = true
	GameManager.player_controls_enabled = false

	print(
		"[DayTransition] Memulai transisi hari ",
		GameManager.current_day
	)

	_fade_out_ambience()

	await _fade_to(1.0)
	await _wait_for_ambience_fade()

	_show_day_narrative()


func _start_transition_from_black() -> void:
	if transition_active:
		return

	if DialogueManager.is_dialogue_active:
		return

	transition_active = true
	GameManager.player_controls_enabled = false

	print(
		"[DayTransition] Transisi dari layar hitam. Hari: ",
		GameManager.current_day
	)

	color = Color.BLACK

	GameManager.end_day()

	_play_day_ambience(GameManager.current_day, true)

	await _fade_to(0.0)

	transition_active = false
	GameManager.player_controls_enabled = true

	print(
		"[DayTransition] Transisi dari hitam selesai. Hari: ",
		GameManager.current_day
	)


func _show_day_narrative() -> void:
	var next_day: int = GameManager.current_day + 1
	var raw: Variant = DAY_NARRATIVES.get(next_day, [])

	var lines: Array[String] = []

	if raw is Array:
		for line in raw:
			lines.append(str(line))

	if lines.is_empty():
		_advance_day()
		return

	waiting_for_narrative = true
	narration_ui.play(lines)


func _on_narration_finished() -> void:
	if not waiting_for_narrative:
		return

	waiting_for_narrative = false
	_advance_day()


func _advance_day() -> void:
	GameManager.end_day()

	_play_day_ambience(GameManager.current_day, true)

	await _fade_to(0.0)

	transition_active = false
	GameManager.player_controls_enabled = true

	print(
		"[DayTransition] Transisi selesai. Hari: ",
		GameManager.current_day
	)


func _fade_to(target_alpha: float) -> void:
	var tween: Tween = create_tween()

	tween.tween_property(
		self,
		"color:a",
		target_alpha,
		FADE_DURATION
	)

	await tween.finished
