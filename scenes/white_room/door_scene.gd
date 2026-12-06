extends Node2D
# Pintu terbuka dramatis dengan 2 asset (Godot 4).
#
# CARA PAKAI DI GAME:
#  1. Instance door_scene.tscn di level Anda (drag ke scene level).
#  2. Taruh node DoorScene tepat di TENGAH-BAWAH pintu aslinya (titik pijak pintu di lantai).
#  3. Atur door_height = tinggi pintu di layar (samakan dengan pintu Anda), lalu hapus pintu lama.
#  4. Panggil open_door_dramatic() dari script Anda, mis. saat pemain menekan tombol interaksi.
#     Contoh:  $DoorScene.open_door_dramatic()
#  5. Matikan "open_on_click" kalau sudah tidak mau tes dengan klik.
#
# Efek kamera memakai Camera2D yang sedang aktif di game (scene ini tidak punya kamera sendiri).
# Syarat gambar: background TRANSPARAN (PNG).

signal door_opened   # terkirim tepat saat pintu terbuka (bisa dipakai untuk membuka akses ke ruangan, dsb.)

@export_group("Ukuran & Posisi")
@export var door_height: float = 200.0       # tinggi pintu di layar (piksel), samakan dengan pintu di game
@export var floor_y: float = 0.0             # 0 = titik node berada di lantai (tengah-bawah pintu)
@export var open_scale_adjust: float = 1.0   # ubah kalau pintu terbuka terlalu besar/kecil (mis. 0.9 / 1.1)
@export var open_offset: Vector2 = Vector2.ZERO  # geser manual pintu terbuka bila kurang pas

@export_group("Animasi")
@export var open_on_click: bool = true       # untuk tes saja; matikan di game
@export var rattle_count: int = 8
@export var rattle_strength: float = 3.0
@export var tension_pause: float = 0.6
@export var camera_zoom: bool = true
@export var camera_zoom_amount: float = 1.08
@export var camera_shake: bool = true
@export var shake_strength: float = 12.0
@export var screen_flash: bool = true

@onready var closed_door: Sprite2D = $ClosedDoor
@onready var open_door: Sprite2D = $OpenDoor
@onready var creak: AudioStreamPlayer = $Creak
@onready var bang: AudioStreamPlayer = $Bang
@onready var flash: ColorRect = $FlashLayer/Flash

var opened := false
var closed_base_pos := Vector2.ZERO
var open_base_scale := Vector2.ONE

func _ready() -> void:
	_fit_sprite(closed_door, 1.0, Vector2.ZERO)
	_fit_sprite(open_door, open_scale_adjust, open_offset)
	closed_base_pos = closed_door.position
	open_base_scale = open_door.scale

# Potong area kosong, skala ke door_height, rata ke lantai (tengah-bawah)
func _fit_sprite(s: Sprite2D, scale_adjust: float, extra_offset: Vector2) -> void:
	if s.texture == null:
		return
	var img := s.texture.get_image()
	var used := Rect2(img.get_used_rect())
	if used.size.y <= 0.0:
		used = Rect2(Vector2.ZERO, s.texture.get_size())
	s.centered = true
	s.region_enabled = true
	s.region_rect = used
	var k := (door_height / used.size.y) * scale_adjust
	s.scale = Vector2(k, k)
	s.position = Vector2(0.0, floor_y - (used.size.y * k) / 2.0) + extra_offset

func _unhandled_input(event: InputEvent) -> void:
	if not open_on_click:
		return
	if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed):
		open_door_dramatic()

func open_door_dramatic() -> void:
	if opened:
		return
	opened = true
	creak.play()

	var cam := get_viewport().get_camera_2d()
	var base_x := closed_base_pos.x

	var t := create_tween()
	for i in rattle_count:
		t.tween_property(closed_door, "position:x", base_x + randf_range(-rattle_strength, rattle_strength), 0.05)
	t.tween_property(closed_door, "position:x", base_x, 0.05)
	if cam and camera_zoom:
		var z0 := cam.zoom
		t.tween_property(cam, "zoom", z0 * camera_zoom_amount, tension_pause).set_trans(Tween.TRANS_SINE)
		t.tween_callback(_burst.bind(cam, z0))
	else:
		t.tween_interval(tension_pause)
		t.tween_callback(_burst.bind(cam, Vector2.ONE))

func _burst(cam: Camera2D, z0: Vector2) -> void:
	bang.play()
	closed_door.visible = false
	open_door.visible = true
	door_opened.emit()

	open_door.scale = open_base_scale * 1.06
	var t := create_tween().set_parallel(true)
	t.tween_property(open_door, "scale", open_base_scale, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if cam and camera_zoom:
		t.tween_property(cam, "zoom", z0, 0.6).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)

	if screen_flash:
		flash.color.a = 0.95
		t.tween_property(flash, "color:a", 0.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if cam and camera_shake:
		_shake_camera(cam)

func _shake_camera(cam: Camera2D) -> void:
	var original := cam.offset
	var t := create_tween()
	var steps := 12
	for i in steps:
		var falloff := 1.0 - float(i) / steps
		var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_strength * falloff
		t.tween_property(cam, "offset", original + off, 0.04)
	t.tween_property(cam, "offset", original, 0.05)
