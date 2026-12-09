extends Control

signal narration_finished
signal narration_displayed

const CHARACTERS_PER_SECOND: float = 35.0

@onready var narration_text: Label = $NarrationText

var lines: Array[String] = []
var current_line_index: int = 0

var is_active: bool = false
var is_typing: bool = false
var typing_accumulator: float = 0.0
var auto_complete: bool = false


func _ready() -> void:
	add_to_group("narration_ui")
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func play(narration_lines: Array[String]) -> void:
	lines = narration_lines.duplicate()
	current_line_index = 0
	auto_complete = false

	if lines.is_empty():
		narration_finished.emit()
		return

	is_active = true
	show()
	_show_current_line()


func play_once(full_text: String) -> void:
	lines.clear()
	current_line_index = 0
	auto_complete = true

	if full_text.is_empty():
		is_active = false
		is_typing = false
		narration_displayed.emit()
		return

	is_active = true
	show()

	narration_text.text = full_text
	narration_text.visible_characters = 0

	typing_accumulator = 0.0
	is_typing = true


func _process(delta: float) -> void:
	if not is_active or not is_typing:
		return

	typing_accumulator += delta * CHARACTERS_PER_SECOND

	var characters_to_show := int(typing_accumulator)

	if characters_to_show <= 0:
		return

	typing_accumulator -= characters_to_show

	var total_characters := narration_text.get_total_character_count()

	narration_text.visible_characters = mini(
		narration_text.visible_characters + characters_to_show,
		total_characters
	)

	if narration_text.visible_characters >= total_characters:
		_finish_typing()


func _unhandled_input(event: InputEvent) -> void:
	if not is_active:
		return

	if not event.is_action_pressed("interact"):
		return

	get_viewport().set_input_as_handled()

	if is_typing:
		_finish_typing()
	elif not auto_complete:
		_next_line()


func _show_current_line() -> void:
	narration_text.text = lines[current_line_index]
	narration_text.visible_characters = 0

	typing_accumulator = 0.0
	is_typing = true


func _finish_typing() -> void:
	narration_text.visible_characters = -1
	is_typing = false

	if auto_complete:
		is_active = false
		narration_displayed.emit()


func _next_line() -> void:
	current_line_index += 1

	if current_line_index >= lines.size():
		_finish_narration()
		return

	_show_current_line()


func _finish_narration() -> void:
	is_active = false
	is_typing = false
	hide()

	narration_finished.emit()
