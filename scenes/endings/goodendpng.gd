
extends Control

const CREDITS_SCENE := "res://scenes/credits/credits.tscn"
const GOOD_ENDING_BGM := "res://assets/audio/bgm/goodend.mp3"

const FADE_DURATION: float = 1.5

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

var fade_rect: ColorRect


func _ready() -> void:
	GameManager.player_controls_enabled = false

	_create_transition_overlay()

	SoundManager.play_good_ending_music()

	DialogueManager.finish_dialogue()
	DialogueManager.dialogue_finished.connect(
		_on_dialogue_finished,
		CONNECT_ONE_SHOT
	)

	DialogueManager.start_dialogue(GOOD_ENDING_DIALOGUE)


func _create_transition_overlay() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 100
	add_child(canvas)

	fade_rect = ColorRect.new()
	fade_rect.color = Color.BLACK
	fade_rect.color.a = 0.0
	fade_rect.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	canvas.add_child(fade_rect)


func _on_dialogue_finished() -> void:
	can_continue = true
	print("[GoodEnding] Press ENTER to continue to credits.")


func _fade_out() -> void:
	var tween := create_tween()

	tween.tween_property(
		fade_rect,
		"color:a",
		1.0,
		FADE_DURATION
	)

	await tween.finished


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
	can_continue = false
	get_viewport().set_input_as_handled()

	await _fade_out()

	var error := get_tree().change_scene_to_file(CREDITS_SCENE)

	if error != OK:
		transition_started = false
		can_continue = true
		fade_rect.color.a = 0.0

		push_error(
			"[GoodEnding] Gagal membuka Credits: %d" % error
		)
