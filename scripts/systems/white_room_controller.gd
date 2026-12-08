
extends Node2D

var object_nodes: Dictionary = {}
var npc_nodes: Dictionary = {}

var decorations_node: Node2D

# Menyimpan Tween dan skala asli objek Scribble.
var scribble_tween: Tween
var scribble_base_scale: Vector2 = Vector2.ONE
var scribble_scale_initialized: bool = false


# Retakan dinding bertambah sampai seluruhnya terlihat pada hari ke-5.
const DAILY_CRACKS: Dictionary = {
	1: [],
	2: ["Sprite2D3"],
	3: ["Sprite2D3", "Sprite2D4"],
	4: ["Sprite2D3", "Sprite2D4", "Sprite2D5", "Sprite2D6"],
	5: [
		"Sprite2D3",
		"Sprite2D4",
		"Sprite2D5",
		"Sprite2D6",
		"Sprite2D8",
		"Sprite2D9"
	],
	6: [
		"Sprite2D3",
		"Sprite2D4",
		"Sprite2D5",
		"Sprite2D6",
		"Sprite2D8",
		"Sprite2D9"
	],
	7: [
		"Sprite2D3",
		"Sprite2D4",
		"Sprite2D5",
		"Sprite2D6",
		"Sprite2D8",
		"Sprite2D9"
	]
}


# Coretan merah dekorasi pada dinding.
const RED_SCRIBBLES: Array[String] = [
	"Sprite2D",
	"Sprite2D2",
	"Sprite2D7"
]


func _ready() -> void:
	_setup_object_nodes()
	_setup_npc_nodes()

	decorations_node = get_node_or_null(
		"WorldObjects/Decorations"
	)

	RoomStateManager.room_state_changed.connect(
		_on_room_state_changed
	)

	_set_all_objects_inactive()
	_set_all_npcs_inactive()

	# Laporkan NPC yang scene-nya benar-benar tersedia.
	var available_npcs: Array[String] = []

	for character_id in npc_nodes:
		var npc_node: Node = npc_nodes[character_id]

		if is_instance_valid(npc_node):
			available_npcs.append(character_id)

	RoomStateManager.set_available_characters(
		available_npcs
	)

	var current_state: Dictionary = (
		RoomStateManager.get_current_room_state()
	)

	if not current_state.is_empty():
		_apply_room_state(current_state)


func _setup_object_nodes() -> void:
	object_nodes = {
		"flower_wreath": get_node_or_null(
			"WorldObjects/Interactables/Flower"
		),
		"baby_clothes": get_node_or_null(
			"WorldObjects/Interactables/Clothes"
		),
		"knife": get_node_or_null(
			"WorldObjects/Interactables/Knife"
		),
		"blood_stain": get_node_or_null(
			"WorldObjects/Interactables/Stain"
		),
		"wedding_ring": get_node_or_null(
			"WorldObjects/Interactables/Ring"
		),
		"red_scribble": get_node_or_null(
			"WorldObjects/Interactables/Scribble"
		),
		"mirror": get_node_or_null(
			"WorldObjects/Interactables/Mirror"
		)
	}

	# Simpan skala asli Scribble sebelum objek dinonaktifkan.
	var scribble: Node = object_nodes.get("red_scribble")

	if scribble is Node2D:
		scribble_base_scale = scribble.scale
		scribble_scale_initialized = true
	else:
		push_warning(
			"WhiteRoomController: Interactable Scribble tidak ditemukan "
			+ "atau root-nya bukan Node2D."
		)


func _setup_npc_nodes() -> void:
	npc_nodes = {
		"past_self": get_node_or_null(
			"Characters/NPCs/PastSelf"
		),
		"husband": get_node_or_null(
			"Characters/NPCs/Husband"
		),
		"child": get_node_or_null(
			"Characters/NPCs/Child"
		)
	}


func _set_all_objects_inactive() -> void:
	for object_id in object_nodes:
		var object_node: Node = object_nodes[object_id]

		if not is_instance_valid(object_node):
			push_warning(
				"WhiteRoomController: Node objek tidak ditemukan: "
				+ object_id
			)
			continue

		_set_node_active(object_node, false)

	if is_instance_valid(decorations_node):
		decorations_node.visible = false


func _set_all_npcs_inactive() -> void:
	for character_id in npc_nodes:
		var npc_node: Node = npc_nodes[character_id]

		if not is_instance_valid(npc_node):
			continue

		_set_node_active(npc_node, false)


func _set_node_active(
	target_node: Node,
	active: bool
) -> void:
	if target_node is CanvasItem:
		(target_node as CanvasItem).visible = active

	_set_collision_nodes_active(target_node, active)


