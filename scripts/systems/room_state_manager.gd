
extends Node

signal room_state_changed(day: int, state: Dictionary)

var current_room_state: Dictionary = {}


# Objek cerita baru yang muncul pada setiap hari.
# Objek dari hari sebelumnya tetap berada di ruangan.
const DAILY_OBJECTS: Dictionary = {
	1: ["flower_wreath"],
	2: ["baby_clothes"],
	3: ["knife"],
	4: ["blood_stain"],
	5: ["wedding_ring"],
	6: ["red_scribble"],
	7: ["mirror"]
}


# Kondisi ruangan setiap hari.
const DAILY_CONDITIONS: Dictionary = {
	1: "normal",
	2: "normal",
	3: "normal",
	4: "conflict",
	5: "corrupted",
	6: "confrontation",
	7: "resolution"
}


# NPC hanya muncul sesuai jadwal hari aktif.
const DAILY_CHARACTERS: Dictionary = {
	1: [],
	2: ["child"],
	3: ["child", "husband"],
	4: ["child", "husband"],
	5: ["past_self"],
	6: ["past_self", "child", "husband"],
	7: []
}


func _ready() -> void:
	GameManager.day_started.connect(_on_day_started)


func _on_day_started(day: int) -> void:
	if not DAILY_OBJECTS.has(day):
		push_warning(
			"RoomStateManager: Unknown day %d" % day
		)
		return

	var visible_objects: Array[String] = []

	# Akumulasi objek dari hari pertama sampai hari aktif.
	for previous_day in range(1, day + 1):
		var daily_objects: Array = DAILY_OBJECTS[previous_day]

		for object_id in daily_objects:
			var id: String = str(object_id)

			if not visible_objects.has(id):
				visible_objects.append(id)

	var visible_characters: Array[String] = []

	# NPC hanya diambil dari jadwal hari aktif.
	var daily_characters: Array = DAILY_CHARACTERS[day]

	for character_id in daily_characters:
		visible_characters.append(str(character_id))

	current_room_state = {
		"day": day,
		"condition": DAILY_CONDITIONS[day],
		"visible_objects": visible_objects,
		"visible_characters": visible_characters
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
	objects: Array[String],
	characters: Array[String]
) -> Array[String]:
	var sources: Array[String] = []

	for object_id in objects:
		sources.append(object_id)

	for character_id in characters:
		sources.append(character_id)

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
