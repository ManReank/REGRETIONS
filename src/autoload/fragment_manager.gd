
extends Node

var fragment_started_today: bool = false


func _ready() -> void:
	GameManager.day_started.connect(_on_day_started)
	InteractionManager.interaction_triggered.connect(_on_interaction_triggered)


func _on_day_started(_day: int) -> void:
	fragment_started_today = false


func _on_interaction_triggered(object_id: String) -> void:
	if fragment_started_today:
		return

	if DialogueManager.is_dialogue_active:
		return

	var day: int = GameManager.current_day
	var fragment_object: String = _get_fragment_object(day)

	if fragment_object.is_empty():
		push_warning("FragmentManager: Fragment object tidak ditemukan untuk Day %d" % day)
		return

	if object_id != fragment_object:
		return

	var lines: Array[String] = DialogueManager.get_interaction_lines(
		fragment_object,
		day
	)

	if lines.is_empty():
		push_warning("FragmentManager: Dialog fragment tidak ditemukan untuk %s" % fragment_object)
		return

	fragment_started_today = true
	DialogueManager.start_dialogue(lines)


func _get_fragment_object(day: int) -> String:
	var entry: Variant = DayProgress.days_data.get(str(day))

	if not entry is Dictionary:
		return ""

	return str(entry.get("fragment_object", ""))
