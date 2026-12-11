
extends Control

const GAME_SCENE_PATH: String = "res://scenes/main/main.tscn"
const CREDITS_SCENE_PATH: String = "res://scenes/credits/credits.tscn"

const NARRATION_UI_SCENE: PackedScene = preload(
	"res://scenes/ui/narration_ui.tscn"
)

const FADE_DURATION: float = 0.35

const TYPE_SFX_PATH: String = "res://assets/audio/sfx/type.mp3"
const TYPE_SFX_VOLUME_DB: float = -8.0

const WARNING_TEXT: String = "REGRETIONS tidak menyediakan fitur Continue. \n\nSetiap permainan dimulai dari awal.\n\nUntuk pengalaman bermain yang lebih immersif disarankan menggunakan headset."

const PROLOGUE_LINES: Array[String] = [
	"Setiap ingatan menyimpan sesuatu yang ingin dilupakan.",
	"Namun, masa lalu tidak pernah benar-benar pergi. Ia hanya menunggu untuk ditemukan kembali."
]

const COLOR_NORMAL: Color = Color(0.95, 0.96, 0.98, 1.0)
const COLOR_HOVER: Color = Color(1.08, 1.04, 1.04, 1.0)
const COLOR_PRESSED: Color = Color(0.84, 0.78, 0.8, 1.0)

@onready var title_logo: TextureRect = $MenuMargin/MenuContent/TitleLogo
@onready var play_button: TextureButton = $MenuMargin/MenuContent/ButtonsBox/PlayButton
@onready var credit_button: TextureButton = $MenuMargin/MenuContent/ButtonsBox/CreditButton
@onready var exit_button: TextureButton = $MenuMargin/MenuContent/ButtonsBox/ExitButton

@onready var warning_overlay: Control = $WarningOverlay
@onready var warning_start_button: TextureButton = $WarningOverlay/Center/WarningPanel/ContentMargin/WarningVBox/Buttons/StartButton
@onready var warning_back_button: TextureButton = $WarningOverlay/Center/WarningPanel/ContentMargin/WarningVBox/Buttons/BackButton

@onready var fade_overlay: ColorRect = $FadeOverlay

var _is_transitioning: bool = false
var _fade_tween: Tween = null

var narration_ui: Control
var warning_buttons: HBoxContainer
var _type_player: AudioStreamPlayer


func _ready() -> void:
	MenuAudio.play_menu_music()

	warning_overlay.hide()
	warning_overlay.mouse_filter = Control.MOUSE_FILTER_STOP

	fade_overlay.color = Color(0.0, 0.0, 0.0, 1.0)

	_setup_warning_screen()
	_setup_type_sfx()

	play_button.pressed.connect(_on_play_pressed)
	credit_button.pressed.connect(_on_credit_pressed)
	exit_button.pressed.connect(_on_exit_pressed)

	warning_start_button.pressed.connect(_on_warning_start_pressed)

	for button in [
		play_button,
		credit_button,
		exit_button,
		warning_start_button
	]:
		_setup_button_feedback(button)

	if OS.has_feature("web"):
		exit_button.hide()

	play_button.grab_focus()
	_play_intro()


func _setup_warning_screen() -> void:
	$WarningOverlay/Center.hide()

	warning_back_button.hide()
	warning_back_button.disabled = true

	narration_ui = NARRATION_UI_SCENE.instantiate()
	warning_overlay.add_child(narration_ui)
	narration_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	narration_ui.narration_displayed.connect(
		_on_warning_narration_finished
	)

	warning_buttons = HBoxContainer.new()
	warning_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	warning_buttons.add_theme_constant_override("separation", 32)

	warning_overlay.add_child(warning_buttons)
	warning_buttons.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	warning_buttons.position = Vector2(-236, -110)
	warning_buttons.size = Vector2(472, 62)

	var old_buttons: Control = $WarningOverlay/Center/WarningPanel/ContentMargin/WarningVBox/Buttons
	old_buttons.remove_child(warning_start_button)
	warning_buttons.add_child(warning_start_button)

	warning_buttons.hide()


