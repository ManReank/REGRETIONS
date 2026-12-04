extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameManager.start_new_game()

	print("Current day: ", GameManager.current_day)
	print("Room state: ", RoomStateManager.get_current_room_state())
