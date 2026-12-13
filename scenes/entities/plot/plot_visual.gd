extends Sprite2D

const PLOTS_TEXTURE: Texture2D = preload("res://assets/sprites/plots_sheet.png")
const EMPTY_REGION := Rect2(9.0, 106.0, 531.0, 524.0)
const SPROUT_REGION := Rect2(552.0, 106.0, 531.0, 525.0)
const GROWING_REGION := Rect2(1094.0, 106.0, 532.0, 524.0)
const READY_REGION := Rect2(1637.0, 106.0, 531.0, 524.0)
const HINT_SIZE := Vector2(70.0, 70.0)
## Plot cells are 80px apart in the world grid. The soil patch is drawn at that
## full cell size so adjacent plots read as one continuous tilled field instead
## of isolated 70px squares floating over the ground tiles.
const PLOT_CELL_SIZE: float = 80.0
const HINT_OK_COLOR := Color("#81c784")
const HINT_NO_COLOR := Color("#ff6b6b")

var _textures: Dictionary = {}
var _hint_root: Node2D = null
var _hint_panel: Panel = null
var _hint_style: StyleBoxFlat = null
var _hint_lock_body: Polygon2D = null
var _hint_lock_shackle: Line2D = null
var _hint_price: Label = null
var _hint_color: Color = Color.TRANSPARENT
var _last_state: int = -1
var _last_progress_step: int = -1

@onready var _plot: Plot = get_parent() as Plot


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_textures()
	_build_hint_nodes()
	refresh_state()


func _build_textures() -> void:
	_textures["empty"] = _make_atlas(EMPTY_REGION)
	_textures["sprout"] = _make_atlas(SPROUT_REGION)
	_textures["growing"] = _make_atlas(GROWING_REGION)
	_textures["ready"] = _make_atlas(READY_REGION)
	var base_size: Vector2 = (_textures["empty"] as AtlasTexture).get_size()
	if base_size.x > 0.0:
		scale = Vector2.ONE * (PLOT_CELL_SIZE / base_size.x)


func _make_atlas(region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = PLOTS_TEXTURE
	atlas.region = region
	return atlas


func _build_hint_nodes() -> void:
	if _plot == null:
		return
	_hint_root = Node2D.new()
	_hint_root.name = "BuildHint"
	_hint_root.z_index = 10
	_hint_root.visible = false
	_plot.add_child.call_deferred(_hint_root)

	_hint_panel = Panel.new()
	_hint_panel.name = "Panel"
	_hint_panel.position = -HINT_SIZE / 2.0
	_hint_panel.size = HINT_SIZE
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_style = StyleBoxFlat.new()
	_hint_style.bg_color = Color(0.02, 0.02, 0.02, 0.78)
	_hint_style.border_width_left = 2
	_hint_style.border_width_top = 2
	_hint_style.border_width_right = 2
	_hint_style.border_width_bottom = 2
	_hint_style.corner_radius_top_left = 2
	_hint_style.corner_radius_top_right = 2
	_hint_style.corner_radius_bottom_left = 2
	_hint_style.corner_radius_bottom_right = 2
	_hint_panel.add_theme_stylebox_override("panel", _hint_style)
	_hint_root.add_child(_hint_panel)

	_hint_lock_body = Polygon2D.new()
	_hint_lock_body.name = "LockBody"
	_hint_lock_body.polygon = PackedVector2Array([
		Vector2(-6.0, -17.0), Vector2(6.0, -17.0),
		Vector2(6.0, -7.0), Vector2(-6.0, -7.0),
	])
	_hint_root.add_child(_hint_lock_body)

	_hint_lock_shackle = Line2D.new()
	_hint_lock_shackle.name = "LockShackle"
	_hint_lock_shackle.width = 2.0
	_hint_lock_shackle.points = PackedVector2Array([
		Vector2(-5.0, -17.0), Vector2(-5.0, -21.0),
		Vector2(-2.0, -24.0), Vector2(2.0, -24.0),
		Vector2(5.0, -21.0), Vector2(5.0, -17.0),
	])
	_hint_root.add_child(_hint_lock_shackle)

	_hint_price = Label.new()
	_hint_price.name = "Price"
	_hint_price.position = Vector2(-35.0, 2.0)
	_hint_price.size = Vector2(70.0, 18.0)
	_hint_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_price.add_theme_font_size_override("font_size", 11)
	_hint_price.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_hint_price.add_theme_constant_override("outline_size", 3)
	_hint_root.add_child(_hint_price)


func refresh_state() -> void:
	if _plot == null:
		return

	var progress_step: int = 0
	if _plot.state == Plot.State.GROWING:
		var progress: float = 1.0 - (_plot.grow_timer / Plot.GROW_TIME_SECONDS)
		progress_step = 1 if progress >= 0.5 else 0

	if _plot.state == _last_state and progress_step == _last_progress_step:
		_update_hint()
		return

	_last_state = _plot.state
	_last_progress_step = progress_step
	modulate = Color.WHITE

	match _plot.state:
		Plot.State.LOCKED:
			texture = _textures["empty"]
			modulate = Color(0.30, 0.30, 0.30, 0)
		Plot.State.EMPTY:
			texture = _textures["empty"]
		Plot.State.GROWING:
			texture = _textures["sprout"] if progress_step == 0 else _textures["growing"]
		Plot.State.READY:
			texture = _textures["ready"]

	_update_hint()


func _update_hint() -> void:
	if _hint_root == null or _plot == null:
		return
	var show_hint: bool = (
		_plot.state == Plot.State.LOCKED
		and _plot.build_hint_visible
	)
	_hint_root.visible = show_hint
	if not show_hint:
		return

	var hint_color: Color = HINT_OK_COLOR if _plot.build_hint_affordable else HINT_NO_COLOR
	if hint_color != _hint_color:
		_hint_color = hint_color
		_hint_style.border_color = hint_color
		_hint_lock_body.color = hint_color
		_hint_lock_shackle.default_color = hint_color
		_hint_price.add_theme_color_override("font_color", hint_color)
	_hint_price.text = "%dG" % Plot.PRICE
