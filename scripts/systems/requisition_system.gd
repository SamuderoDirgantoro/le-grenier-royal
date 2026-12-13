class_name RequisitionSystem
extends Node
## Royal Requisition: generates decrees and tracks their deadline.

const TASK_DURATION_DAYS: int = 90
const SPAWN_INTERVAL_DAYS: int = 90

var _next_spawn_day: int = SPAWN_INTERVAL_DAYS


func _process(delta: float) -> void:
	if SpeedController.game_speed == 0.0:
		return

	if GameState.current_task.is_empty():
		# Cek apakah sudah waktunya spawn task baru
		if StatsTracker.total_game_seconds >= _next_spawn_day:
			_generate_new_task()
			_next_spawn_day = StatsTracker.total_game_seconds + SPAWN_INTERVAL_DAYS
	else:
		# Kurangi durasi task yang sedang aktif (hari game)
		var task: Dictionary = GameState.current_task
		task.remaining_days -= delta * SpeedController.game_speed

		if task.remaining_days <= 0.0:
			EventBus.log_append.emit(
				"DECREE EXPIRED: %s has timed out." % task.title, "crit_b")
			GameState.clear_task()


func _generate_new_task() -> void:
	var roll := randf()
	var new_task := {}

	if roll < 0.6:
		# Militia Task (60%)
		new_task = {
			"title": "Northern Defense Mandate",
			"type": "militia",
			"unit_name": "Militia",
			"required": randi_range(15, 30),
			"unit_cost": 100,
			"unit_power": 1,
			"bonus_percent": randi_range(35, 50),
			"remaining_days": TASK_DURATION_DAYS,
			"active": true
		}
	else:
		# Infantry / Cavalry Task (40%)
		if randf() < 0.4:
			new_task = {
				"title": "Cavalry Vanguard Dispatch",
				"type": "cavalry",
				"unit_name": "Cavalry",
				"required": randi_range(2, 5),
				"unit_cost": 1000,
				"unit_power": 14,
				"bonus_percent": randi_range(60, 80),
				"remaining_days": TASK_DURATION_DAYS,
				"active": true
			}
		else:
			new_task = {
				"title": "Rapid Assault Directive",
				"type": "infantry",
				"unit_name": "Infantry",
				"required": randi_range(5, 10),
				"unit_cost": 500,
				"unit_power": 6,
				"bonus_percent": randi_range(55, 75),
				"remaining_days": TASK_DURATION_DAYS,
				"active": true
			}

	GameState.set_task(new_task)
	EventBus.log_append.emit(
		"NEW IMPERIAL DECREE: %s (+%d%% Bonus)!" % [new_task.title, new_task.bonus_percent],
		"laststand")
