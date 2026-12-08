extends Node

signal room_state_changed(day: int, state: Dictionary)

var current_room_state: Dictionary = {}
var available_characters: Array[String] = []


const DAILY_OBJECTS: Dictionary = {
	1: ["flower_wreath"],
	2: ["baby_clothes"],
	3: ["knife"],
	4: ["blood_stain"],
	5: ["wedding_ring"],
	6: ["red_scribble"],
	7: ["mirror"]
}


const DAILY_CONDITIONS: Dictionary = {
	1: "normal",
	2: "normal",
	3: "normal",
	4: "conflict",
	5: "corrupted",
	6: "confrontation",
	7: "resolution"
}


# Jadwal NPC baru.
const DAILY_CHARACTERS: Dictionary = {
	1: ["past_self"],
	2: ["child"],
	3: ["husband"],
	4: [],
	5: ["past_self"],
	6: [],
	7: []
}


func _ready() -> void:
	GameManager.day_started.connect(_on_day_started)


# Dipanggil WhiteRoomController berdasarkan scene NPC
# yang benar-benar tersedia di White Room.
func set_available_characters(
	characters: Array[String]
) -> void:
	available_characters = characters.duplicate()

	if current_room_state.is_empty():
		return

	current_room_state["available_characters"] = (
		available_characters.duplicate()
	)

	var objects: Array = current_room_state.get(
		"visible_objects",
		[]
	)

	var scheduled_characters: Array = (
		current_room_state.get(
			"visible_characters",
			[]
		)
	)

	current_room_state["required_sources"] = (
		_build_required_sources(
			objects,
			scheduled_characters
		)
	)

	var day: int = int(current_room_state.get("day", 1))

	room_state_changed.emit(
		day,
		get_current_room_state()
	)


func _on_day_started(day: int) -> void:
	if not DAILY_OBJECTS.has(day):
		push_warning(
			"RoomStateManager: Unknown day %d" % day
		)
		return

	var visible_objects: Array[String] = []

	# Objek cerita terakumulasi dari hari sebelumnya.
	for previous_day in range(1, day + 1):
		var daily_objects: Array = DAILY_OBJECTS[previous_day]

		for object_id in daily_objects:
			var id: String = str(object_id)

			if not visible_objects.has(id):
				visible_objects.append(id)

	var visible_characters: Array[String] = []

	# NPC hanya mengikuti jadwal hari aktif.
	var daily_characters: Array = DAILY_CHARACTERS[day]

	for character_id in daily_characters:
		visible_characters.append(str(character_id))

	current_room_state = {
		"day": day,
		"condition": DAILY_CONDITIONS[day],
		"visible_objects": visible_objects,
		"visible_characters": visible_characters,
		"available_characters": available_characters.duplicate()
	}

	current_room_state["required_sources"] = (
		_build_required_sources(
			visible_objects,
			visible_characters
		)
	)

	room_state_changed.emit(
		day,
		get_current_room_state()
	)

	print("Room State: ", get_current_room_state())
	print("Required Sources: ", get_required_sources())


func _build_required_sources(
	objects: Array,
	characters: Array
) -> Array[String]:
	var sources: Array[String] = []

	for object_id in objects:
		var id: String = str(object_id)

		if not sources.has(id):
			sources.append(id)

	# NPC hanya diwajibkan jika scene-nya tersedia.
	for character_id in characters:
		var id: String = str(character_id)

		if (
			available_characters.has(id)
			and not sources.has(id)
		):
			sources.append(id)

	return sources


func get_required_sources() -> Array[String]:
	var result: Array[String] = []

	var raw: Variant = current_room_state.get(
		"required_sources",
		[]
	)

	if raw is Array:
		for source_id in raw:
			result.append(str(source_id))

	return result


func get_current_room_state() -> Dictionary:
	return current_room_state.duplicate(true)
