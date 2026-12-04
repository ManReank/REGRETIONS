extends Node

signal interpretation_locked(object_id: String, interpretation_id: String)
signal scores_changed(scores: Dictionary)

const VALID_INTERPRETATIONS: Array[String] = [
	"denial",
	"self_blame",
	"acceptance"
]

var locked_interpretations: Dictionary = {}

var scores: Dictionary = {
	"denial": 0,
	"self_blame": 0,
	"acceptance": 0
}


func lock_interpretation(object_id: String, interpretation_id: String) -> bool:
	if object_id.is_empty():
		push_warning("InterpretationManager: Object ID tidak boleh kosong.")
		return false

	if not VALID_INTERPRETATIONS.has(interpretation_id):
		push_warning(
			"InterpretationManager: Interpretasi tidak valid: %s" % interpretation_id
		)
		return false

	# Interpretasi objek yang sudah terkunci tidak boleh diubah.
	if locked_interpretations.has(object_id):
		return false

	locked_interpretations[object_id] = interpretation_id
	scores[interpretation_id] += 1

	interpretation_locked.emit(object_id, interpretation_id)
	scores_changed.emit(get_scores())

	return true


func get_locked_interpretation(object_id: String) -> String:
	return str(locked_interpretations.get(object_id, ""))


func has_locked_interpretation(object_id: String) -> bool:
	return locked_interpretations.has(object_id)


func get_scores() -> Dictionary:
	return scores.duplicate(true)


func reset_interpretations() -> void:
	locked_interpretations.clear()

	scores = {
		"denial": 0,
		"self_blame": 0,
		"acceptance": 0
	}

	scores_changed.emit(get_scores())
