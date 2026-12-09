extends CharacterBody2D

@export var move_speed: float = 100.0
@export var sprite_scale: float = 0.15
# Sprite diagonal digambar ±20% lebih besar dari sprite 4 arah.
@export var diagonal_scale_factor: float = 0.835

const DIAGONAL_FRAMES: SpriteFrames = preload("res://scenes/eira/eira_diagonal_frames.tres")

# Ambang sumbu supaya input analog yang sedikit miring tidak jadi diagonal.
const DIAGONAL_THRESHOLD: float = 0.35

const FEET_OFFSETS: Dictionary = {
	"down": Vector2(0, -546),
	"up": Vector2(0, -502),
	"left": Vector2(0, -509),
	"right": Vector2(0, -437),
}

# Kalibrasi animasi idle baru (assets/characters/idle_frames) supaya ukuran dan
# posisi kakinya sama dengan sprite lama. Dihitung scripts/tools/build_idle_frames.py
# (hasil mentah: scripts/tools/idle_fit.json). scale_mult dikali sprite_scale.
const IDLE_FIT: Dictionary = {
	"down": {"scale_mult": 9.598, "offset": Vector2(0.74, -58.29)},
	"up": {"scale_mult": 9.0531, "offset": Vector2(-3.38, -55.56)},
	"left": {"scale_mult": 8.7841, "offset": Vector2(2.74, -59.91)},
	"right": {"scale_mult": 8.7841, "offset": Vector2(-0.01, -58.66)},
}

# down, up, left, right, atau down_right, down_left, up_right, up_left.
var facing: String = "down"

# Suara langkah: diputar berulang selama Eira berjalan
const WALK_SFX: AudioStream = preload("res://assets/audio/sfx/walk_new.wav")
const WALK_SFX_VOLUME_DB: float = -8.0

var _walk_player: AudioStreamPlayer

var _cardinal_frames: SpriteFrames
var _diagonal_feet_offset: Vector2 = Vector2.ZERO

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var interaction_area: Area2D = $InteractionArea


func _ready() -> void:
	_walk_player = AudioStreamPlayer.new()
	_walk_player.stream = WALK_SFX
	_walk_player.volume_db = WALK_SFX_VOLUME_DB
	add_child(_walk_player)

	interaction_area.area_entered.connect(_on_area_entered)
	interaction_area.area_exited.connect(_on_area_exited)

	_cardinal_frames = sprite.sprite_frames

	# Frame diagonal bertepi bawah = kaki, jadi geser setengah tingginya.
	var diagonal_texture: Texture2D = DIAGONAL_FRAMES.get_frame_texture("idle_down_right", 0)
	_diagonal_feet_offset = Vector2(0.0, -diagonal_texture.get_height() * 0.5)

	_update_animation(false)


func _physics_process(_delta: float) -> void:
	if not GameManager.player_controls_enabled:
		velocity = Vector2.ZERO
		move_and_slide()
		_update_animation(false)
		return

	if DialogueManager.is_dialogue_active:
		velocity = Vector2.ZERO
		move_and_slide()
		_update_animation(false)
		return

	var movement_direction: Vector2 = Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)

	velocity = movement_direction * move_speed
	move_and_slide()

	var is_moving: bool = movement_direction != Vector2.ZERO

	if is_moving:
		_update_facing(movement_direction)

	_update_animation(is_moving)



func _unhandled_input(event: InputEvent) -> void:
	if not GameManager.player_controls_enabled:
		return

	if not event.is_action_pressed("interact"):
		return

	if DialogueManager.is_dialogue_active:
		return

	var viewport := get_viewport()
	if viewport == null:
		return

	viewport.set_input_as_handled()
	InteractionManager.interact()


func _update_facing(direction: Vector2) -> void:
	var horizontal: String = "right" if direction.x > 0.0 else "left"
	var vertical: String = "down" if direction.y > 0.0 else "up"

	var strong_x: bool = absf(direction.x) > DIAGONAL_THRESHOLD
	var strong_y: bool = absf(direction.y) > DIAGONAL_THRESHOLD

	if strong_x and strong_y:
		facing = vertical + "_" + horizontal
	elif absf(direction.x) > absf(direction.y):
		facing = horizontal
	else:
		facing = vertical


func _update_walk_sound(is_moving: bool) -> void:
	if is_moving:
		# Dipanggil tiap frame, jadi otomatis diulang begitu klip selesai
		if not _walk_player.playing:
			_walk_player.play()
	elif _walk_player.playing:
		_walk_player.stop()


func _update_animation(is_moving: bool) -> void:
	_update_walk_sound(is_moving)

	var prefix: String = "walk_" if is_moving else "idle_"
	var animation_name: String = prefix + facing
	var is_diagonal: bool = facing.contains("_")

	var wanted_frames: SpriteFrames = DIAGONAL_FRAMES if is_diagonal else _cardinal_frames
	if sprite.sprite_frames != wanted_frames:
		sprite.sprite_frames = wanted_frames

	if is_diagonal:
		sprite.offset = _diagonal_feet_offset
		sprite.scale = Vector2.ONE * sprite_scale * diagonal_scale_factor
	elif not is_moving:
		# Idle 4 arah memakai aset baru: ukurannya beda dengan sheet jalan.
		var idle_fit: Dictionary = IDLE_FIT[facing]
		sprite.offset = idle_fit["offset"]
		sprite.scale = Vector2.ONE * sprite_scale * float(idle_fit["scale_mult"])
	else:
		sprite.offset = FEET_OFFSETS[facing]
		sprite.scale = Vector2.ONE * sprite_scale

	if sprite.animation != animation_name or not sprite.is_playing():
		sprite.play(animation_name)


func _on_area_entered(area: Area2D) -> void:
	if area.has_method("interact"):
		InteractionManager.set_nearby_object(area)


func _on_area_exited(area: Area2D) -> void:
	InteractionManager.clear_nearby_object(area)
