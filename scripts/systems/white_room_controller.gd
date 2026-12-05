
extends Node2D

var object_nodes: Dictionary = {}


func _ready() -> void:
	object_nodes = {
		"flower_wreath": get_node_or_null(
			"WorldObjects/Interactables/Flower"
		),
		"baby_clothes": get_node_or_null(
			"WorldObjects/Interactables/Clothes"
		),
		"mirror": get_node_or_null(
			"WorldObjects/Interactables/Mirror"
		)
	}

	RoomStateManager.room_state_changed.connect(
		_on_room_state_changed
	)

	_set_all_objects_inactive()

	var current_state: Dictionary = (
		RoomStateManager.get_current_room_state()
	)

	if not current_state.is_empty():
		_apply_room_state(current_state)


func _set_all_objects_inactive() -> void:
	for object_id in object_nodes:
		var object_node: Node = object_nodes[object_id]

		if not is_instance_valid(object_node):
			push_warning(
				"WhiteRoomController: Node tidak ditemukan: "
				+ object_id
			)
			continue

		object_node.visible = false

		if object_node is Area2D:
			object_node.set_deferred("monitoring", false)
			object_node.set_deferred("monitorable", false)


func _on_room_state_changed(
	_day: int,
	state: Dictionary
) -> void:
	_apply_room_state(state)


func _apply_room_state(state: Dictionary) -> void:
	var visible_objects: Array = state.get(
		"visible_objects",
		[]
	)

	for object_id in object_nodes:
		var object_node: Node = object_nodes[object_id]

		if not is_instance_valid(object_node):
			continue

		var is_active: bool = visible_objects.has(object_id)

		object_node.visible = is_active

		if object_node is Area2D:
			object_node.set_deferred("monitoring", is_active)
			object_node.set_deferred("monitorable", is_active)

	print(
		"WhiteRoom updated. Day: ",
		state.get("day", 0),
		" | Objects: ",
		visible_objects
	)
