class_name SabotageSystem
extends Node
## Sabotage operatives: biaya acak, cooldown, dan pengurangan Power Carim Magna.

var gold_cost: int = 1000
var wheat_cost: int = 50
var cooldown_timer: float = 0.0


func _ready() -> void:
	generate_costs()
	EventBus.clash_occurred.connect(_on_clash_occurred)


func _process(delta: float) -> void:
	if SpeedController.game_speed == 0.0:
		return
	if cooldown_timer > 0.0:
		cooldown_timer -= delta * SpeedController.game_speed
		if cooldown_timer <= 0.0:
			cooldown_timer = 0.0
			EventBus.sabotage_ready.emit(gold_cost, wheat_cost)


func generate_costs() -> void:
	gold_cost = randi_range(1000, 10000)
	wheat_cost = randi_range(50, 300)
	EventBus.sabotage_ready.emit(gold_cost, wheat_cost)


func execute_sabotage(use_gold: bool) -> bool:
	if WarSystem.power_b <= 5000.0 or cooldown_timer > 0.0:
		return false

	if use_gold:
		if GameState.money < gold_cost:
			return false
		GameState.money -= gold_cost
	else:
		if GameState.warehouse_wheat < wheat_cost:
			return false
		GameState.warehouse_wheat -= wheat_cost
		EventBus.warehouse_changed.emit(GameState.warehouse_wheat, -wheat_cost)

	var success := randf() >= 0.25  # 75% chance

	if success:
		var reduction_pct := randf_range(0.01, 0.20)
		var power_reduced := int(WarSystem.power_b * reduction_pct)
		WarSystem.power_b = maxf(0.0, WarSystem.power_b - power_reduced)

		EventBus.log_append.emit(
			"SABOTAGE SUCCESSFUL: Operatives disrupted supply lines! -%d Enemy Power (-%.1f%%)!" % [power_reduced, reduction_pct * 100.0],
			"crit_a")
		EventBus.floating_text_requested.emit(
			Vector2(1600, 1600), "-%d ENEMY PWR" % power_reduced, Color("#64b5f6"))
		EventBus.particles_requested.emit(
			Vector2(1600, 1600), Color("#64b5f6"), 18)
		EventBus.sabotage_executed.emit(true, power_reduced, 0)
	else:
		EventBus.log_append.emit("SABOTAGE FAILED: Operatives compromised.", "crit_b")
		EventBus.particles_requested.emit(
			Vector2(1600, 1600), Color("#ff5252"), 14)
		EventBus.sabotage_executed.emit(false, 0, 0)

	cooldown_timer = randf_range(60.0, 180.0)
	generate_costs()
	WarSystem.update_war_ui()
	return true


func _on_clash_occurred(_log: String, _tag: String) -> void:
	# Cukup untuk memicu UI update jika diperlukan.
	pass
