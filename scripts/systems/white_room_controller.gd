
extends Node2D

var object_nodes: Dictionary = {}


func _ready() -> void:
	# Referensi objek yang sudah tersedia di WhiteRoom.
	object_nodes = {
		"flower_wreath": get_node_or_null(
			"WorldObjects/Interactables/FlowerWreath"
		),
		"mirror": get_node_or_null(
			"WorldObjects/Interactables/Mirror"
		)
	}

	# Sembunyikan semua objek sebelum state hari diterapkan.
	for object_node in object_nodes.values():
		if object_node != null:
			object_node.visible = false

	RoomStateManager.room_state_changed.connect(
		_on_room_state_changed
	)

	# Terapkan state jika sudah tersedia.
	var current_state := RoomStateManager.get_current_room_state()

	if not current_state.is_empty():
		_apply_room_state(current_state)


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
		var object_node: CanvasItem = object_nodes[object_id]

		if object_node == null:
			continue

		object_node.visible = visible_objects.has(object_id)

	print(
		"WhiteRoom updated. Day: ",
		state.get("day", 0),
		" | Objects: ",
		visible_objects
	)
