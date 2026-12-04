extends Node

signal nearby_object_changed(object: Area2D)
signal interaction_triggered(object_id: String)

var nearby_object: Area2D = null
var _candidates: Array[Area2D] = []


func set_nearby_object(object: Area2D) -> void:
	if not _candidates.has(object):
		_candidates.append(object)
	_refresh_nearby_object()


func clear_nearby_object(object: Area2D) -> void:
	_candidates.erase(object)
	_refresh_nearby_object()


func _refresh_nearby_object() -> void:
	var valid: Array[Area2D] = []
	for candidate in _candidates:
		if is_instance_valid(candidate):
			valid.append(candidate)
	_candidates = valid

	var new_nearby: Area2D = null
	if not _candidates.is_empty():
		new_nearby = _candidates[_candidates.size() - 1]

	if new_nearby != nearby_object:
		nearby_object = new_nearby
		nearby_object_changed.emit(nearby_object)


func interact() -> void:
	if nearby_object == null:
		return

	if not is_instance_valid(nearby_object):
		_refresh_nearby_object()
		return

	if nearby_object.has_method("interact"):
		nearby_object.interact()

		if "object_id" in nearby_object:
			interaction_triggered.emit(nearby_object.object_id)


func notify_interaction(object_id: String) -> void:
	interaction_triggered.emit(object_id)
