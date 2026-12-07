extends CanvasModulate

# Warna ambient tiap hari: indeks 0 = Day 1 ... indeks 6 = Day 7.
# Bisa diubah di Inspector node AmbientDark (properti Day Colors).
@export var day_colors: Array[Color] = [
	Color("#7a8299"),
	Color("#6a7288"),
	Color("#5a6277"),
	Color("#4a5266"),
	Color("#3b4357"),
	Color("#2d3446"),
	Color("#1f2535"),
]


func _ready() -> void:
	GameManager.day_started.connect(_on_day_started)
	_apply_day(GameManager.current_day)


func _on_day_started(day: int) -> void:
	_apply_day(day)


func _apply_day(day: int) -> void:
	if day_colors.is_empty():
		return

	var index: int = clampi(day - 1, 0, day_colors.size() - 1)
	color = day_colors[index]
