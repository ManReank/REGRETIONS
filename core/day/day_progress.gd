
extends Node

signal day_transition_requested

const SLEEP_SOURCE_ID: String = "bed"
const LOCKED_DIALOGUE_KEY: String = "bed_locked"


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
		if not InterpretationManager.has_locked_interpretation(
			source_id
		):
			missing.append(source_id)

	return missing


func can_end_day() -> bool:
	return get_missing_sources().is_empty()


func _on_day_started(day: int) -> void:
	print(
		"[DayProgress] Hari: ", day,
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
		"[DayProgress] Interpretasi selesai: ", source_id,
		" | Hari: ", GameManager.current_day,
		" | Sisa: ", get_missing_sources()
	)


func _try_sleep() -> void:
	if DialogueManager.is_dialogue_active:
		return

	# Hari ketujuh tidak lagi menggunakan mekanisme tidur.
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
