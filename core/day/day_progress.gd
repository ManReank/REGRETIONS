
extends Node

signal day_transition_requested
signal day_transition_from_black_requested

const SLEEP_SOURCE_ID: String = "bed"
const LOCKED_DIALOGUE_KEY: String = "bed_locked"

const EVENT_ONLY_SOURCES: Dictionary = {
	4: ["door_day4"]
}

var completed_event_sources: Array[String] = []


func _ready() -> void:
	GameManager.day_started.connect(_on_day_started)
	InteractionManager.interaction_triggered.connect(
		_on_interaction_triggered
	)
	InterpretationManager.interpretation_locked.connect(
		_on_interpretation_locked
	)


func get_missing_sources() -> Array[String]:
	var missing: Array[String] = []

	for source_id in RoomStateManager.get_required_sources():
		if _is_event_only_source(source_id):
			if completed_event_sources.has(source_id):
				continue

			missing.append(source_id)
			continue

		if not InterpretationManager.has_locked_interpretation(source_id):
			missing.append(source_id)

	return missing


func can_end_day() -> bool:
	return get_missing_sources().is_empty()


func complete_event_source(source_id: String) -> void:
	if not _is_event_only_source(source_id):
		push_warning(
			"DayProgress: Bukan sumber event khusus: " + source_id
		)
		return

	if not RoomStateManager.get_required_sources().has(source_id):
		push_warning(
			"DayProgress: Sumber tidak diwajibkan hari ini: " + source_id
		)
		return

	if completed_event_sources.has(source_id):
		return

	completed_event_sources.append(source_id)

	print(
		"[DayProgress] Event selesai: ",
		source_id,
		" | Sisa: ",
		get_missing_sources()
	)


func _is_event_only_source(source_id: String) -> bool:
	var sources: Array = EVENT_ONLY_SOURCES.get(
		GameManager.current_day,
		[]
	)

	return sources.has(source_id)


func _on_day_started(day: int) -> void:
	completed_event_sources.clear()

	print(
		"[DayProgress] Hari: ",
		day,
		" | Sumber wajib: ",
		RoomStateManager.get_required_sources()
	)


func _on_interaction_triggered(source_id: String) -> void:
	if source_id != SLEEP_SOURCE_ID:
		return

	_try_sleep()


func _on_interpretation_locked(
	source_id: String,
	_interpretation_id: String
) -> void:
	if not RoomStateManager.get_required_sources().has(source_id):
		return

	print(
		"[DayProgress] Interpretasi selesai: ",
		source_id,
		" | Hari: ",
		GameManager.current_day,
		" | Sisa: ",
		get_missing_sources()
	)


func _try_sleep() -> void:
	if DialogueManager.is_dialogue_active:
		return

	if GameManager.current_day >= GameManager.TOTAL_DAYS:
		return

	var missing: Array[String] = get_missing_sources()

	if not missing.is_empty():
		print(
			"[DayProgress] Belum bisa tidur. Sumber tersisa: ",
			missing
		)

		var lines: Array[String] = (
			DialogueManager.get_interaction_lines(
				LOCKED_DIALOGUE_KEY,
				GameManager.current_day
			)
		)

		DialogueManager.start_dialogue(lines)
		return

	day_transition_requested.emit()


func reset() -> void:
	completed_event_sources.clear()
