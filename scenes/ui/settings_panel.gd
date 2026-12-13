extends PanelContainer
## Panel Settings mandiri: ukuran dan letaknya diatur di sini, tidak mengikuti
## container menu. Set `panel_width` / `panel_height` / `center_offset` untuk
## mengubah bentuk panel tanpa menyentuh node lain.

@export var panel_width: float = 360.0
@export var panel_height: float = 340.0
@export var center_offset: Vector2 = Vector2(0.0, 75.0)

func _ready() -> void:
	_apply_layout()


func _apply_layout() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var left: float = (vp.x - panel_width) * 0.5 + center_offset.x
	var top: float = (vp.y - panel_height) * 0.5 + center_offset.y
	anchors_preset = 0
	offset_left = left
	offset_top = top
	offset_right = left + panel_width
	offset_bottom = top + panel_height
