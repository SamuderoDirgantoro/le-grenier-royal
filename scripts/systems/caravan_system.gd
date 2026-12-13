class_name CaravanSystem
extends Node
## Royal Logistics Tax: timer, wagon spawn, loading, dan settlement.

const WAGON_SCENE := preload("res://scenes/entities/wagon/wagon.tscn")

var timer_seconds: float = 60.0
var wagon_instance: Wagon = null

# State untuk mencegah partner bekerja normal saat loading
var is_loading: bool = false
var loader_bot_ids: Array[int] = []

var world: Node2D = null  # Set dari main


func _process(delta: float) -> void:
	if SpeedController.game_speed == 0.0:
		return

	var scaled_delta: float = delta * SpeedController.game_speed

	# Wagon selesai RETURNING dan sudah queue_free()
	if wagon_instance != null and not is_instance_valid(wagon_instance):
		wagon_instance = null
		timer_seconds = 60.0

	if wagon_instance == null:
		# Timer berjalan hanya jika wagon belum ada
		timer_seconds -= scaled_delta
		if timer_seconds <= 0.0:
			_spawn_wagon()

	# Kirim update ke HUD
	if wagon_instance != null:
		match wagon_instance.state:
			Wagon.State.WAITING:
				EventBus.wagon_state_changed.emit("WAITING")
			Wagon.State.ARRIVING:
				EventBus.wagon_state_changed.emit("ARRIVING")
			Wagon.State.RETURNING:
				EventBus.wagon_state_changed.emit("RETURNING")
	else:
		var total := ceili(timer_seconds)
		var m := total / 60
		var s := total % 60
		EventBus.wagon_state_changed.emit("IDLE:%d:%02d" % [m, s])


func _on_wagon_despawned() -> void:
	wagon_instance = null
	timer_seconds = 60.0


func _spawn_wagon() -> void:
	if world == null:
		return

	# Hitung pajak berdasarkan power
	var demand := 0
	if WarSystem.power_a > 3000.0:
		var excess: float = WarSystem.power_a - 3000.0
		demand = int(minf(400.0, 40.0 + (excess / 100.0) * 6.0))

	wagon_instance = WAGON_SCENE.instantiate() as Wagon
	if wagon_instance == null:
		return
	world.add_child(wagon_instance)
	wagon_instance.despawned.connect(_on_wagon_despawned)
	wagon_instance.start_arriving(demand)

	# Cari loader bot (25% dari total partner, minimal 1)
	var partners := _get_all_partners()
	var num_loaders := maxi(1, partners.size() / 4)
	loader_bot_ids.clear()
	for i in range(mini(num_loaders, partners.size())):
		loader_bot_ids.append(partners[i].partner_id)

	is_loading = true
	EventBus.log_append.emit(
		"Supply Caravan approaching! Expecting %d Grain." % demand, "laststand")


func _get_all_partners() -> Array[Partner]:
	var arr: Array[Partner] = []
	if world == null:
		return arr
	var pc := world.get_node_or_null("Partners")
	if pc != null:
		for child in pc.get_children():
			if child is Partner:
				arr.append(child as Partner)
	return arr


## Dipanggil oleh Partner saat mereka sampai di wagon.
func bot_deposit_wheat(_bot_id: int, amount: int) -> void:
	if wagon_instance == null or not is_instance_valid(wagon_instance):
		return
	if wagon_instance.state != Wagon.State.WAITING:
		return
	wagon_instance.deposit_cargo(amount)
	EventBus.floating_text_requested.emit(
		wagon_instance.position, "+%d" % amount, Color("#ffd700"))
	EventBus.particles_requested.emit(
		wagon_instance.global_position, Color("#ffd700"), 6)


## Dipanggil oleh Partner saat gudang kosong dan tidak ada bot lain yang bawa padi.
func check_wagon_completion() -> void:
	if wagon_instance == null or not is_instance_valid(wagon_instance):
		return
	if wagon_instance.state != Wagon.State.WAITING:
		return

	var any_carrying := false
	for partner in _get_all_partners():
		if loader_bot_ids.has(partner.partner_id) and partner.carried_wheat > 0:
			any_carrying = true
			break

	if GameState.warehouse_wheat <= 0 and not any_carrying:
		_finalize_caravan()


func _finalize_caravan() -> void:
	if wagon_instance == null or not is_instance_valid(wagon_instance):
		return
	if wagon_instance.state != Wagon.State.WAITING:
		return

	is_loading = false
	var demand: int = wagon_instance.tax_demand
	var cargo: int = wagon_instance.cargo_amount

	if cargo >= demand:
		var surplus: int = cargo - demand
		var earnings: int = surplus * 8
		GameState.money += earnings
		StatsTracker.total_wheat_sold += surplus
		StatsTracker.current_day_wheat += surplus
		StatsTracker.total_money_earned += earnings

		if demand > 0:
			EventBus.log_append.emit(
				"Royal Logistics Tax Paid! Requisitioned: %d 🌾. Export Revenue: +%dG" % [demand, earnings],
				"crit_a")
		else:
			EventBus.log_append.emit(
				"Supply Caravan Dispatched! Revenue: +%dG" % earnings, "crit_a")

		EventBus.floating_text_requested.emit(
			wagon_instance.position, "+%dG" % earnings, Color("#ffd700"))
		EventBus.particles_requested.emit(
			wagon_instance.global_position, Color("#ffd700"), 16)
		EventBus.caravan_dispatched.emit(earnings, demand)
	else:
		var deficit: int = demand - cargo
		var loss_power: int = deficit * 15
		var fine_gold: int = deficit * 12

		WarSystem.power_a = maxf(3000.0, WarSystem.power_a - loss_power)
		GameState.money = maxi(0, GameState.money - fine_gold)
		WarSystem.update_war_ui()

		EventBus.log_append.emit(
			"LOGISTICS DEFICIT! Shortfall: %d Grain. Penalty: -%d PWR & -%dG!" % [deficit, loss_power, fine_gold],
			"crit_b")
		EventBus.floating_text_requested.emit(
			wagon_instance.position, "DEFICIT: -%d PWR" % loss_power, Color("#ff5252"))
		EventBus.particles_requested.emit(
			wagon_instance.global_position, Color("#ff5252"), 16)
		EventBus.caravan_deficit.emit(deficit, loss_power, fine_gold)

	wagon_instance.depart()
