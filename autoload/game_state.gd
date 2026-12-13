extends Node
## Single source of truth untuk resource ekonomi.

var money: int = 1000:
    set(v):
        var delta = v - money
        money = v
        EventBus.money_changed.emit(money, delta)

var carried_wheat: int = 0
var carried_seeds: int = 25
var warehouse_wheat: int = 0
var partner_count: int = 1

const MAX_CARRIED_WHEAT: int = 5
const MAX_CARRIED_SEEDS: int = 25

func _emit_inventory() -> void:
    EventBus.inventory_changed.emit(carried_wheat, carried_seeds)

func set_carried_wheat(v: int) -> void:
    carried_wheat = clampi(v, 0, MAX_CARRIED_WHEAT)
    _emit_inventory()

func set_carried_seeds(v: int) -> void:
    carried_seeds = clampi(v, 0, MAX_CARRIED_SEEDS)
    _emit_inventory()

func add_warehouse_wheat(delta: int) -> void:
    var old = warehouse_wheat
    warehouse_wheat = maxi(0, warehouse_wheat + delta)
    EventBus.warehouse_changed.emit(warehouse_wheat, warehouse_wheat - old)

func set_partner_count(v: int) -> void:
    partner_count = maxi(1, v)
    EventBus.partner_count_changed.emit(partner_count)

# --- Royal Requisition ---
var current_task: Dictionary = {}

func set_task(task_data: Dictionary) -> void:
    current_task = task_data
    EventBus.task_generated.emit(current_task)

func clear_task() -> void:
    current_task = {}
    EventBus.task_expired.emit(current_task)

func fulfill_current_task() -> void:
    # Logika pemenuhan tugas dipindah ke UI/sistem lain;
    # di sini hanya menandai selesai.
    var completed := current_task.duplicate()
    clear_task()
    EventBus.task_completed.emit(completed, 0)  # Power di-handle oleh pemanggil

## Reset state ekonomi untuk campaign baru (tanpa Save/Load).
func reset_all() -> void:
    money = 1000
    set_carried_wheat(0)
    set_carried_seeds(MAX_CARRIED_SEEDS)
    var old_warehouse := warehouse_wheat
    warehouse_wheat = 0
    EventBus.warehouse_changed.emit(warehouse_wheat, warehouse_wheat - old_warehouse)
    set_partner_count(1)
    current_task = {}
    EventBus.task_expired.emit(current_task)
