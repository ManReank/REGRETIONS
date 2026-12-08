
extends Node2D

signal door_opened

@export_group("Ukuran & Posisi")
@export var door_height: float = 127.0
@export var floor_y: float = 0.0
@export var open_scale_adjust: float = 1.13
@export var open_offset: Vector2 = Vector2.ZERO

@export_group("Animasi Day 7")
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

var opened: bool = false

var closed_base_pos: Vector2 = Vector2.ZERO
var closed_base_scale: Vector2 = Vector2.ONE
var open_base_scale: Vector2 = Vector2.ONE


func _ready() -> void:
	_fit_sprite(closed_door, 1.0, Vector2.ZERO)
	_fit_sprite(open_door, open_scale_adjust, open_offset)

	closed_base_pos = closed_door.position
	closed_base_scale = closed_door.scale
	open_base_scale = open_door.scale

	reset_door()


func _fit_sprite(
	sprite: Sprite2D,
	scale_adjust: float,
	extra_offset: Vector2
) -> void:
	if sprite.texture == null:
		return

	var image := sprite.texture.get_image()
	var used_rect := Rect2(image.get_used_rect())

	if used_rect.size.y <= 0.0:
		used_rect = Rect2(Vector2.ZERO, sprite.texture.get_size())

	sprite.centered = true
	sprite.region_enabled = true
	sprite.region_rect = used_rect

	var sprite_scale := (
		door_height / used_rect.size.y
	) * scale_adjust

	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.position = Vector2(
		0.0,
		floor_y - (used_rect.size.y * sprite_scale) / 2.0
	) + extra_offset


# Khusus Day 5: animasi tanpa backsound dan efek kamera.
func open_door_for_day5() -> void:
	if opened:
		return

	opened = true

	closed_door.visible = true
	open_door.visible = true

	closed_door.modulate.a = 1.0
	open_door.modulate.a = 0.0
	open_door.scale = open_base_scale * 0.92

	var tween := create_tween()
	tween.set_parallel(true)

	tween.tween_property(
		closed_door,
		"modulate:a",
		0.0,
		0.55
	).set_trans(Tween.TRANS_SINE)

	tween.tween_property(
		open_door,
		"modulate:a",
		1.0,
		0.55
	).set_trans(Tween.TRANS_SINE)

	tween.tween_property(
		open_door,
		"scale",
		open_base_scale,
		0.65
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await tween.finished

	closed_door.visible = false
	door_opened.emit()


# Khusus Day 7: animasi ending lama tetap dipertahankan.
func open_door_dramatic() -> void:
	if opened:
		return

	opened = true
	creak.play()

	var camera := get_viewport().get_camera_2d()
	var original_zoom := Vector2.ONE

	if camera != null:
		original_zoom = camera.zoom

	var tween := create_tween()

	for i in range(rattle_count):
		var offset := randf_range(
			-rattle_strength,
			rattle_strength
		)

		tween.tween_property(
			closed_door,
			"position:x",
			closed_base_pos.x + offset,
			0.05
		)

	tween.tween_property(
		closed_door,
		"position:x",
		closed_base_pos.x,
		0.05
	)

	if camera != null and camera_zoom:
		tween.tween_property(
			camera,
			"zoom",
			original_zoom * camera_zoom_amount,
			tension_pause
		).set_trans(Tween.TRANS_SINE)
	else:
		tween.tween_interval(tension_pause)

	tween.tween_callback(
		_begin_open_effects.bind(camera, original_zoom)
	)


func _begin_open_effects(
	camera: Camera2D,
	original_zoom: Vector2
) -> void:
	bang.play()

	closed_door.visible = false
	open_door.visible = true
	open_door.scale = open_base_scale * 1.06

	var tween := create_tween()
	tween.set_parallel(true)

	tween.tween_property(
		open_door,
		"scale",
		open_base_scale,
		0.5
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if camera != null and camera_zoom:
		tween.tween_property(
			camera,
			"zoom",
			original_zoom,
			0.6
		).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)

	if screen_flash:
		flash.color.a = 0.95

		tween.tween_property(
			flash,
			"color:a",
			0.0,
			0.9
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if camera != null and camera_shake:
		var original_offset := camera.offset
		tween.chain()

		var steps := 12

		for i in range(steps):
			var falloff := 1.0 - float(i) / float(steps)

			var offset := Vector2(
				randf_range(-1.0, 1.0),
				randf_range(-1.0, 1.0)
			) * shake_strength * falloff

			tween.tween_property(
				camera,
				"offset",
				original_offset + offset,
				0.04
			)

		tween.tween_property(
			camera,
			"offset",
			original_offset,
			0.05
		)

	await tween.finished

	door_opened.emit()


# Mengembalikan semua state visual dan animasi ke kondisi tertutup.
func reset_door() -> void:
	opened = false

	closed_door.visible = true
	open_door.visible = false

	closed_door.position = closed_base_pos
	closed_door.scale = closed_base_scale
	open_door.scale = open_base_scale

	closed_door.modulate = Color.WHITE
	open_door.modulate = Color.WHITE

	flash.color.a = 0.0
