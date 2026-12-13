extends Node

func _ready() -> void:
	_check()


func _check() -> void:
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame

	SpeedController.game_speed = 1.0

	var world: Node2D = main.get_node("World")
	var player: CharacterBody2D = world.get_node("Player")
	var partner: Partner = world.get_node("Partners/Partner1")
	var camera: Camera2D = player.get_node("Camera2D")

	player.global_position = Vector2(1450, 1580)
	partner.global_position = Vector2(1575, 1605)
	partner.set_policy(0)
	camera.position_smoothing_enabled = false
	camera.reset_smoothing()

	_spawn_military(world)
	_spawn_wagon(world)

	for i in range(45):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("res://tests/shot_game.png")
	get_tree().quit()


func _spawn_military(world: Node2D) -> void:
	var scene: PackedScene = load("res://scenes/entities/military_unit/military_unit.tscn")
	var defs: Array[Resource] = [
		load("res://resources/data/militia.tres"),
		load("res://resources/data/infantry.tres"),
		load("res://resources/data/cavalry.tres"),
	]
	var container: Node2D = world.get_node("Entities/Military")
	for i in range(defs.size()):
		var unit := scene.instantiate() as MilitaryUnit
		unit.unit_def = defs[i] as UnitDef
		container.add_child(unit)
		unit.global_position = Vector2(1380 + i * 75, 1450)
		unit.start_delay = 9999.0


func _spawn_wagon(world: Node2D) -> void:
	var wagon := load("res://scenes/entities/wagon/wagon.tscn").instantiate() as Wagon
	world.add_child(wagon)
	wagon.start_arriving(12)
	wagon.position = Vector2(1355, 1520)


func _capture(path: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		print("CAPTURE FAILED: ", path)
		return
	image.save_png(path)
	print("CAPTURED: ", path, " ", image.get_width(), "x", image.get_height())
