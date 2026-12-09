class_name CharacterSpriteFit
extends AnimatedSprite2D
## Menyamakan ukuran dan posisi kaki animasi idle baru dengan sprite lama.
##
## Aset idle baru (assets/characters/idle_frames) punya ukuran piksel berbeda
## dari sheet jalan lama, jadi tiap animasi idle butuh skala dan offset sendiri.
## Animasi lain (walk_*) memakai skala dan offset asli dari scene.
##
## idle_fit: { "idle_down": { "scale_mult": float, "offset": Vector2 }, ... }
## scale_mult dikali skala node; offset menggantikan offset node.
## Nilainya dihitung scripts/tools/build_idle_frames.py.

@export var idle_fit: Dictionary = {}

var _base_scale: Vector2
var _base_offset: Vector2


func _ready() -> void:
	_base_scale = scale
	_base_offset = offset
	animation_changed.connect(_apply_fit)
	_apply_fit()


func _apply_fit() -> void:
	var fit: Variant = idle_fit.get(String(animation))
	if fit == null:
		scale = _base_scale
		offset = _base_offset
		return

	scale = _base_scale * float(fit["scale_mult"])
	offset = fit["offset"]
