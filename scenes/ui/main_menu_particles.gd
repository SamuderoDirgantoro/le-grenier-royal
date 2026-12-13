extends Node2D
## Ambient particles for the main menu: dust, petals and leaves drifting down
## and sideways on a slow wind. Zero assets — every sprite is generated here.

const COUNT: int = 46
const SPAWN_MARGIN: float = 40.0

var _particles: Array = []
var _textures: Array[Texture2D] = []
var _viewport_size: Vector2 = Vector2(1280, 860)
var _wind: float = 12.0
var _wind_time: float = 0.0

func _ready() -> void:
	_build_textures()
	_viewport_size = get_viewport_rect().size
	for i in range(COUNT):
		var kind: int = i % 3
		var tex: Texture2D = _textures[kind]
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(sprite)
		_particles.append(_make_particle(sprite, tex, kind, true))
	randomize()


func _process(delta: float) -> void:
	_wind_time += delta
	_wind = 14.0 + sin(_wind_time * 0.6) * 10.0
	for p in _particles:
		var sprite: Sprite2D = p["sprite"]
		var fall: float = p["fall"]
		var sway: float = p["sway"]
		var phase: float = p["phase"]
		var rot_speed: float = p["rot_speed"]
		p["phase"] = phase + delta * p["sway_speed"]
		sprite.position.y += fall * delta
		sprite.position.x += (_wind * p["wind_factor"] + sin(p["phase"]) * sway) * delta
		sprite.rotation += rot_speed * delta
		if sprite.position.y > _viewport_size.y + SPAWN_MARGIN or sprite.position.x > _viewport_size.x + SPAWN_MARGIN or sprite.position.x < -SPAWN_MARGIN:
			_respawn(p, false)


func _make_particle(sprite: Sprite2D, tex: Texture2D, kind: int, anywhere: bool) -> Dictionary:
	var scale_range := Vector2(0.35, 0.9) if kind == 0 else Vector2(0.5, 1.1)
	var s: float = randf_range(scale_range.x, scale_range.y)
	sprite.scale = Vector2.ONE * s
	var pos := Vector2(
		randf_range(-SPAWN_MARGIN, _viewport_size.x + SPAWN_MARGIN),
		randf_range(-SPAWN_MARGIN, _viewport_size.y) if anywhere else randf_range(-120.0, -SPAWN_MARGIN))
	sprite.position = pos
	sprite.rotation = randf() * TAU
	sprite.modulate = Color(1, 1, 1, randf_range(0.35, 0.85))
	return {
		"sprite": sprite,
		"fall": randf_range(12.0, 34.0) if kind == 0 else randf_range(22.0, 52.0),
		"sway": randf_range(8.0, 24.0),
		"sway_speed": randf_range(0.7, 1.6),
		"phase": randf() * TAU,
		"rot_speed": randf_range(-1.2, 1.2) if kind != 0 else randf_range(-0.2, 0.2),
		"wind_factor": randf_range(0.5, 1.3),
	}


func _respawn(p: Dictionary, anywhere: bool) -> void:
	var sprite: Sprite2D = p["sprite"]
	sprite.position = Vector2(
		randf_range(-SPAWN_MARGIN, _viewport_size.x + SPAWN_MARGIN),
		randf_range(-140.0, -SPAWN_MARGIN) if not anywhere else randf_range(-SPAWN_MARGIN, _viewport_size.y))
	p["phase"] = randf() * TAU


func _build_textures() -> void:
	_textures.clear()
	_textures.append(_make_dot(6, Color(0.95, 0.92, 0.78)))
	_textures.append(_make_petal(10, Color(0.98, 0.72, 0.82)))
	_textures.append(_make_leaf(12, Color(0.55, 0.78, 0.42)))


func _make_dot(size: int, color: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c: int = size / 2
	for y in range(size):
		for x in range(size):
			var d: float = Vector2(x - c, y - c).length()
			var a: float = clampf(1.0 - d / float(c + 1), 0.0, 1.0)
			img.set_pixel(x, y, Color(color, a))
	return ImageTexture.create_from_image(img)


func _make_petal(size: int, color: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c: float = size / 2.0
	for y in range(size):
		for x in range(size):
			var d: float = Vector2(x - c + 0.5, (y - c + 0.5) * 1.6).length()
			var a: float = clampf(1.0 - d / c, 0.0, 1.0)
			img.set_pixel(x, y, Color(color, a * 0.95))
	return ImageTexture.create_from_image(img)


func _make_leaf(size: int, color: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c: float = size / 2.0
	for y in range(size):
		for x in range(size):
			var nx: float = (x - c + 0.5) / c
			var ny: float = (y - c + 0.5) / c
			var leaf: float = 1.0 - clampf(nx * nx * 1.5 + ny * ny * 0.7, 0.0, 1.0)
			var vein: float = 0.0 if abs(nx) > 0.08 else 0.25
			var a: float = clampf(leaf - vein, 0.0, 1.0)
			img.set_pixel(x, y, Color(color, a))
	return ImageTexture.create_from_image(img)
