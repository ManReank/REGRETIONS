extends Node2D
# Urutan gambar pintu terbuka terhadap Eira.
# Eira ada di node "Characters" (z_index 1), pintu di "WorldObjects" -> secara
# default Eira selalu digambar DI ATAS pintu. Pintu hanya boleh menutupi Eira
# kalau Eira benar-benar berada di BELAKANG garis dasar daun pintu.

const Z_IN_FRONT_OF_DOOR: int = 1   # sama dengan Characters; Eira menang karena urutan tree
const Z_BEHIND_DOOR: int = 2        # pintu digambar di atas Eira
const SIDE_MARGIN: float = 12.0     # toleransi kiri/kanan dari lebar pintu

@onready var _base_shape: CollisionPolygon2D = $CollisionPolygon2D

var _eira: Node2D = null


func _ready() -> void:
	z_index = Z_IN_FRONT_OF_DOOR
	_eira = get_tree().current_scene.find_child("Eira", true, false) as Node2D


func _process(_delta: float) -> void:
	if _eira == null or _base_shape.polygon.size() < 2:
		return

	# Dua titik pertama polygon = garis dasar daun pintu (sisi depan).
	var a: Vector2 = _base_shape.to_global(_base_shape.polygon[0])
	var b: Vector2 = _base_shape.to_global(_base_shape.polygon[1])

	if a.x > b.x:
		var tmp: Vector2 = a
		a = b
		b = tmp

	var eira_pos: Vector2 = _eira.global_position
	var within_width: bool = (
		eira_pos.x >= a.x - SIDE_MARGIN and eira_pos.x <= b.x + SIDE_MARGIN
	)

	var t: float = clampf((eira_pos.x - a.x) / maxf(b.x - a.x, 1.0), 0.0, 1.0)
	var base_y: float = lerpf(a.y, b.y, t)

	var is_behind: bool = within_width and eira_pos.y < base_y
	z_index = Z_BEHIND_DOOR if is_behind else Z_IN_FRONT_OF_DOOR
