class_name MilitaryUnit
extends Node2D

@export var unit_def: UnitDef

var walk_speed: float = 1.2
var start_delay: float = 0.0
var state: String = "GATHERING"

var _walk_anim: StringName = &"walk_down"
var _bob_time: float = 0.0

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	# 1. Sembunyikan total di awal
	_sprite.visible = false
	
	# 2. Tunggu sepersekian detik (1 frame) agar script pemanggil selesai memasukkan data 'Militia'
	await get_tree().process_frame
	
	# 3. Baru konfigurasi sprite dengan data yang benar
	_configure_sprite()

func _process(delta: float) -> void:
	if SpeedController.game_speed == 0.0:
		_sprite.speed_scale = 0.0
		return
	var scaled_delta: float = delta * SpeedController.game_speed
	_sprite.speed_scale = SpeedController.game_speed

	if state == "GATHERING":
		state = "WAITING_START"

	if state == "WAITING_START":
		if start_delay > 0.0:
			start_delay -= scaled_delta
		else:
			state = "MARCHING"

	if state == "MARCHING":
		global_position.y += walk_speed * 60.0 * scaled_delta
		_bob_time += scaled_delta * 10.0
		_sprite.position.y = sin(_bob_time) * 2.0
		_play_walk()
		if global_position.y > 2400.0:
			queue_free()
	else:
		_sprite.position.y = 0.0
		_sprite.stop()

func _configure_sprite() -> void:
	if unit_def == null or unit_def.sprite_frames == null:
		_sprite.visible = false
		return

	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.sprite_frames = unit_def.sprite_frames
	var frames: SpriteFrames = unit_def.sprite_frames
	
	if frames.has_animation(&"walk_down"):
		_walk_anim = &"walk_down"
	elif frames.has_animation(StringName(unit_def.type)):
		_walk_anim = StringName(unit_def.type)
	else:
		var names: PackedStringArray = frames.get_animation_names()
		if names.is_empty():
			_sprite.visible = false
			return
		_walk_anim = StringName(names[0])

	# Paksa animasi langsung ke tipe unit. Tanpa ini AnimatedSprite2D bisa
	# sempat memakai animasi default (cavalry) satu frame sebelum _play_walk().
	_sprite.animation = _walk_anim
	_sprite.frame = 0

	var first_texture: Texture2D = frames.get_frame_texture(_walk_anim, 0)
	if first_texture == null:
		_sprite.visible = false
		return

	var target_height: float = 56.0 * (unit_def.size_radius / 10.0)
	var sprite_scale: float = target_height / float(first_texture.get_height())
	_sprite.scale = Vector2.ONE * sprite_scale
	_sprite.offset = Vector2(0.0, -first_texture.get_height() * sprite_scale)
	_sprite.stop()
	
	# 4. Baru munculkan setelah semuanya siap
	_sprite.visible = true

func _play_walk() -> void:
	if not _sprite.visible:
		return
	if not _sprite.sprite_frames.has_animation(_walk_anim):
		return
	if not _sprite.is_playing():
		_sprite.play(_walk_anim)
