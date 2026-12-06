extends Node2D
# Animasi pintu terbuka dramatis dengan 2 asset (Godot 4).
# Alur: pintu bergetar (tegang) -> creak -> jeda hening -> BAM! ganti ke pintu terbuka + flash cahaya + guncangan kamera
#
# Script ini otomatis:
#  - memotong area kosong/transparan di sekitar gambar,
#  - menyamakan tinggi kedua pintu (door_height),
#  - meratakan keduanya di garis bawah yang sama (lantai).
# Syarat: background gambar harus TRANSPARAN (PNG), bukan putih.

@export_group("Ukuran & Posisi")
@export var door_height: float = 500.0       # tinggi pintu di layar (piksel)
@export var floor_y: float = 250.0           # posisi lantai (garis bawah pintu)
@export var open_scale_adjust: float = 1.0   # kalau pintu terbuka terlalu besar/kecil, ubah ini (mis. 0.9 / 1.1)
@export var open_offset: Vector2 = Vector2.ZERO  # geser manual pintu terbuka kalau kurang pas (piksel)

@export_group("Animasi")
@export var rattle_count: int = 8
@export var rattle_strength: float = 5.0
@export var tension_pause: float = 0.6
@export var shake_strength: float = 22.0

@onready var closed_door: Sprite2D = $ClosedDoor
@onready var open_door: Sprite2D = $OpenDoor
@onready var camera: Camera2D = $Camera2D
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

# Potong area kosong, skala ke door_height, rata ke lantai (bawah tengah)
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
	if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed):
		open_door_dramatic()

func open_door_dramatic() -> void:
	if opened:
		return
	opened = true
	creak.play()

	var base_x := closed_base_pos.x

	var t := create_tween()
	for i in rattle_count:
		t.tween_property(closed_door, "position:x", base_x + randf_range(-rattle_strength, rattle_strength), 0.05)
	t.tween_property(closed_door, "position:x", base_x, 0.05)
	t.tween_property(camera, "zoom", Vector2(1.08, 1.08), tension_pause).set_trans(Tween.TRANS_SINE)
	t.tween_callback(_burst)

func _burst() -> void:
	bang.play()
	closed_door.visible = false
	open_door.visible = true

	open_door.scale = open_base_scale * 1.06
	var t := create_tween().set_parallel(true)
	t.tween_property(open_door, "scale", open_base_scale, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(camera, "zoom", Vector2.ONE, 0.6).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)

	flash.color.a = 0.95
	t.tween_property(flash, "color:a", 0.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_shake_camera()

func _shake_camera() -> void:
	var t := create_tween()
	var steps := 12
	for i in steps:
		var falloff := 1.0 - float(i) / steps
		var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_strength * falloff
		t.tween_property(camera, "offset", off, 0.04)
	t.tween_property(camera, "offset", Vector2.ZERO, 0.05)
