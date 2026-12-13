extends Node
## Temporary verification for the visual asset pass. Deleted after use.

const EXPECT_PLAYER_ANIMS := ["walk_down", "walk_left", "walk_right", "walk_up"]
const EXPECT_PARTNER_ANIMS := ["walk_down", "walk_left", "walk_right", "walk_up"]

var _failures: Array[String] = []


func _ready() -> void:
	_check_world()
	_check_player()
	_check_partner()
	_check_military()
	_check_wagon()
	_check_plot()
	if _failures.is_empty():
		print("VISUAL_CHECK: PASS")
	else:
		print("VISUAL_CHECK: FAIL")
		for f in _failures:
			print("  - ", f)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _fail(msg: String) -> void:
	_failures.append(msg)


func _nearest(node: Node) -> bool:
	if not node is CanvasItem:
		return true
	return (node as CanvasItem).texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST


func _check_world() -> void:
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	var ground: TileMapLayer = world.get_node("Ground") as TileMapLayer
	if ground == null:
		_fail("World/Ground is not a TileMapLayer")
		return
	if not ground.scale.is_equal_approx(Vector2(0.2, 0.2)):
		_fail("Ground scale is %s, expected (0.2, 0.2)" % ground.scale)
	if not _nearest(ground):
		_fail("Ground texture_filter is not Nearest")
	world.queue_free()


func _check_player() -> void:
	var scene: PackedScene = load("res://scenes/entities/player/player.tscn")
	var player: CharacterBody2D = scene.instantiate() as CharacterBody2D
	add_child(player)
	var sprite: AnimatedSprite2D = player.get_node("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null:
		_fail("Player/AnimatedSprite2D missing")
		player.queue_free()
		return
	if not _nearest(sprite):
		_fail("Player sprite texture_filter is not Nearest")
	var frames: SpriteFrames = sprite.sprite_frames
	if frames == null:
		_fail("Player SpriteFrames missing")
	else:
		for anim in EXPECT_PLAYER_ANIMS:
			if not frames.has_animation(anim):
				_fail("Player missing animation %s" % anim)
			elif frames.get_frame_count(anim) != 2:
				_fail("Player animation %s has %d frames, expected 2" % [anim, frames.get_frame_count(anim)])
		var tex: Texture2D = frames.get_frame_texture(&"walk_down", 0)
		if tex != null and tex.get_size() != Vector2(335, 93):
			_fail("Player walk_down frame size is %s, expected (335, 93)" % tex.get_size())
		var region: AtlasTexture = tex as AtlasTexture
		if region != null and not _region_inside(region):
			_fail("Player frame region exceeds its sheet cell")
	_check_feet_alignment(sprite, "Player")
	player.queue_free()


func _check_partner() -> void:
	var scene: PackedScene = load("res://scenes/entities/partner/partner.tscn")
	var partner: CharacterBody2D = scene.instantiate() as CharacterBody2D
	add_child(partner)
	var sprite: AnimatedSprite2D = partner.get_node("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null:
		_fail("Partner/AnimatedSprite2D missing")
		partner.queue_free()
		return
	if not _nearest(sprite):
		_fail("Partner sprite texture_filter is not Nearest")
	var frames: SpriteFrames = sprite.sprite_frames
	if frames == null:
		_fail("Partner SpriteFrames missing")
	else:
		for anim in EXPECT_PARTNER_ANIMS:
			if not frames.has_animation(anim):
				_fail("Partner missing animation %s" % anim)
			elif frames.get_frame_count(anim) != 2:
				_fail("Partner animation %s has %d frames, expected 2" % [anim, frames.get_frame_count(anim)])
		var tex: Texture2D = frames.get_frame_texture(&"walk_down", 0)
		if tex != null and tex.get_size() != Vector2(3200, 1066):
			_fail("Partner walk_down frame size is %s, expected (3200, 1066)" % tex.get_size())
	_check_feet_alignment(sprite, "Partner")
	partner.queue_free()


func _check_military() -> void:
	var scene: PackedScene = load("res://scenes/entities/military_unit/military_unit.tscn")
	var unit: Node2D = scene.instantiate() as Node2D
	add_child(unit)
	var sprite: AnimatedSprite2D = unit.get_node("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null:
		_fail("MilitaryUnit/AnimatedSprite2D missing")
		unit.queue_free()
		return
	if not _nearest(sprite):
		_fail("MilitaryUnit sprite texture_filter is not Nearest")
	unit.queue_free()

	var frames: SpriteFrames = load("res://assets/sprites/units/military_frames.tres") as SpriteFrames
	if frames == null:
		_fail("military_frames.tres failed to load")
		return
	for anim in ["militia", "infantry", "cavalry"]:
		if not frames.has_animation(anim):
			_fail("military_frames missing animation %s" % anim)
		elif frames.get_frame_count(anim) != 2:
			_fail("military_frames %s has %d frames, expected 2" % [anim, frames.get_frame_count(anim)])


func _check_wagon() -> void:
	var scene: PackedScene = load("res://scenes/entities/wagon/wagon.tscn")
	var wagon: Node2D = scene.instantiate() as Node2D
	add_child(wagon)
	var sprite: AnimatedSprite2D = wagon.get_node("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null:
		_fail("Wagon/AnimatedSprite2D missing")
		wagon.queue_free()
		return
	if not _nearest(sprite):
		_fail("Wagon sprite texture_filter is not Nearest")
	var frames: SpriteFrames = sprite.sprite_frames
	if frames == null:
		_fail("Wagon SpriteFrames missing")
	elif frames.get_frame_count(&"move") != 4:
		_fail("Wagon move animation has %d frames, expected 4" % frames.get_frame_count(&"move"))
	_check_feet_alignment(sprite, "Wagon", &"move")
	wagon.queue_free()


func _check_plot() -> void:
	var scene: PackedScene = load("res://scenes/entities/plot/plot.tscn")
	var plot: Area2D = scene.instantiate() as Area2D
	add_child(plot)
	var visual: Sprite2D = plot.get_node("Visual") as Sprite2D
	if visual == null:
		_fail("Plot/Visual missing")
		plot.queue_free()
		return
	if not _nearest(visual):
		_fail("Plot visual texture_filter is not Nearest")
	var expected_scale: float = 80.0 / visual.texture.get_width() if visual.texture != null else 0.0
	if visual.texture != null and not is_equal_approx(visual.scale.x, expected_scale):
		_fail("Plot visual scale is %.4f, expected %.4f (80px cell)" % [visual.scale.x, expected_scale])
	plot.queue_free()


func _region_inside(atlas: AtlasTexture) -> bool:
	var sheet: Texture2D = atlas.atlas
	if sheet == null:
		return false
	var r: Rect2 = atlas.region
	return r.position.x >= 0 and r.position.y >= 0 and r.end.x <= sheet.get_width() and r.end.y <= sheet.get_height()


func _check_feet_alignment(sprite: AnimatedSprite2D, label: String, anim: StringName = &"walk_down") -> void:
	var frames: SpriteFrames = sprite.sprite_frames
	if frames == null or frames.get_frame_count(anim) <= 0:
		return
	var tex: Texture2D = frames.get_frame_texture(anim, 0)
	if tex == null:
		return
	var bottom_local: float = sprite.offset.y + tex.get_height() * sprite.scale.y
	if absf(bottom_local) > 1.0:
		_fail("%s feet offset from origin is %.2f px (offset=%s scale=%s height=%.1f)" % [
			label, bottom_local, sprite.offset, sprite.scale, tex.get_height()])
