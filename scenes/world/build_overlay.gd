extends Node2D

var is_dragging: bool = false
var drag_start: Vector2 = Vector2.ZERO
var drag_current: Vector2 = Vector2.ZERO

@onready var _fill: ColorRect = $Fill
@onready var _border: Line2D = $Border


func _ready() -> void:
	_set_visual_visible(false)


func begin_drag(world_pos: Vector2) -> void:
	is_dragging = true
	drag_start = world_pos
	drag_current = world_pos
	_sync_visual()


func update_drag(world_pos: Vector2) -> void:
	if is_dragging:
		drag_current = world_pos
		_sync_visual()


func end_drag() -> Rect2:
	var r := _get_rect()
	is_dragging = false
	_set_visual_visible(false)
	return r


func _get_rect() -> Rect2:
	var start := Vector2(minf(drag_start.x, drag_current.x), minf(drag_start.y, drag_current.y))
	var end := Vector2(maxf(drag_start.x, drag_current.x), maxf(drag_start.y, drag_current.y))
	return Rect2(start, end - start)


func _sync_visual() -> void:
	var r := _get_rect()
	_fill.position = r.position
	_fill.size = r.size
	_border.points = PackedVector2Array([
		r.position,
		Vector2(r.position.x + r.size.x, r.position.y),
		r.position + r.size,
		Vector2(r.position.x, r.position.y + r.size.y),
	])
	_set_visual_visible(true)


func _set_visual_visible(value: bool) -> void:
	_fill.visible = value
	_border.visible = value
