extends PanelContainer
## Royal Requisition panel: shows the active decree and fulfills it.

@onready var task_name_label: Label = $VBox/TaskNameLabel
@onready var req_label: Label = $VBox/ReqLabel
@onready var bonus_label: Label = $VBox/BonusLabel
@onready var deadline_label: Label = $VBox/DeadlineLabel
@onready var fulfill_btn: Button = $VBox/FulfillBtn

var military_container: Node2D = null
var warehouse_pos: Vector2 = Vector2.ZERO

const UNIT_SCENES := {
	"militia": preload("res://scenes/entities/military_unit/military_unit.tscn"),
	"infantry": preload("res://scenes/entities/military_unit/military_unit.tscn"),
	"cavalry": preload("res://scenes/entities/military_unit/military_unit.tscn"),
}
const UNIT_DEFS := {
	"militia": preload("res://resources/data/militia.tres"),
	"infantry": preload("res://resources/data/infantry.tres"),
	"cavalry": preload("res://resources/data/cavalry.tres"),
}

var _task: Dictionary = {}


func _ready() -> void:
	EventBus.task_generated.connect(_on_task_generated)
	EventBus.task_completed.connect(_on_task_completed)
	EventBus.task_expired.connect(_on_task_expired)
	fulfill_btn.pressed.connect(_on_fulfill_pressed)
	visible = false

	if not GameState.current_task.is_empty():
		_on_task_generated(GameState.current_task)


func set_military_spawn(container: Node2D, wh_pos: Vector2) -> void:
	military_container = container
	warehouse_pos = wh_pos


func _on_task_generated(task: Dictionary) -> void:
	_task = task
	visible = true

	var required: int = int(task.required)
	var bonus_percent: int = int(task.bonus_percent)

	task_name_label.text = str(task.title)
	req_label.text = "Required: %dx %s" % [required, str(task.unit_name)]
	bonus_label.text = "Bonus: +%d%% PWR" % bonus_percent
	_update_deadline_label()


func _on_task_completed(_task_data: Dictionary, _power_gained: int) -> void:
	visible = false
	_task = {}


func _on_task_expired(_task_data: Dictionary) -> void:
	visible = false
	_task = {}


func _process(_delta: float) -> void:
	if visible and not _task.is_empty():
		_update_deadline_label()


func _update_deadline_label() -> void:
	if _task.is_empty():
		return

	var remaining: int = int(_task.remaining_days)
	var total_cost: int = int(_task.unit_cost) * int(_task.required)

	deadline_label.text = "Deadline: %d Days" % remaining
	fulfill_btn.text = "Fulfill Decree (%dG)" % total_cost


func _on_fulfill_pressed() -> void:
	if _task.is_empty():
		return

	var task_type: String = str(_task.type)
	var required: int = int(_task.required)
	var unit_cost: int = int(_task.unit_cost)
	var unit_power: int = int(_task.unit_power)
	var bonus_percent: int = int(_task.bonus_percent)

	var total_cost: int = unit_cost * required
	if GameState.money < total_cost:
		EventBus.log_append.emit("Insufficient funds for decree.", "crit_b")
		return

	GameState.money -= total_cost

	var base_power: int = unit_power * required
	var bonus_power: int = int(base_power * (bonus_percent / 100.0))
	var total_power: int = base_power + bonus_power

	WarSystem.add_power_a(float(total_power))
	StatsTracker.total_military_donated += required
	StatsTracker.current_day_military += required
	EventBus.floating_text_requested.emit(
		warehouse_pos, "-%dG" % total_cost, Color("#ff5252"))
	EventBus.particles_requested.emit(warehouse_pos, Color("#42a5f5"), 10)

	# Spawn unit visual
	if military_container != null:
		var def: UnitDef = UNIT_DEFS[task_type]
		var scene: PackedScene = UNIT_SCENES[task_type]
		for _i in range(required):
			var u: MilitaryUnit = scene.instantiate() as MilitaryUnit
			u.unit_def = def
			military_container.add_child(u)
			u.global_position = warehouse_pos + Vector2(
				randf_range(-45.0, 45.0), 50.0 + randf_range(0.0, 40.0))
			u.start_delay = randf_range(0.0, 2.0)
			u.walk_speed = randf_range(0.5, 0.7)

	EventBus.log_append.emit(
		"REQUISITION COMPLETED: Dispatched %dx %s (+%d Power incl. +%d%% bonus)." % [
			required, str(_task.unit_name), total_power, bonus_percent], "crit_a")

	GameState.fulfill_current_task()
