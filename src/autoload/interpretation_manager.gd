
extends Node

signal interpretation_locked(source_id: String, interpretation_id: String)
signal scores_changed(scores: Dictionary)

const VALID_INTERPRETATIONS: Array[String] = [
	"denial",
	"self_blame",
	"acceptance"
]

# Menyimpan interpretasi yang sudah dikunci berdasarkan sumbernya.
# Sumber dapat berupa objek atau NPC.
var locked_interpretations: Dictionary = {}

var scores: Dictionary = {
	"denial": 0,
	"self_blame": 0,
	"acceptance": 0
}


func lock_interpretation(
	source_id: String,
	interpretation_id: String
) -> bool:
	if source_id.is_empty():
		push_warning(
			"InterpretationManager: Source ID tidak boleh kosong."
		)
		return false

	if not VALID_INTERPRETATIONS.has(interpretation_id):
		push_warning(
			"InterpretationManager: Interpretasi tidak valid: %s"
			% interpretation_id
		)
		return false

	# Satu sumber hanya boleh menghasilkan satu poin interpretasi.
	if locked_interpretations.has(source_id):
		return false

	locked_interpretations[source_id] = interpretation_id
	scores[interpretation_id] += 1

	interpretation_locked.emit(source_id, interpretation_id)
	scores_changed.emit(get_scores())

	return true


func get_locked_interpretation(source_id: String) -> String:
	return str(locked_interpretations.get(source_id, ""))


func has_locked_interpretation(source_id: String) -> bool:
	return locked_interpretations.has(source_id)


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
