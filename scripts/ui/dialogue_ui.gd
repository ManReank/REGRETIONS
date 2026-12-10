
extends Control

@onready var dialogue_panel: PanelContainer = $DialoguePanel
@onready var dialogue_text: Label = $DialoguePanel/DialogueText

const PANEL_TOP: float = -130.0
const PANEL_BOTTOM: float = -30.0

const FONT_SIZE: int = 32
const NORMAL_TEXT: Color = Color(0.85, 0.85, 0.85)
const SELECTED_TEXT: Color = Color.WHITE
const OUTLINE_COLOR: Color = Color.WHITE

# Typewriter
const CHARACTERS_PER_SECOND: float = 35.0

# Audio karakter berdasarkan object.
const VOICE_STREAMS: Dictionary = {
	"middle": preload("res://assets/audio/sfx/manifesto middle.mp3"),
	"child": preload("res://assets/audio/sfx/manifesto npc.mp3"),
	"husband": preload("res://assets/audio/sfx/manifesto low.mp3")
}

# Volume masing-masing karakter dalam dB.
const VOICE_VOLUMES: Dictionary = {
	"middle": -10.0,
	"child": -12.0,
	"husband": -4.0
}

var _voice_player: AudioStreamPlayer
var _current_voice_stream: AudioStream

var content_container: VBoxContainer
var choice_container: VBoxContainer

var choice_ids: Array[String] = []
var choice_rows: Array[PanelContainer] = []
var choice_markers: Array[Label] = []
var choice_labels: Array[Label] = []

var selected_choice_index: int = 0

var full_dialogue_text: String = ""
var visible_characters: int = 0
var is_typing: bool = false
var typing_timer: float = 0.0


func _ready() -> void:
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "CharacterVoicePlayer"
	_voice_player.bus = "Master"

	add_child(_voice_player)

	_voice_player.finished.connect(
		_on_voice_finished
	)

	_setup_layout()
	_setup_choice_ui()

	dialogue_panel.hide()

	DialogueManager.dialogue_started.connect(
		_on_dialogue_started
	)

	DialogueManager.dialogue_line_changed.connect(
		_on_dialogue_line_changed
	)

	DialogueManager.dialogue_finished.connect(
		_on_dialogue_finished
	)

	DialogueManager.choices_started.connect(
		_on_choices_started
	)


func _process(delta: float) -> void:
	if not is_typing:
		return

	typing_timer += delta

	var character_interval := 1.0 / CHARACTERS_PER_SECOND

	while typing_timer >= character_interval and is_typing:
		typing_timer -= character_interval
		visible_characters += 1
		dialogue_text.visible_characters = visible_characters

		if visible_characters >= dialogue_text.get_total_character_count():
			_finish_typing()


func _setup_layout() -> void:
	dialogue_panel.anchor_left = 0.0
	dialogue_panel.anchor_top = 1.0
	dialogue_panel.anchor_right = 1.0
	dialogue_panel.anchor_bottom = 1.0

	dialogue_panel.offset_left = 40.0
	dialogue_panel.offset_right = -40.0
	dialogue_panel.offset_top = PANEL_TOP
	dialogue_panel.offset_bottom = PANEL_BOTTOM


func _setup_choice_ui() -> void:
	content_container = VBoxContainer.new()
	content_container.name = "Content"
	content_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_container.add_theme_constant_override("separation", 2)

	dialogue_panel.remove_child(dialogue_text)
	dialogue_panel.add_child(content_container)
	content_container.add_child(dialogue_text)

	dialogue_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD

	choice_container = VBoxContainer.new()
	choice_container.name = "ChoiceContainer"
	choice_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice_container.add_theme_constant_override("separation", 2)
	content_container.add_child(choice_container)

	choice_container.hide()


func _unhandled_input(event: InputEvent) -> void:
	if not DialogueManager.is_dialogue_active:
		return

	if DialogueManager.is_choice_active:
		if event.is_action_pressed("move_up"):
			_move_selection(-1)
			get_viewport().set_input_as_handled()
			return

		if event.is_action_pressed("move_down"):
			_move_selection(1)
			get_viewport().set_input_as_handled()
			return

		if event.is_action_pressed("interact"):
			_confirm_selection()
			get_viewport().set_input_as_handled()
			return

	elif event.is_action_pressed("interact"):
		if is_typing:
			_finish_typing()
		else:
			DialogueManager.next_line()

		get_viewport().set_input_as_handled()


func _on_dialogue_started() -> void:
	_stop_typing()
	_clear_choice_rows()

	dialogue_text.show()
	choice_container.hide()
	dialogue_panel.show()


