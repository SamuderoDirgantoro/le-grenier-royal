class_name GuerillaPanel
extends PanelContainer
## Panel Guerilla: tampil hanya saat Irlin tertinggal skor >= 3.

@onready var status_label: Label = $VBox/StatusLabel
@onready var boost_label: Label = $VBox/BoostLabel
@onready var bar_bg: Panel = $VBox/BarBG
@onready var bar_blue: ColorRect = $VBox/BarBG/BarBlue
@onready var bar_red: ColorRect = $VBox/BarBG/BarRed

var animated_ratio: float = 50.0
var target_ratio: float = 50.0

var _shake_timer: float = 0.0
var _blink_timer: float = 0.0


func _ready() -> void:
	EventBus.guerilla_activated.connect(_on_guerilla_activated)
	EventBus.guerilla_deactivated.connect(_on_guerilla_deactivated)


func _on_guerilla_activated(boost_percent: int) -> void:
	visible = true
	status_label.text = "ACTIVE (Score Deficit ≥ 3)"
	boost_label.text = "Locked Boost: +%d%% Enemy Loss" % boost_percent


func _on_guerilla_deactivated() -> void:
	visible = false


func _process(delta: float) -> void:
	var is_underdog: bool = (WarSystem.score_b - WarSystem.score_a) >= 3
	visible = is_underdog

	if not is_underdog:
		_reset_bar_effects()
		return

	status_label.text = "ACTIVE (Score Deficit ≥ 3)"
	boost_label.text = "Locked Boost: +%d%% Enemy Loss" % WarSystem.guerilla_boost_percent

	var scaled_delta: float = delta * SpeedController.game_speed
	if scaled_delta <= 0.0:
		_reset_bar_effects()
		return

	if randf() < 0.05:
		target_ratio = randf_range(20.0, 80.0)
	animated_ratio = lerpf(animated_ratio, target_ratio, scaled_delta * 2.0)
	_update_bar_widths()
	_update_shake(scaled_delta)
	_update_blink(scaled_delta)


func _update_bar_widths() -> void:
	if bar_bg == null or bar_blue == null or bar_red == null:
		return
	var width: float = bar_bg.size.x
	var blue_width: float = width * (animated_ratio / 100.0)
	bar_blue.offset_left = 0.0
	bar_blue.offset_right = blue_width
	bar_red.offset_left = blue_width
	bar_red.offset_right = width


func _update_shake(scaled_delta: float) -> void:
	if bar_bg == null:
		return
	_shake_timer -= scaled_delta
	if _shake_timer <= 0.0:
		_shake_timer = 0.05
		bar_bg.position.x = randf_range(-2.0, 2.0)


func _update_blink(scaled_delta: float) -> void:
	if bar_blue == null:
		return
	if _blink_timer > 0.0:
		_blink_timer -= scaled_delta
		if _blink_timer <= 0.0:
			bar_blue.modulate = Color.WHITE
	elif randf() < 0.05:
		bar_blue.modulate = Color(1.5, 1.5, 1.5)
		_blink_timer = 0.1


func _reset_bar_effects() -> void:
	_shake_timer = 0.0
	_blink_timer = 0.0
	if bar_bg != null:
		bar_bg.position.x = 0.0
	if bar_blue != null:
		bar_blue.modulate = Color.WHITE
