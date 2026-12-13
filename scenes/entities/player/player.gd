extends CharacterBody2D

const SPEED: float = 72.0  # px/sec
const TARGET_SPRITE_HEIGHT: float = 62.0
const FALLBACK_WALK_ANIMS: Array[StringName] = [
	&"walk_down", &"walk_left", &"walk_right", &"walk_up",
]

@onready var _bounds: Rect2 = Rect2(50, 50, 3100, 2300)
@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D

var move_target: Vector2 = Vector2.ZERO
var has_target: bool = false


func _ready() -> void:
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _sprite.sprite_frames == null:
		return
	_configure_sprite_scale()
	if _sprite.sprite_frames.has_animation(&"walk_down"):
		_sprite.animation = &"walk_down"
		_sprite.frame = 0
	_sprite.stop()


func set_move_target(target: Vector2) -> void:
	move_target = Vector2(
		clampf(target.x, _bounds.position.x, _bounds.end.x),
		clampf(target.y, _bounds.position.y, _bounds.end.y))
	has_target = true


func clear_move_target() -> void:
	has_target = false


func _configure_sprite_scale() -> void:
	var frames: SpriteFrames = _sprite.sprite_frames
	if not frames.has_animation(&"walk_down"):
		return
	if frames.get_frame_count(&"walk_down") <= 0:
		return
	var texture: Texture2D = frames.get_frame_texture(&"walk_down", 0)
	if texture == null:
		return
	var sprite_scale: float = TARGET_SPRITE_HEIGHT / float(texture.get_height())
	_sprite.scale = Vector2.ONE * sprite_scale
	_sprite.offset = Vector2(0.0, -texture.get_height() * sprite_scale)


func _physics_process(_delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var move_dir := input_dir

	if input_dir.length_squared() > 0.01:
		has_target = false

	if has_target:
		var to_target := move_target - global_position
		if to_target.length() <= 6.0:
			has_target = false
			velocity = Vector2.ZERO
		else:
			move_dir = to_target.normalized()
			velocity = move_dir * SPEED * SpeedController.game_speed
	else:
		# SpeedController.game_speed = 0 → input diam (0x speed)
		velocity = input_dir * SPEED * SpeedController.game_speed

	move_and_slide()

	# Clamp posisi ke dalam bounds (aman dari drift)
	position.x = clampf(position.x, _bounds.position.x, _bounds.position.x + _bounds.size.x)
	position.y = clampf(position.y, _bounds.position.y, _bounds.position.y + _bounds.size.y)

	_update_sprite(move_dir)


func _update_sprite(input_dir: Vector2) -> void:
	if _sprite.sprite_frames == null:
		return
	if SpeedController.game_speed <= 0.0 or input_dir.length_squared() < 0.01:
		_play_idle()
		return

	var anim: StringName
	if absf(input_dir.x) >= absf(input_dir.y):
		anim = &"walk_right" if input_dir.x > 0.0 else &"walk_left"
	else:
		anim = &"walk_down" if input_dir.y > 0.0 else &"walk_up"

	if not _sprite.sprite_frames.has_animation(anim):
		anim = _first_walk_animation()
		if anim == &"":
			_play_idle()
			return

	if _sprite.animation != anim or not _sprite.is_playing():
		_sprite.play(anim)
	_sprite.speed_scale = SpeedController.game_speed


func _play_idle() -> void:
	if SpeedController.game_speed <= 0.0:
		_sprite.stop()
		return
	if _sprite.sprite_frames.has_animation(&"idle"):
		if _sprite.animation != &"idle" or not _sprite.is_playing():
			_sprite.play(&"idle")
		_sprite.speed_scale = SpeedController.game_speed
	else:
		_sprite.stop()


func _first_walk_animation() -> StringName:
	for candidate in FALLBACK_WALK_ANIMS:
		if _sprite.sprite_frames.has_animation(candidate):
			return candidate
	return &""
