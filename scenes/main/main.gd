
extends Node2D

const OPENING_DIALOGUE: Array[String] = [
	"Di mana aku...? Tempat apa ini?",
	"Semuanya terasa begitu asing, tetapi entah mengapa aku merasa pernah berada di sini.",
	"Aku mencoba mengingat sesuatu, tetapi pikiranku hanya dipenuhi potongan-potongan yang tidak utuh.",
	"Siapa aku sebenarnya? Dan mengapa aku tidak bisa mengingat apa pun?",
	"Ruangan ini begitu sunyi. Hanya ada benda-benda di sekelilingku, seolah semuanya menyimpan sesuatu yang tidak bisa kuingat.",
	"Mungkin jika aku mencoba melihat sekeliling, aku bisa menemukan jawaban."
]

var _opening_dialogue_active: bool = false


func _ready() -> void:
	GameManager.start_new_game()

	# Kunci kontrol sampai monolog pembuka selesai.
	GameManager.player_controls_enabled = false

	_opening_dialogue_active = true

	DialogueManager.dialogue_finished.connect(
		_on_opening_dialogue_finished,
		CONNECT_ONE_SHOT
	)

	DialogueManager.start_dialogue(OPENING_DIALOGUE)

	print("[Main] Current day: ", GameManager.current_day)
	print(
		"[Main] Room state: ",
		RoomStateManager.get_current_room_state()
	)
	print("[Main] Opening dialogue started.")


func _on_opening_dialogue_finished() -> void:
	if not _opening_dialogue_active:
		return

	_opening_dialogue_active = false
	GameManager.player_controls_enabled = true

	print("[Main] Opening dialogue finished. Player controls enabled.")