func _setup_type_sfx() -> void:
	if not ResourceLoader.exists(TYPE_SFX_PATH):
		push_warning("Type SFX tidak ditemukan: %s" % TYPE_SFX_PATH)
		return

	_type_player = AudioStreamPlayer.new()
	_type_player.name = "TypeSfx"
	_type_player.stream = load(TYPE_SFX_PATH)
	_type_player.volume_db = TYPE_SFX_VOLUME_DB
	add_child(_type_player)


func _process(_delta: float) -> void:
	if _type_player == null or narration_ui == null:
		return

	var typing: bool = (
		warning_overlay.visible
		and bool(narration_ui.get("is_active"))
		and bool(narration_ui.get("is_typing"))
	)

	if typing and not _type_player.playing:
		_type_player.play()
	elif not typing and _type_player.playing:
		_type_player.stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if warning_overlay.visible:
			return
		elif not _is_transitioning:
			_on_exit_pressed()


func _unhandled_input(event: InputEvent) -> void:
	if warning_overlay.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()


func _play_intro() -> void:
	_fade_tween = create_tween()
	_fade_tween.tween_property(
		fade_overlay,
		"color:a",
		0.0,
		FADE_DURATION
	)

	title_logo.modulate.a = 0.0

	var title_tween: Tween = create_tween()
	title_tween.tween_property(
		title_logo,
		"modulate:a",
		1.0,
		0.6
	)


func _setup_button_feedback(button: TextureButton) -> void:
	button.modulate = COLOR_NORMAL
	button.resized.connect(_update_button_pivot.bind(button))
	call_deferred("_update_button_pivot", button)

	button.mouse_entered.connect(
		_animate_button.bind(button, COLOR_HOVER, Vector2(1.04, 1.04))
	)
	button.mouse_exited.connect(_reset_button_visual.bind(button))
	button.focus_entered.connect(
		_animate_button.bind(button, COLOR_HOVER, Vector2(1.04, 1.04))
	)
	button.focus_exited.connect(_reset_button_visual.bind(button))
	button.button_down.connect(
		_animate_button.bind(button, COLOR_PRESSED, Vector2(0.97, 0.97))
	)
	button.button_up.connect(_on_button_released.bind(button))
	button.pressed.connect(MenuAudio.play_click)


func _update_button_pivot(button: TextureButton) -> void:
	button.pivot_offset = button.size * 0.5


func _reset_button_visual(button: TextureButton) -> void:
	if button.has_focus():
		_animate_button(button, COLOR_HOVER, Vector2(1.04, 1.04))
	else:
		_animate_button(button, COLOR_NORMAL, Vector2.ONE)


func _on_button_released(button: TextureButton) -> void:
	if button.is_hovered() or button.has_focus():
		_animate_button(button, COLOR_HOVER, Vector2(1.04, 1.04))
	else:
		_animate_button(button, COLOR_NORMAL, Vector2.ONE)


func _animate_button(
	button: TextureButton,
	target_color: Color,
	target_scale: Vector2
) -> void:
	if button.has_meta("_hover_tween"):
		var existing_tween: Tween = button.get_meta("_hover_tween") as Tween

		if existing_tween != null and existing_tween.is_valid():
			existing_tween.kill()

	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(button, "modulate", target_color, 0.12)
	tween.tween_property(button, "scale", target_scale, 0.12)

	button.set_meta("_hover_tween", tween)


func _set_menu_buttons_disabled(disabled: bool) -> void:
	play_button.disabled = disabled
	credit_button.disabled = disabled
	exit_button.disabled = disabled


func _on_play_pressed() -> void:
	if _is_transitioning or warning_overlay.visible:
		return

	_set_menu_buttons_disabled(true)

	warning_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	warning_overlay.show()
	warning_buttons.hide()

	play_button.release_focus()

	narration_ui.play_once(WARNING_TEXT)


