
extends Node

signal room_state_changed(day: int, state: Dictionary)

var current_room_state: Dictionary = {}

# Objek baru yang muncul pada setiap hari.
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

# Karakter yang muncul pada setiap hari.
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
		push_warning("RoomStateManager: Unknown day %d" % day)
		return

	var visible_objects: Array[String] = []

	# Akumulasi objek dari hari pertama sampai hari aktif.
	for previous_day in range(1, day + 1):
		for object_id in DAILY_OBJECTS[previous_day]:
			if not visible_objects.has(object_id):
				visible_objects.append(object_id)

	current_room_state = {
		"day": day,
		"condition": DAILY_CONDITIONS[day],
		"visible_objects": visible_objects,
		"visible_characters": DAILY_CHARACTERS[day].duplicate()
	}

	room_state_changed.emit(day, get_current_room_state())


func get_current_room_state() -> Dictionary:
	return current_room_state.duplicate(true)
