
extends StaticBody2D

signal ending_requested


func _ready() -> void:
	InteractionManager.interaction_triggered.connect(
		_on_interaction_triggered
	)


func _on_interaction_triggered(source_id: String) -> void:
	if source_id != "door":
		return

	if DialogueManager.is_dialogue_active:
		return

	if GameManager.current_day < 7:
		_show_locked_dialogue()
		return

	if not InterpretationManager.has_locked_interpretation(
		"mirror"
	):
		_show_locked_dialogue()
		return

	print("[DoorController] Ending requested.")
	ending_requested.emit()


func _show_locked_dialogue() -> void:
	var lines: Array[String] = (
		DialogueManager.get_interaction_lines(
			"door",
			GameManager.current_day
		)
	)

	if lines.is_empty():
		lines.append("Pintunya terkunci.")

	DialogueManager.start_dialogue(lines)