func _set_collision_nodes_active(
	target_node: Node,
	active: bool
) -> void:
	if target_node is CollisionPolygon2D:
		target_node.set_deferred("disabled", not active)

	elif target_node is CollisionShape2D:
		target_node.set_deferred("disabled", not active)

	elif target_node is Area2D:
		target_node.set_deferred("monitoring", active)
		target_node.set_deferred("monitorable", active)

	for child in target_node.get_children():
		_set_collision_nodes_active(child, active)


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

		_set_node_active(
			object_node,
			visible_objects.has(object_id)
		)

	var visible_characters: Array = state.get(
		"visible_characters",
		[]
	)

	for character_id in npc_nodes:
		var npc_node: Node = npc_nodes[character_id]

		if not is_instance_valid(npc_node):
			continue

		_set_node_active(
			npc_node,
			visible_characters.has(character_id)
		)

	var day: int = int(state.get("day", 1))

	# Animasi hanya untuk objek interactable hari ke-6.
	_update_interactable_scribble(
		day >= 6 and visible_objects.has("red_scribble")
	)

	_apply_decorations(day)

	print(
		"WhiteRoom updated. Day: ",
		day,
		" | Objects: ",
		visible_objects,
		" | NPCs: ",
		visible_characters
	)


func _apply_decorations(day: int) -> void:
	_apply_wall_progression(day)

	if not is_instance_valid(decorations_node):
		return

	decorations_node.visible = day >= 4

	for child in decorations_node.get_children():
		if child is Sprite2D:
			var is_red_scribble: bool = (
				child.name.begins_with("RedScribble")
			)

			var is_blood_stain: bool = (
				child.name.begins_with("BloodStain")
			)

			if is_red_scribble:
				child.visible = day >= 6
			elif is_blood_stain:
				child.visible = day >= 4


func _apply_wall_progression(day: int) -> void:
	var visible_cracks: Array = DAILY_CRACKS.get(
		day,
		[]
	)

	# Atur semua retakan berdasarkan hari aktif.
	for crack_name in DAILY_CRACKS[5]:
		var crack_node: Node = get_node_or_null(
			"Ground/" + crack_name
		)

		if crack_node is Sprite2D:
			crack_node.visible = visible_cracks.has(crack_name)
		else:
			push_warning(
				"WhiteRoomController: Sprite retakan tidak ditemukan: "
				+ crack_name
			)

	# Coretan dekorasi tetap statis dan muncul mulai hari ke-6.
	for scribble_name in RED_SCRIBBLES:
		var scribble_node: Node = get_node_or_null(
			"Ground/" + scribble_name
		)

		if scribble_node is Sprite2D:
			scribble_node.visible = day >= 6
		else:
			push_warning(
				"WhiteRoomController: Sprite coretan merah tidak ditemukan: "
				+ scribble_name
			)

	print(
		"[WallProgression] Day: ",
		day,
		" | Cracks: ",
		visible_cracks.size(),
		" | Red scribbles: ",
		day >= 6
	)


func _update_interactable_scribble(active: bool) -> void:
	var scribble_node: Node = object_nodes.get(
		"red_scribble"
	)

	if not is_instance_valid(scribble_node):
		return

	if not scribble_node is Node2D:
		push_warning(
			"WhiteRoomController: Interactable Scribble harus berupa Node2D."
		)
		return

	var scribble := scribble_node as Node2D

	if active:
		_start_interactable_scribble_pulse(scribble)
	else:
		_stop_interactable_scribble_pulse(scribble)


func _start_interactable_scribble_pulse(
	scribble: Node2D
) -> void:
	# Jangan membuat Tween baru jika animasi masih berjalan.
	if scribble_tween != null and scribble_tween.is_running():
		return

	# Pastikan skala awal sudah tersedia.
	if not scribble_scale_initialized:
		scribble_base_scale = scribble.scale
		scribble_scale_initialized = true

	# Pastikan animasi dimulai dari skala asli.
	scribble.scale = scribble_base_scale

	var tween := create_tween()
	tween.set_loops()

	# Denyutan pertama.
	tween.tween_property(
		scribble,
		"scale",
		scribble_base_scale * 1.08,
		0.12
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween.tween_property(
		scribble,
		"scale",
		scribble_base_scale,
		0.12
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	# Denyutan kedua, sedikit lebih kuat.
	tween.tween_property(
		scribble,
		"scale",
		scribble_base_scale * 1.15,
		0.15
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween.tween_property(
		scribble,
		"scale",
		scribble_base_scale,
		0.16
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	# Jeda sebelum denyutan berikutnya.
	tween.tween_interval(0.75)

	scribble_tween = tween


func _stop_interactable_scribble_pulse(
	scribble: Node2D
) -> void:
	if scribble_tween != null:
		if scribble_tween.is_running():
			scribble_tween.kill()

		scribble_tween = null

	# Kembalikan skala hanya jika skala asli sudah tersimpan.
	if scribble_scale_initialized:
		scribble.scale = scribble_base_scale
