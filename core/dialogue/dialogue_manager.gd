
extends Node

signal dialogue_started
signal dialogue_line_changed(text: String)
signal dialogue_finished

signal choices_started(prompt: String, choices: Dictionary)
signal choice_selected(choice_id: String)

const INTERACTIONS_PATH: String = "res://data/dialogue/interactions.json"

var dialogue_lines: Array[String] = []
var current_line_index: int = 0
var is_dialogue_active: bool = false

var is_choice_active: bool = false
var choice_options: Dictionary = {}

var interaction_data: Dictionary = {}

# Profil audio untuk baris dialog yang sedang berjalan.
var current_audio_profile: String = "middle"
var dialogue_audio_profiles: Array[String] = []


func _ready() -> void:
	_load_interaction_data()


func _load_interaction_data() -> void:
	var json_resource: JSON = load(INTERACTIONS_PATH) as JSON

	if json_resource == null:
		push_error("Gagal memuat data dialog: " + INTERACTIONS_PATH)
		return

	var parsed: Variant = json_resource.data

	if parsed is Dictionary:
		interaction_data = parsed
	else:
		push_error("Format data dialog tidak valid: " + INTERACTIONS_PATH)


func get_interaction_lines(
	object_id: String,
	day: int
) -> Array[String]:
	var result: Array[String] = []

	var entry: Variant = interaction_data.get(object_id)

	if not entry is Dictionary:
		return result

	var raw: Variant = entry.get(
		str(day),
		entry.get("default", [])
	)

	if raw is Array:
		for line in raw:
			result.append(str(line))

	return result


# Dialog biasa menggunakan satu profil audio untuk semua baris.
func start_dialogue(
	lines: Array[String],
	audio_profile: String = "middle"
) -> void:
	if lines.is_empty():
		return

	if is_dialogue_active:
		finish_dialogue()

	dialogue_lines = lines.duplicate()
	dialogue_audio_profiles.clear()

	for i in range(lines.size()):
		dialogue_audio_profiles.append(audio_profile)

	current_line_index = 0
	is_dialogue_active = true
	is_choice_active = false
	choice_options.clear()

	_emit_current_line_start()


# Dialog dengan profil audio berbeda pada setiap baris.
# Digunakan untuk event konfrontasi hari kelima.
func start_dialogue_with_audio_profiles(
	lines: Array[String],
	audio_profiles: Array[String]
) -> void:
	if lines.is_empty():
		return

	if is_dialogue_active:
		finish_dialogue()

	dialogue_lines = lines.duplicate()
	dialogue_audio_profiles.clear()

	for i in range(lines.size()):
		if i < audio_profiles.size():
			dialogue_audio_profiles.append(audio_profiles[i])
		else:
			dialogue_audio_profiles.append("middle")

	current_line_index = 0
	is_dialogue_active = true
	is_choice_active = false
	choice_options.clear()

	_emit_current_line_start()


func _emit_current_line_start() -> void:
	if dialogue_lines.is_empty():
		return

	current_audio_profile = dialogue_audio_profiles[0]

	dialogue_started.emit()
	dialogue_line_changed.emit(dialogue_lines[0])


func _emit_current_line() -> void:
	if current_line_index >= dialogue_lines.size():
		return

	if current_line_index < dialogue_audio_profiles.size():
		current_audio_profile = dialogue_audio_profiles[current_line_index]
	else:
		current_audio_profile = "middle"

	dialogue_line_changed.emit(
		dialogue_lines[current_line_index]
	)


func next_line() -> void:
	if not is_dialogue_active or is_choice_active:
		return

	current_line_index += 1

	if current_line_index >= dialogue_lines.size():
		finish_dialogue()
		return

	_emit_current_line()


func start_choices(prompt: String, choices: Dictionary) -> void:
	if choices.is_empty():
		push_warning("DialogueManager: Tidak ada pilihan tersedia.")
		return

	if is_dialogue_active:
		finish_dialogue()

	dialogue_lines.clear()
	dialogue_audio_profiles.clear()

	current_line_index = 0
	current_audio_profile = "middle"

	is_dialogue_active = true
	is_choice_active = true
	choice_options = choices.duplicate(true)

	dialogue_started.emit()
	choices_started.emit(prompt, choice_options)


func select_choice(choice_id: String) -> void:
	if not is_choice_active:
		return

	if not choice_options.has(choice_id):
		push_warning(
			"DialogueManager: Pilihan tidak valid: " + choice_id
		)
		return

	# Tutup state pilihan sebelum meneruskan hasil pilihan.
	is_choice_active = false
	is_dialogue_active = false

	choice_options.clear()
	dialogue_lines.clear()
	dialogue_audio_profiles.clear()

	current_line_index = 0
	current_audio_profile = "middle"

	dialogue_finished.emit()
	choice_selected.emit(choice_id)


func finish_dialogue() -> void:
	if not is_dialogue_active:
		return

	is_dialogue_active = false
	is_choice_active = false

	dialogue_lines.clear()
	dialogue_audio_profiles.clear()
	choice_options.clear()

	current_line_index = 0
	current_audio_profile = "middle"

	dialogue_finished.emit()


# Dipakai saat sesi baru / keluar ke menu. Sengaja tanpa emit sinyal.
func reset() -> void:
	dialogue_lines.clear()
	dialogue_audio_profiles.clear()
	choice_options.clear()

	current_line_index = 0
	current_audio_profile = "middle"

	is_dialogue_active = false
	is_choice_active = false
