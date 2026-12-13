class_name SabotagePanel
extends PanelContainer
## Panel sabotase: tampil saat Power Carim Magna > 5000.

@onready var target_label: Label = $VBox/TargetLabel
@onready var status_label: Label = $VBox/StatusLabel
@onready var gold_btn: Button = $VBox/HBoxButtons/GoldBtn
@onready var wheat_btn: Button = $VBox/HBoxButtons/WheatBtn
@onready var sabotage_sys: SabotageSystem = null  # Di-set dari main


func _ready() -> void:
	EventBus.sabotage_ready.connect(_on_ready)
	EventBus.sabotage_executed.connect(_on_executed)
	gold_btn.pressed.connect(func() -> void: _attempt(true))
	wheat_btn.pressed.connect(func() -> void: _attempt(false))
	PanelCollapseHelper.attach(self)
	visible = false


func _process(_delta: float) -> void:
	if sabotage_sys == null:
		return

	var unlocked: bool = WarSystem.power_b > 5000.0
	visible = unlocked

	if unlocked:
		target_label.text = "Target: Carim Magna (PWR: %d)" % int(WarSystem.power_b)
		if sabotage_sys.cooldown_timer > 0.0:
			status_label.text = "Cooldown: %ds" % int(sabotage_sys.cooldown_timer)
			gold_btn.disabled = true
			wheat_btn.disabled = true
		else:
			status_label.text = "Operation Ready!"
			gold_btn.disabled = false
			wheat_btn.disabled = false


func _on_ready(g_cost: int, r_cost: int) -> void:
	gold_btn.text = "Fund (%dG)" % g_cost
	wheat_btn.text = "Supply (%d 🌾)" % r_cost


func _on_executed(_success: bool, _drain: int, _cd: int) -> void:
	# UI akan update otomatis di _process
	pass


func _attempt(use_gold: bool) -> void:
	if sabotage_sys != null:
		sabotage_sys.execute_sabotage(use_gold)


func refresh_costs() -> void:
	if sabotage_sys != null:
		_on_ready(sabotage_sys.gold_cost, sabotage_sys.wheat_cost)