func _on_warning_narration_finished() -> void:
	warning_buttons.show()
	warning_start_button.grab_focus()

	if _is_touch_device():
		var start_label: Label = warning_start_button.get_node_or_null("Label")
		if start_label != null:
			start_label.text = "KETUK UNTUK MULAI"


func _is_touch_device() -> bool:
	return OS.has_feature("mobile") or (
		OS.is_debug_build() and OS.get_cmdline_user_args().has("--touch")
	)


func _input(event: InputEvent) -> void:
	if not _is_touch_device():
		return

	if not (warning_overlay.visible and warning_buttons.visible):
		return

	if event is InputEventScreenTouch and event.pressed:
		get_viewport().set_input_as_handled()
		_on_warning_start_pressed()


func _on_warning_start_pressed() -> void:
	if _is_transitioning:
		return

	_is_transitioning = true
	MenuAudio.stop_menu_music()

	_set_menu_buttons_disabled(true)
	warning_start_button.disabled = true
	warning_buttons.hide()

	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()

	# Fade ke hitam sebelum prolog.
	_fade_tween = create_tween()
	_fade_tween.tween_property(
		fade_overlay,
		"color:a",
		1.0,
		FADE_DURATION
	)

	await _fade_tween.finished

	# Tampilkan prolog di layar hitam.
	narration_ui.play(PROLOGUE_LINES)

	# Fade masuk agar teks terlihat.
	_fade_tween = create_tween()
	_fade_tween.tween_property(
		fade_overlay,
		"color:a",
		0.0,
		FADE_DURATION
	)

	# Tunggu seluruh narasi selesai dibaca pemain.
	await narration_ui.narration_finished
	await _fade_tween.finished

	# Kembali ke layar hitam sebelum memuat gameplay.
	_fade_tween = create_tween()
	_fade_tween.tween_property(
		fade_overlay,
		"color:a",
		1.0,
		FADE_DURATION
	)

	await _fade_tween.finished

	var error: Error = await _load_game_scene()

	if error != OK:
		push_error(
			"Gagal memuat scene gameplay: %s (error %d)"
			% [GAME_SCENE_PATH, error]
		)

		_is_transitioning = false
		MenuAudio.play_menu_music()
		_set_menu_buttons_disabled(false)
		warning_start_button.disabled = false
		warning_buttons.show()
		fade_overlay.color.a = 0.0


func _load_game_scene() -> Error:
	var err: Error = ResourceLoader.load_threaded_request(GAME_SCENE_PATH)

	if err != OK:
		return err

	var status: ResourceLoader.ThreadLoadStatus

	while true:
		status = ResourceLoader.load_threaded_get_status(GAME_SCENE_PATH)

		if status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			break

		await get_tree().process_frame

	if status != ResourceLoader.THREAD_LOAD_LOADED:
		return ERR_CANT_OPEN

	var packed: PackedScene = ResourceLoader.load_threaded_get(GAME_SCENE_PATH) as PackedScene

	if packed == null:
		return ERR_CANT_OPEN

	return get_tree().change_scene_to_packed(packed)


func _on_credit_pressed() -> void:
	if _is_transitioning or warning_overlay.visible:
		return

	_is_transitioning = true
	_set_menu_buttons_disabled(true)

	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()

	_fade_tween = create_tween()
	_fade_tween.tween_property(
		fade_overlay,
		"color:a",
		1.0,
		FADE_DURATION
	)

	await _fade_tween.finished

	var error: Error = get_tree().change_scene_to_file(CREDITS_SCENE_PATH)

	if error != OK:
		push_error(
			"Gagal memuat scene Credits: %s (error %d)"
			% [CREDITS_SCENE_PATH, error]
		)

		_is_transitioning = false
		_set_menu_buttons_disabled(false)
		fade_overlay.color.a = 0.0


func _on_exit_pressed() -> void:
	if _is_transitioning or warning_overlay.visible:
		return

	get_tree().quit()
