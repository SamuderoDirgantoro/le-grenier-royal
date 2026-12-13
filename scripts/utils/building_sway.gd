extends Sprite2D
## Goyangan halus untuk bangunan. Tween berhenti saat game_speed == 0
## dan otomatis ikut berhenti saat SceneTree di-pause.

@export var sway_degrees: float = 0.7
@export var sway_scale_amount: float = 0.008
@export var sway_duration: float = 2.4

var _base_scale: Vector2 = Vector2.ONE
var _tween: Tween = null
var _paused_by_speed: bool = false


func _ready() -> void:
	_base_scale = scale
	_tween = create_tween().set_loops()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	_tween.tween_method(_apply_sway, 0.0, 1.0, sway_duration) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(_apply_sway, 1.0, 0.0, sway_duration) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sync_speed_state()


func _process(_delta: float) -> void:
	_sync_speed_state()


func _sync_speed_state() -> void:
	var should_pause: bool = SpeedController.game_speed == 0.0
	if should_pause == _paused_by_speed:
		return
	_paused_by_speed = should_pause
	if _tween == null or not _tween.is_valid():
		return
	if should_pause:
		_tween.pause()
	else:
		_tween.play()


func _apply_sway(weight: float) -> void:
	rotation = deg_to_rad(lerpf(-sway_degrees, sway_degrees, weight))
	scale = _base_scale * (1.0 + sway_scale_amount * sin(weight * PI))
