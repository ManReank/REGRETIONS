extends Sprite2D
# Menjaga gambar ending tetap di TENGAH layar dan utuh di semua rasio layar.
#
# Kenapa perlu: project memakai stretch aspect "expand". Di HP yang lebih lebar dari
# 16:9, area layar melebar ke kanan, sedangkan Sprite2D diam di koordinat tetap
# (mis. 641,361) -> gambar menempel ke kiri dan sisi kanan kosong.
# Skrip ini memusatkan gambar dan mengecilkan/membesarkannya agar pas (tanpa terpotong).


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	if texture == null:
		return

	var view: Rect2 = get_viewport_rect()
	var tex_size: Vector2 = texture.get_size()

	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return

	var factor: float = minf(view.size.x / tex_size.x, view.size.y / tex_size.y)

	scale = Vector2(factor, factor)

	# Sprite2D berada di bawah Node2D/Control tanpa transform, jadi pakai posisi global.
	global_position = view.position + view.size * 0.5
