extends Control

const CREDITS_SCENE := "res://scenes/credits/credits.tscn"

const GOOD_ENDING_DIALOGUE: Array[String] = [
	"Eira berdiri di hadapan pusara itu.",
	"Angin berembus pelan, membawa kelopak bunga melewati tanah yang basah.",
	"Untuk pertama kalinya, ia tidak berusaha menghindari kenangan itu.",
	"Ada hal-hal yang tidak bisa diubah. Ada kehilangan yang tidak bisa dibatalkan.",
	"Namun, ia masih bisa memilih untuk melangkah.",
	"Eira: Selamat tinggal."
]

var can_continue := false
var transition_started := false


func _ready() -> void:
	GameManager.player_controls_enabled = false

	DialogueManager.finish_dialogue()
	DialogueManager.dialogue_finished.connect(
		_on_dialogue_finished,
		CONNECT_ONE_SHOT
	)

	DialogueManager.start_dialogue(GOOD_ENDING_DIALOGUE)


func _on_dialogue_finished() -> void:
	can_continue = true
	print("[GoodEnding] Press ENTER to continue to credits.")


func _input(event: InputEvent) -> void:
	if not can_continue or transition_started:
		return

	if not event is InputEventKey:
		return

	if not event.pressed or event.echo:
		return

	if event.keycode not in [KEY_ENTER, KEY_KP_ENTER]:
		return

	transition_started = true
	get_viewport().set_input_as_handled()

	var error := get_tree().change_scene_to_file(CREDITS_SCENE)

	if error != OK:
		transition_started = false
		push_error("[GoodEnding] Gagal membuka Credits: " + str(error))
