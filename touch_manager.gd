extends CanvasLayer
# Autoload "TouchManager": memasang kontrol sentuh di SEMUA scene gameplay
# (kamar, lorong, kuburan) dan membuat layar ending/kredit bisa dilewati
# dengan sentuhan. Di desktop tidak melakukan apa-apa.

const TOUCH_CONTROLS: GDScript = preload("res://scripts/ui/touch_controls.gd")

# Scene yang dilewati dengan tap di mana saja (tanpa karakter yang bisa jalan).
const TAP_SCENE_NAMES: Array[String] = [
	"hallpng.tscn",
	"goodendpng.tscn",
	"trueendpng.tscn",
	"credits.tscn",
]

const CHECK_INTERVAL: float = 0.3

var _controls: Control = null
var _timer: float = 0.0
var _tap_scene: bool = false


func _ready() -> void:
	# Uji coba di PC: jalankan dengan argumen "--touch"
	#   godot --path . -- --touch
	var desktop_test: bool = OS.is_debug_build() \
		and OS.get_cmdline_user_args().has("--touch")

	if not (OS.has_feature("mobile") or desktop_test):
		set_process(false)
		set_process_input(false)
		return

	if desktop_test:
		Input.emulate_touch_from_mouse = true
	else:
		# Di HP: pastikan sentuhan diterjemahkan jadi klik mouse (untuk menu/tombol UI)
		# dan mouse tidak diterjemahkan balik jadi sentuhan.
		Input.emulate_mouse_from_touch = true
		Input.emulate_touch_from_mouse = false

	layer = 1
	_controls = TOUCH_CONTROLS.new()
	add_child(_controls)
	_controls.set_enabled(false)


func _process(delta: float) -> void:
	_timer += delta

	if _timer < CHECK_INTERVAL:
		return

	_timer = 0.0

	var scene: Node = get_tree().current_scene

	if scene == null:
		_controls.set_enabled(false)
		_tap_scene = false
		return

	_tap_scene = TAP_SCENE_NAMES.has(scene.scene_file_path.get_file())
	_controls.set_enabled(scene.find_child("Eira", true, false) != null)


func _input(event: InputEvent) -> void:
	if not _tap_scene:
		return

	if not (event is InputEventScreenTouch):
		return

	var touch: InputEventScreenTouch = event

	if not touch.pressed:
		return

	# Satu tap -> semua input yang dipakai layar ending/kredit.
	_tap_action("interact")
	_tap_action("ui_accept")
	_tap_key(KEY_ENTER)


func _tap_action(action: String) -> void:
	for pressed in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		event.strength = 1.0 if pressed else 0.0
		Input.parse_input_event(event)


func _tap_key(keycode: Key) -> void:
	for pressed in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)
