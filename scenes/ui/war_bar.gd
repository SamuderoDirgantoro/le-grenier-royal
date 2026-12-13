extends PanelContainer

@onready var power_a_label: Label = $VBoxContainer/LabelsHBox/PowerALabel
@onready var power_b_label: Label = $VBoxContainer/LabelsHBox/PowerBLabel
@onready var score_label: Label = $VBoxContainer/LabelsHBox/ScoreLabel
@onready var bar_bg: Panel = $VBoxContainer/BarBG
@onready var bar_blue: ColorRect = $VBoxContainer/BarBG/BarBlue
@onready var bar_red: ColorRect = $VBoxContainer/BarBG/BarRed
@onready var war_log_label: Label = $VBoxContainer/WarLogLabel

var _ratio: float = 0.5
var _display_ratio: float = 0.5
var _shake_tween: Tween = null

func _ready() -> void:
	EventBus.war_power_changed.connect(_on_power_changed)
	EventBus.war_score_changed.connect(_on_score_changed)
	EventBus.clash_occurred.connect(_on_clash)
	EventBus.battle_started.connect(_on_battle_started)
	EventBus.battle_ended.connect(_on_battle_ended)
	EventBus.military_recruited.connect(_on_military_recruited)

	bar_bg.resized.connect(_apply_bar_ratio)

	# Init
	_on_power_changed(WarSystem.power_a, WarSystem.power_b)
	_on_score_changed(WarSystem.score_a, WarSystem.score_b)
	_display_ratio = _ratio
	_apply_bar_ratio.call_deferred()


func _process(delta: float) -> void:
	if SpeedController.game_speed > 0.0:
		_display_ratio = lerpf(_display_ratio, _ratio, clampf(delta * 8.0, 0.0, 1.0))
	else:
		_display_ratio = _ratio
	_apply_bar_ratio()


func _on_power_changed(p_a: float, p_b: float) -> void:
	power_a_label.text = "🛡️ IRLIN: %d" % int(p_a)
	power_b_label.text = "⚔️ CARIM MAGNA: %d" % int(p_b)

	var total := p_a + p_b
	if total > 0.0:
		_ratio = clampf(p_a / total, 0.02, 0.98)
	else:
		_ratio = 0.5

func _on_score_changed(s_a: int, s_b: int) -> void:
	score_label.text = "WAR SCORE [ %d : %d ] (Target: 10)" % [s_a, s_b]

func _on_clash(log_text: String, color_tag: String) -> void:
	war_log_label.text = log_text
	if color_tag == "crit_a":
		war_log_label.modulate = Color("#90caf9")
	elif color_tag == "crit_b":
		war_log_label.modulate = Color("#ffab91")
	elif color_tag == "laststand":
		war_log_label.modulate = Color("#ffe082")
	else:
		war_log_label.modulate = Color.WHITE
	_shake_bar()


func _on_battle_started(_round: int, _p_a: float, _p_b: float) -> void:
	war_log_label.text = "New battle wave commenced!"
	war_log_label.modulate = Color.WHITE

func _on_battle_ended(round_number: int, winner: String, score_a: int, score_b: int) -> void:
	war_log_label.text = "Wave #%d concluded: %s wins (%d : %d)" % [
		round_number, winner, score_a, score_b]
	war_log_label.modulate = Color("#90caf9") if winner == "IRLIN" else Color("#ffab91")

func _on_military_recruited(unit_type: String, count: int, total_power: int) -> void:
	war_log_label.text = "Reinforcements: %dx %s (+%d PWR)" % [
		count, unit_type.capitalize(), total_power]
	war_log_label.modulate = Color("#a5d6a7")

func _apply_bar_ratio() -> void:
	if bar_bg == null or bar_blue == null or bar_red == null:
		return
	var width: float = bar_bg.size.x
	var blue_width: float = width * _display_ratio
	bar_blue.offset_left = 0.0
	bar_blue.offset_right = blue_width
	bar_red.offset_left = blue_width
	bar_red.offset_right = width


func _shake_bar() -> void:
	if SpeedController.game_speed <= 0.0 or bar_bg == null:
		return
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_shake_tween = create_tween()
	_shake_tween.tween_method(
		func(_value: float) -> void:
			bar_bg.position.x = randf_range(-3.0, 3.0),
		0.0, 1.0, 0.2)
	_shake_tween.finished.connect(func() -> void:
		if bar_bg != null:
			bar_bg.position.x = 0.0)