func _on_dialogue_line_changed(text: String) -> void:
	full_dialogue_text = text.trim_prefix("Eira: ")

	dialogue_text.text = full_dialogue_text
	dialogue_text.visible_characters = 0

	visible_characters = 0
	typing_timer = 0.0
	is_typing = true

	_start_voice(DialogueManager.current_audio_profile)

	if dialogue_text.get_total_character_count() == 0:
		_finish_typing()


func _start_voice(audio_profile: String) -> void:
	_stop_voice()

	var selected_stream: AudioStream = VOICE_STREAMS.get(
		audio_profile,
		VOICE_STREAMS["middle"]
	)

	_current_voice_stream = selected_stream
	_voice_player.stream = selected_stream
	_voice_player.volume_db = VOICE_VOLUMES.get(audio_profile, -6.0)
	_voice_player.play()


func _on_voice_finished() -> void:
	if not is_typing:
		return

	if _current_voice_stream == null:
		return

	if _voice_player.stream != _current_voice_stream:
		return

	_voice_player.play()


func _stop_voice() -> void:
	if _voice_player == null:
		return

	_voice_player.stop()
	_current_voice_stream = null


func _finish_typing() -> void:
	is_typing = false
	_stop_voice()

	visible_characters = dialogue_text.get_total_character_count()
	dialogue_text.visible_characters = -1


func _stop_typing() -> void:
	is_typing = false
	_stop_voice()

	typing_timer = 0.0
	visible_characters = 0


func _on_choices_started(
	_prompt: String,
	choices: Dictionary
) -> void:
	_stop_typing()
	_clear_choice_rows()

	selected_choice_index = 0
	dialogue_text.hide()

	var shuffled_ids: Array[String] = []

	for choice_id in choices:
		shuffled_ids.append(str(choice_id))

	shuffled_ids.shuffle()

	for choice_id in shuffled_ids:
		choice_ids.append(choice_id)
		_create_choice_row(str(choices[choice_id]))

	choice_container.show()
	_update_selection_visual()
	dialogue_panel.show()


func _create_choice_row(choice_text: String) -> void:
	var row := PanelContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size = Vector2(0, 26)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not OS.has_feature("mobile"):
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.gui_input.connect(_on_choice_row_input.bind(choice_rows.size()))

	var row_content := HBoxContainer.new()
	row_content.add_theme_constant_override("separation", 8)
	row_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(row_content)

	var marker := Label.new()
	marker.text = ""
	marker.custom_minimum_size = Vector2(20, 0)
	marker.add_theme_font_size_override("font_size", FONT_SIZE)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_content.add_child(marker)

	var label := Label.new()
	label.text = choice_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", NORMAL_TEXT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_content.add_child(label)

	choice_container.add_child(row)

	choice_rows.append(row)
	choice_markers.append(marker)
	choice_labels.append(label)


func _move_selection(direction: int) -> void:
	if choice_ids.is_empty():
		return

	selected_choice_index += direction

	if selected_choice_index < 0:
		selected_choice_index = choice_ids.size() - 1
	elif selected_choice_index >= choice_ids.size():
		selected_choice_index = 0

	_update_selection_visual()


func _update_selection_visual() -> void:
	for i in range(choice_rows.size()):
		var selected: bool = i == selected_choice_index

		var style := StyleBoxFlat.new()
		style.bg_color = Color.TRANSPARENT
		style.set_corner_radius_all(0)

		if selected:
			style.set_border_width_all(1)
			style.border_color = OUTLINE_COLOR

		style.content_margin_left = 4.0
		style.content_margin_right = 4.0
		style.content_margin_top = 0.0
		style.content_margin_bottom = 0.0

		choice_rows[i].add_theme_stylebox_override(
			"panel",
			style
		)

		choice_markers[i].text = "▶" if selected else ""

		choice_markers[i].add_theme_color_override(
			"font_color",
			SELECTED_TEXT
		)

		choice_labels[i].add_theme_color_override(
			"font_color",
			SELECTED_TEXT if selected else NORMAL_TEXT
		)


func _confirm_selection() -> void:
	if choice_ids.is_empty():
		return

	DialogueManager.select_choice(
		choice_ids[selected_choice_index]
	)


func _on_choice_row_input(event: InputEvent, index: int) -> void:
	if not (event is InputEventMouseButton):
		return

	var mouse_event: InputEventMouseButton = event

	if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
		selected_choice_index = index
		_update_selection_visual()
		_confirm_selection()
		accept_event()


func _clear_choice_rows() -> void:
	if choice_container == null:
		return

	for child in choice_container.get_children():
		choice_container.remove_child(child)
		child.queue_free()

	choice_rows.clear()
	choice_markers.clear()
	choice_labels.clear()
	choice_ids.clear()


func _on_dialogue_finished() -> void:
	if DialogueManager.is_dialogue_active:
		return

	_stop_typing()
	_clear_choice_rows()

	dialogue_text.show()
	choice_container.hide()
	dialogue_panel.hide()
