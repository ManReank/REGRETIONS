
extends Node

signal nearby_object_changed(object: Area2D)
signal interaction_triggered(object_id: String)

var nearby_object: Area2D = null
var _candidates: Array[Area2D] = []


func reset() -> void:
	_candidates.clear()
	nearby_object = null
	nearby_object_changed.emit(null)

	print("[InteractionManager] Interaction state reset.")


func set_nearby_object(object: Area2D) -> void:
	if not _is_valid_candidate(object):
		return

	if not _candidates.has(object):
		_candidates.append(object)

	_refresh_nearby_object()


func clear_nearby_object(object: Area2D) -> void:
	_candidates.erase(object)
	_refresh_nearby_object()


func _is_valid_candidate(object: Area2D) -> bool:
	if not is_instance_valid(object):
		return false

	if not object.is_inside_tree():
		return false

	if not object.is_visible_in_tree():
		return false

	if not object.monitorable:
		return false

	if not object.has_method("interact"):
		return false

	return true


func _refresh_nearby_object() -> void:
	var valid: Array[Area2D] = []

	for candidate in _candidates:
		if _is_valid_candidate(candidate):
			valid.append(candidate)

	_candidates = valid

	var new_nearby: Area2D = null

	if not _candidates.is_empty():
		new_nearby = _candidates[_candidates.size() - 1]

	if new_nearby != nearby_object:
		nearby_object = new_nearby
		nearby_object_changed.emit(nearby_object)

	print(
		"[InteractionManager] Candidates: ",
		_candidates.size(),
		" | Nearby: ",
		nearby_object
	)


func interact() -> void:
	if not _is_valid_candidate(nearby_object):
		print("[InteractionManager] No valid nearby object.")
		_refresh_nearby_object()
		return

	var object_id: String = str(nearby_object.get("object_id"))

	if object_id.is_empty():
		push_warning("[InteractionManager] Nearby object has empty object_id.")
		return

	print("[InteractionManager] Interacting with: ", object_id)

	nearby_object.interact()
	interaction_triggered.emit(object_id)


func notify_interaction(object_id: String) -> void:
	interaction_triggered.emit(object_id)
