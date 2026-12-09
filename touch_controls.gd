extends Control
# Kontrol sentuh untuk Android: joystick melayang + tombol interaksi.
# Dibuat sepenuhnya lewat kode (tanpa texture) dan hanya dipasang di perangkat
# sentuh oleh main.gd. Semua input disuntikkan sebagai Input Action yang sama
# dengan keyboard (move_*, interact), jadi logika game tidak berubah.

const STICK_RADIUS: float = 90.0
const KNOB_RADIUS: float = 38.0
const BUTTON_RADIUS: float = 56.0
const DEADZONE: float = 0.2
const MARGIN: float = 40.0

const IDLE_ALPHA: float = 0.25
const ACTIVE_ALPHA: float = 0.6

# Zona awal sentuhan joystick: separuh kiri layar.
const STICK_ZONE_RATIO: float = 0.5
# Tombol dinaikkan supaya tidak menutupi kotak dialog di bawah layar.
const BUTTON_BOTTOM_OFFSET: float = 210.0

const COLOR_BASE: Color = Color(0.95, 0.96, 0.98)

var _stick_index: int = -1
var _stick_origin: Vector2 = Vector2.ZERO
var _stick_vec: Vector2 = Vector2.ZERO
var _stick_alpha: float = IDLE_ALPHA

var _button_index: int = -1
var _button_alpha: float = 0.0

var _choice_armed: bool = true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_origin = _default_origin()


func _exit_tree() -> void:
	_release_move()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reset_all()


# Dipanggil TouchManager: tampilkan hanya di scene yang ada Eira-nya.
func set_enabled(value: bool) -> void:
	if value == visible:
		return

	if not value:
		_reset_all()

	visible = value


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			_on_press(touch.index, touch.position)
		else:
			_on_release(touch.index)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == _stick_index:
			_update_stick(drag.position)


func _process(delta: float) -> void:
	if not visible:
		return

	var button_target: float = 1.0 if _button_wanted() else 0.0
	var stick_target: float = ACTIVE_ALPHA if _stick_index != -1 else IDLE_ALPHA

	var new_button_alpha: float = move_toward(_button_alpha, button_target, delta * 4.0)
	var new_stick_alpha: float = move_toward(_stick_alpha, stick_target, delta * 3.0)

	if not is_equal_approx(new_button_alpha, _button_alpha) \
	or not is_equal_approx(new_stick_alpha, _stick_alpha):
		_button_alpha = new_button_alpha
		_stick_alpha = new_stick_alpha
		queue_redraw()

	# Tombol hilang saat sedang ditekan -> lepaskan supaya tidak "nyangkut".
	if _button_index != -1 and button_target == 0.0 and _button_alpha < 0.3:
		_send_action("interact", false)
		_button_index = -1


func _on_press(index: int, pos: Vector2) -> void:
	if _button_index == -1 \
	and _button_alpha > 0.3 \
	and pos.distance_to(_button_center()) <= BUTTON_RADIUS * 1.4:
		_button_index = index
		_send_action("interact", true)
		queue_redraw()
		return

	if _stick_index == -1 and pos.x < _view_size().x * STICK_ZONE_RATIO:
		_stick_index = index
		_stick_origin = pos
		_stick_vec = Vector2.ZERO
		_choice_armed = true
		queue_redraw()


func _on_release(index: int) -> void:
	if index == _button_index:
		_button_index = -1
		_send_action("interact", false)
		queue_redraw()

	if index == _stick_index:
		_stick_index = -1
		_stick_vec = Vector2.ZERO
		_stick_origin = _default_origin()
		_release_move()
		queue_redraw()


func _update_stick(pos: Vector2) -> void:
	var offset: Vector2 = pos - _stick_origin

	if offset.length() > STICK_RADIUS:
		offset = offset.normalized() * STICK_RADIUS

	_stick_vec = offset / STICK_RADIUS

	if DialogueManager.is_choice_active:
		_handle_choice_flick()
	else:
		_apply_move()

	queue_redraw()


func _apply_move() -> void:
	var v: Vector2 = _stick_vec

	if v.length() < DEADZONE:
		v = Vector2.ZERO

	_set_axis("move_left", "move_right", v.x)
	_set_axis("move_up", "move_down", v.y)


func _set_axis(negative: StringName, positive: StringName, value: float) -> void:
	if value < 0.0:
		Input.action_press(negative, -value)
		Input.action_release(positive)
	elif value > 0.0:
		Input.action_press(positive, value)
		Input.action_release(negative)
	else:
		Input.action_release(negative)
		Input.action_release(positive)


func _release_move() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)


# Saat pilihan dialog tampil, geser joystick ke atas/bawah = pindah pilihan.
func _handle_choice_flick() -> void:
	_release_move()

	if absf(_stick_vec.y) < 0.3:
		_choice_armed = true
		return

	if _choice_armed and absf(_stick_vec.y) > 0.6:
		_choice_armed = false
		var action: String = "move_down" if _stick_vec.y > 0.0 else "move_up"
		_send_action(action, true)
		_send_action(action, false)


func _send_action(action: String, pressed: bool) -> void:
	# parse_input_event dikirim ke _unhandled_input; Input.action_press tidak.
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	event.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(event)


func _reset_all() -> void:
	if _button_index != -1:
		_send_action("interact", false)

	_button_index = -1
	_stick_index = -1
	_stick_vec = Vector2.ZERO
	_stick_origin = _default_origin()
	_release_move()
	queue_redraw()


func _button_wanted() -> bool:
	if DialogueManager.is_dialogue_active:
		return true

	if _narration_active():
		return true

	return (
		GameManager.player_controls_enabled
		and InteractionManager.nearby_object != null
	)


func _narration_active() -> bool:
	for node in get_tree().get_nodes_in_group("narration_ui"):
		if bool(node.get("is_active")):
			return true

	return false


func _view_size() -> Vector2:
	return get_viewport_rect().size


func _default_origin() -> Vector2:
	var view: Vector2 = _view_size()
	return Vector2(MARGIN + STICK_RADIUS + 20.0, view.y - MARGIN - STICK_RADIUS - 10.0)


func _button_center() -> Vector2:
	var view: Vector2 = _view_size()
	return Vector2(
		view.x - MARGIN - BUTTON_RADIUS - 24.0,
		view.y - BUTTON_BOTTOM_OFFSET
	)


func _draw() -> void:
	# Joystick: lingkaran dasar + knob yang bergeser mengikuti jari.
	var origin: Vector2 = _stick_origin if _stick_index != -1 else _default_origin()
	draw_circle(origin, STICK_RADIUS, Color(COLOR_BASE, _stick_alpha * 0.25))
	draw_arc(origin, STICK_RADIUS, 0.0, TAU, 48, Color(COLOR_BASE, _stick_alpha), 3.0, true)
	draw_circle(
		origin + _stick_vec * STICK_RADIUS,
		KNOB_RADIUS,
		Color(COLOR_BASE, minf(_stick_alpha + 0.2, 1.0))
	)

	# Tombol interaksi: memudar saat tidak ada objek di dekat Eira.
	if _button_alpha > 0.01:
		var pressed: bool = _button_index != -1
		var center: Vector2 = _button_center()
		var radius: float = BUTTON_RADIUS * (0.92 if pressed else 1.0)
		var fill: float = 0.45 if pressed else 0.25

		draw_circle(center, radius, Color(COLOR_BASE, _button_alpha * fill))
		draw_arc(center, radius, 0.0, TAU, 48, Color(COLOR_BASE, _button_alpha * 0.9), 4.0, true)
		draw_circle(center, 10.0, Color(COLOR_BASE, _button_alpha * 0.9))
