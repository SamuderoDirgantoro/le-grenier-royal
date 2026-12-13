extends Node2D

const WORLD_WIDTH: float = 3500.0
const WORLD_HEIGHT: float = 3000.0

# Batas gerak player (margin 50 px dari tepi)
const PLAYER_BOUNDS := Rect2(50, 50, 3100, 2300)  # x∈[50,3150], y∈[50,2350]

@onready var warehouse: Warehouse = $Buildings/Warehouse
@onready var seed_cabinet: SeedCabinet = $Buildings/SeedCabinet
@onready var plot_grid: Node2D = $PlotContainer
@onready var partners_container: Node2D = $Partners
@onready var ground: TileMapLayer = $Ground

func _ready() -> void:
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paint_ground()

func _paint_ground() -> void:
	if ground.tile_set == null:
		return
	var source_id: int = 0
	if not ground.tile_set.has_source(source_id):
		return
	var tile_size := Vector2(ground.tile_set.tile_size)
	var node_scale: Vector2 = ground.scale.abs()
	var cell_size: Vector2 = tile_size * node_scale
	if cell_size.x <= 0.0 or cell_size.y <= 0.0:
		return
	var cols: int = ceili(WORLD_WIDTH / cell_size.x)
	var rows: int = ceili(WORLD_HEIGHT / cell_size.y)
	for row in range(rows):
		for col in range(cols):
			ground.set_cell(Vector2i(col, row), source_id, Vector2i.ZERO, 0)

func get_player_bounds() -> Rect2:
	return PLAYER_BOUNDS

func get_warehouse() -> Warehouse:
	return warehouse

func get_seed_cabinet() -> SeedCabinet:
	return seed_cabinet

func get_plot_grid() -> Node2D:
	return plot_grid

func get_partners_container() -> Node2D:
	return partners_container
