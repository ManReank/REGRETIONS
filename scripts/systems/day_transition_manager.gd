
extends ColorRect

const FADE_DURATION: float = 1.0
const NARRATION_UI_SCENE: PackedScene = preload(
	"res://scenes/ui/narration_ui.tscn"
)

const DAY_NARRATIVES: Dictionary = {
	2: ["Ketika luka tak pernah terbuka."],
	3: [],
	4: [],
	5: [],
	6: [],
	7: []
}

var transition_active: bool = false
var waiting_for_narrative: bool = false

var narration_ui: Control


func _ready() -> void:
	color = Color(0, 0, 0, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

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

	await _fade_to(1.0)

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

	# Pertahankan layar hitam tanpa fade-out tambahan.
	color = Color.BLACK

	# Jalankan lifecycle pergantian hari seperti biasa.
	GameManager.end_day()

	# Fade-in untuk memperlihatkan hari berikutnya.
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
