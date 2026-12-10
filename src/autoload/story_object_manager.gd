
extends Node

signal story_object_interacted(object_id: String)
signal story_object_completed(object_id: String)

const STORY_OBJECTS_PATH: String = "res://data/story/story_objects.json"
const CHOICE_PROMPT: String = "Bagaimana Eira memahami ingatan ini?"

var story_objects: Dictionary = {}

var pending_object_id: String = ""
var awaiting_narrative: bool = false
var awaiting_response: bool = false


func _ready() -> void:
	_load_story_objects()

	InteractionManager.interaction_triggered.connect(
		_on_interaction_triggered
	)

	DialogueManager.dialogue_finished.connect(
		_on_dialogue_finished
	)

	DialogueManager.choice_selected.connect(
		_on_choice_selected
	)


func _load_story_objects() -> void:
	var json_resource: JSON = load(STORY_OBJECTS_PATH) as JSON

	if json_resource == null:
		push_error("Gagal memuat Story Objects: " + STORY_OBJECTS_PATH)
		return

	var parsed: Variant = json_resource.data

	if parsed is Dictionary:
		story_objects = parsed
	else:
		push_error("Format Story Objects tidak valid.")


# Menentukan audio berdasarkan object yang diinteraksikan.
func _get_audio_profile(object_id: String) -> String:
	match object_id:
		"child":
			return "child"

		"husband":
			return "husband"

		"past_self":
			return "middle"

		_:
			return "middle"


func _on_interaction_triggered(object_id: String) -> void:
	if DialogueManager.is_dialogue_active:
		return

	if not story_objects.has(object_id):
		return

	var entry: Variant = story_objects[object_id]

	if not entry is Dictionary:
		return

	var required_day: int = int(entry.get("day", 0))

	if GameManager.current_day < required_day:
		return

	# Mirror hanya menampilkan dialog default sebelum hari interpretasi.
	var interpretation_day: int = int(
		entry.get("interpretation_day", required_day)
	)

	if GameManager.current_day < interpretation_day:
		if object_id == "mirror":
			var default_lines: Array[String] = _to_string_array(
				entry.get("default_interaction", [])
			)

			if default_lines.is_empty():
				push_warning(
					"StoryObjectManager: Dialog default kosong untuk "
					+ object_id
				)
				return

			DialogueManager.start_dialogue(
				default_lines,
				_get_audio_profile(object_id)
			)

		return

	pending_object_id = object_id
	story_object_interacted.emit(object_id)

	var locked_id: String = (
		InterpretationManager.get_locked_interpretation(object_id)
	)

	if not locked_id.is_empty():
		_show_response(object_id, locked_id)
		return

	_start_narrative(entry)


func _start_narrative(entry: Dictionary) -> void:
	var lines: Array[String] = _to_string_array(
		entry.get("first_interaction", [])
	)

	if lines.is_empty():
		push_error(
			"StoryObjectManager: Narasi wajib belum tersedia untuk "
			+ pending_object_id
		)
		pending_object_id = ""
		return

	awaiting_narrative = true

	DialogueManager.start_dialogue(
		lines,
		_get_audio_profile(pending_object_id)
	)


func _on_dialogue_finished() -> void:
	if awaiting_response:
		var completed_id := pending_object_id

		awaiting_response = false
		pending_object_id = ""

		if not completed_id.is_empty():
			story_object_completed.emit(completed_id)

		return

	if awaiting_narrative:
		awaiting_narrative = false
		_start_choices()


func _start_choices() -> void:
	var entry: Variant = story_objects.get(pending_object_id)

	if not entry is Dictionary:
		return

	var raw_choices: Variant = entry.get("choices", {})

	if not raw_choices is Dictionary:
		push_error("StoryObjectManager: Format pilihan tidak valid.")
		return

	var choices: Dictionary = {}

	for choice_id in raw_choices:
		choices[str(choice_id)] = str(raw_choices[choice_id])

	if choices.size() != 3:
		push_error(
			"StoryObjectManager: Harus tersedia tiga pilihan interpretasi."
		)
		return

	print(
		"[StoryObjectManager] Membuka pilihan untuk: ",
		pending_object_id,
		" | Pilihan: ",
		choices
	)

	DialogueManager.start_choices(CHOICE_PROMPT, choices)


func _on_choice_selected(choice_id: String) -> void:
	if pending_object_id.is_empty():
		return

	var success: bool = InterpretationManager.lock_interpretation(
		pending_object_id,
		choice_id
	)

	if not success:
		push_warning(
			"StoryObjectManager: Gagal mengunci interpretasi."
		)
		return

	awaiting_response = true

	_show_response(
		pending_object_id,
		choice_id
	)


func _show_response(
	object_id: String,
	interpretation_id: String
) -> void:
	var entry: Variant = story_objects.get(object_id)

	if not entry is Dictionary:
		return

	var responses: Variant = entry.get("responses", {})

	if not responses is Dictionary:
		return

	var lines: Array[String] = _to_string_array(
		responses.get(interpretation_id, [])
	)

	if lines.is_empty():
		push_warning(
			"StoryObjectManager: Respons kosong untuk "
			+ object_id + " / " + interpretation_id
		)
		pending_object_id = ""
		awaiting_response = false
		return

	DialogueManager.start_dialogue(
		lines,
		_get_audio_profile(object_id)
	)


func _to_string_array(value: Variant) -> Array[String]:
	var result: Array[String] = []

	if value is Array:
		for item in value:
			result.append(str(item))

	return result


func reset() -> void:
	pending_object_id = ""
	awaiting_narrative = false
	awaiting_response = false
