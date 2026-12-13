extends CanvasLayer
## Popup messenger untuk Battle, Requisition, dan Guerilla.
## Posisi: Battle tengah bawah, Requisition kiri bawah, Guerilla kanan bawah.

const DURATION: float = 5.0

@export_group("Ukuran Messenger")
@export var battle_size: float = 350.0
@export var requisition_size: float = 400.0
@export var guerilla_size: float = 400.0

@export_group("Posisi Messenger")
@export var battle_bottom_margin: float = -30
@export var requisition_bottom_margin: float = -10
@export var guerilla_bottom_margin: float = -10
@export var side_margin: float = 16.0
@export var battle_x_offset: float = 0.0
@export var requisition_x_offset: float = 0.0
@export var guerilla_x_offset: float = 0.0

const TEXTURES: Dictionary = {
	"battle_win": preload("res://assets/sprites/Messenger/BattleMessenger_Win.png"),
	"battle_lost": preload("res://assets/sprites/Messenger/BattleMessenger_Lost.png"),
	"requisition_incoming": preload("res://assets/sprites/Messenger/RequisitionMessenger_incoming.png"),
	"requisition_received": preload("res://assets/sprites/Messenger/RequisitionMessenger_received.png"),
	"guerilla_active": preload("res://assets/sprites/Messenger/GuerrilaMessenger_active.png"),
	"guerilla_unactive": preload("res://assets/sprites/Messenger/GuerrilaMessenger_unactive.png"),
}

@onready var popup: TextureRect = $Popup

var _tween: Tween = null
var _active_kind: String = ""
var _base_offsets: Array = []
var _popup_time: float = 0.0
var _tremble_time: float = 0.0
var _fade_out_started: bool = false


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	popup.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	popup.visible = false
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE

	EventBus.task_generated.connect(_on_task_generated)
	EventBus.task_completed.connect(_on_task_completed)
	EventBus.guerilla_activated.connect(_on_guerilla_activated)
	EventBus.guerilla_deactivated.connect(_on_guerilla_deactivated)
	EventBus.battle_ended.connect(_on_battle_ended)


func _process(delta: float) -> void:
	if not popup.visible:
		return
	_popup_time += delta

	if _active_kind == "battle_lost":
		_tremble_time -= delta
		if _tremble_time <= 0.0:
			_tremble_time = 0.05
			popup.offset_left = _base_offsets[0] + randf_range(-4.0, 4.0)
			popup.offset_top = _base_offsets[1] + randf_range(-4.0, 4.0)
	elif _active_kind == "battle_win":
		popup.offset_top = _base_offsets[1] + sin(_popup_time * 4.0) * 3.0
	elif _active_kind.begins_with("guerilla_"):
		var pulse: float = 1.0 + sin(_popup_time * 5.0) * 0.02
		popup.scale = Vector2.ONE * pulse
	elif _active_kind.begins_with("requisition_"):
		popup.offset_left = _base_offsets[0] + sin(_popup_time * 3.0) * 2.0

	if _popup_time >= DURATION and not _fade_out_started:
		_start_fade_out()


func _on_task_generated(_task: Dictionary) -> void:
	_show("requisition_incoming")


func _on_task_completed(_task: Dictionary, _power: int) -> void:
	_show("requisition_received")


func _on_guerilla_activated(_boost_percent: int) -> void:
	_show("guerilla_active")


func _on_guerilla_deactivated() -> void:
	_show("guerilla_unactive")


func _on_battle_ended(_round_number: int, winner: String, _score_a: int, _score_b: int) -> void:
	_show("battle_win" if winner == "IRLIN" else "battle_lost")


func _show(kind: String) -> void:
	if not TEXTURES.has(kind):
		return
	AudioManager.play_sfx("notification")
	_active_kind = kind
	_popup_time = 0.0
	_tremble_time = 0.0
	_fade_out_started = false
	popup.texture = TEXTURES[kind]
	popup.scale = Vector2.ONE
	popup.modulate.a = 0.0
	_place_popup(kind)
	_base_offsets = [popup.offset_left, popup.offset_top, popup.offset_right, popup.offset_bottom]
	_start_entrance(kind)
	popup.visible = true


func _place_popup(kind: String) -> void:
	var tex: Texture2D = popup.texture
	if tex == null:
		return
	var target: float = _target_size(kind)
	var tex_size: Vector2 = tex.get_size()
	var scale: float = target / maxf(tex_size.x, tex_size.y)
	var size: Vector2 = tex_size * scale
	var vp: Vector2 = get_viewport().get_visible_rect().size

	match kind:
		"battle_win", "battle_lost":
			popup.anchor_left = 0.5
			popup.anchor_right = 0.5
			popup.anchor_top = 1.0
			popup.anchor_bottom = 1.0
			popup.offset_left = -size.x * 0.5 + battle_x_offset
			popup.offset_right = size.x * 0.5 + battle_x_offset
			popup.offset_top = -size.y - battle_bottom_margin
			popup.offset_bottom = -battle_bottom_margin
		"requisition_incoming", "requisition_received":
			popup.anchor_left = 0.0
			popup.anchor_right = 0.0
			popup.anchor_top = 1.0
			popup.anchor_bottom = 1.0
			popup.offset_left = side_margin + requisition_x_offset
			popup.offset_right = side_margin + size.x + requisition_x_offset
			popup.offset_top = -size.y - requisition_bottom_margin
			popup.offset_bottom = -requisition_bottom_margin
		"guerilla_active", "guerilla_unactive":
			popup.anchor_left = 1.0
			popup.anchor_right = 1.0
			popup.anchor_top = 1.0
			popup.anchor_bottom = 1.0
			popup.offset_left = -size.x - side_margin + guerilla_x_offset
			popup.offset_right = -side_margin + guerilla_x_offset
			popup.offset_top = -size.y - guerilla_bottom_margin
			popup.offset_bottom = -guerilla_bottom_margin
		_:
			popup.offset_left = (vp.x - size.x) * 0.5
			popup.offset_right = popup.offset_left + size.x
			popup.offset_top = vp.y - size.y - 20.0
			popup.offset_bottom = vp.y - 20.0


func _target_size(kind: String) -> float:
	match kind:
		"battle_win", "battle_lost":
			return battle_size
		"requisition_incoming", "requisition_received":
			return requisition_size
		"guerilla_active", "guerilla_unactive":
			return guerilla_size
	return 220.0


func _start_entrance(kind: String) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_QUAD)
	_tween.set_ease(Tween.EASE_OUT)

	var slide: Vector2 = Vector2.ZERO
	match kind:
		"requisition_incoming", "requisition_received":
			slide = Vector2(-80.0, 0.0)
		"guerilla_active", "guerilla_unactive":
			slide = Vector2(80.0, 0.0)
		_:
			slide = Vector2(0.0, 80.0)

	popup.offset_left += slide.x
	popup.offset_top += slide.y
	_tween.tween_property(popup, "modulate:a", 1.0, 0.30)
	_tween.parallel().tween_property(popup, "offset_left", _base_offsets[0], 0.32)
	_tween.parallel().tween_property(popup, "offset_top", _base_offsets[1], 0.32)


func _start_fade_out() -> void:
	_fade_out_started = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_QUAD)
	_tween.set_ease(Tween.EASE_IN)
	_tween.tween_property(popup, "modulate:a", 0.0, 0.35)
	_tween.finished.connect(_hide)


func _hide() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	popup.visible = false
	popup.modulate.a = 1.0
	popup.scale = Vector2.ONE
	_active_kind = ""
