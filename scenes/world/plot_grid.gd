extends Node2D

const PLOT_SCENE := preload("res://scenes/entities/plot/plot.tscn")
const GRID_SIZE: int = 80
const ROWS: int = 16
const COLS: int = 20
const ORIGIN: Vector2 = Vector2(1000, 1000)
const PLOT_SIZE: float = 70.0

# Exclusions — sesuai HTML: warehouse & seed cabinet
const WAREHOUSE_RECT := Rect2(1420, 1350, 180, 150)
const SEED_CABINET_RECT := Rect2(1300, 1380, 80, 90)
const WAREHOUSE_EXCLUDE_RADIUS: float = 130.0
const SEED_EXCLUDE_RADIUS: float = 90.0

var plots: Array[Plot] = []
var plots_by_grid: Dictionary = {}  # Vector2i(row, col) → Plot

var build_mode: bool = false
var grid_overlay: Node2D = null

func _ready() -> void:
    _generate_plots()
    EventBus.money_changed.connect(_on_money_changed)
    EventBus.log_append.emit("Plot grid initialized: %d plots." % plots.size(), "")
    _refresh_build_hints()

func set_grid_overlay(overlay: Node2D) -> void:
    grid_overlay = overlay
    _refresh_build_hints()

func _generate_plots() -> void:
    for r in range(ROWS):
        for c in range(COLS):
            var px: float = c * GRID_SIZE + ORIGIN.x
            var py: float = r * GRID_SIZE + ORIGIN.y
            var center: Vector2 = Vector2(px + GRID_SIZE / 2.0, py + GRID_SIZE / 2.0)

            # Exclusion check
            var wh_center: Vector2 = WAREHOUSE_RECT.position + WAREHOUSE_RECT.size / 2.0
            var seed_center: Vector2 = SEED_CABINET_RECT.position + SEED_CABINET_RECT.size / 2.0
            if center.distance_to(wh_center) < WAREHOUSE_EXCLUDE_RADIUS:
                continue
            if center.distance_to(seed_center) < SEED_EXCLUDE_RADIUS:
                continue

            # Initial unlocked: rows 7-8, cols 9-10 (sesuai HTML)
            var is_unlocked: bool = (r >= 7 and r <= 8 and c >= 9 and c <= 10)

            var plot := PLOT_SCENE.instantiate() as Plot
            plot.position = center
            plot.setup(r, c, Plot.State.EMPTY if is_unlocked else Plot.State.LOCKED)
            add_child(plot)
            plots.append(plot)
            plots_by_grid[Vector2i(r, c)] = plot

func _is_adjacent_to_unlocked(row: int, col: int) -> bool:
    var neighbors := [
        Vector2i(row - 1, col), Vector2i(row + 1, col),
        Vector2i(row, col - 1), Vector2i(row, col + 1),
    ]
    for n in neighbors:
        if plots_by_grid.has(n):
            var p: Plot = plots_by_grid[n]
            if p.state != Plot.State.LOCKED:
                return true
    return false

func _on_money_changed(_new_amount: int, _delta: int) -> void:
    if build_mode:
        _refresh_build_hints()

## Hint gembok/harga hanya untuk LOCKED yang bersebelahan dengan plot terbuka.
func _refresh_build_hints() -> void:
    var affordable: bool = GameState.money >= Plot.PRICE
    for plot in plots:
        var show_hint: bool = (
            build_mode
            and plot.state == Plot.State.LOCKED
            and _is_adjacent_to_unlocked(plot.row, plot.col)
        )
        plot.set_build_hint(show_hint, affordable)

    if is_instance_valid(grid_overlay):
        grid_overlay.call("set_build_mode", build_mode)

func toggle_build_mode() -> void:
    build_mode = not build_mode
    _refresh_build_hints()
    EventBus.log_append.emit("Build mode: %s" % ("ON" if build_mode else "OFF"), "laststand")

func try_unlock_at(world_pos: Vector2) -> bool:
    for plot in plots:
        if plot.state != Plot.State.LOCKED:
            continue
        var half: Vector2 = Vector2(PLOT_SIZE, PLOT_SIZE) / 2.0
        var local: Vector2 = world_pos - plot.position
        if local.x >= -half.x and local.x <= half.x and local.y >= -half.y and local.y <= half.y:
            if not _is_adjacent_to_unlocked(plot.row, plot.col):
                return false
            if GameState.money < Plot.PRICE:
                EventBus.log_append.emit("Insufficient funds for plot unlock (need %d G)." % Plot.PRICE, "crit_b")
                return false
            GameState.money -= Plot.PRICE
            plot.unlock()
            EventBus.floating_text_requested.emit(plot.position, "-%dG" % Plot.PRICE, Color("#ff5252"))
            EventBus.particles_requested.emit(plot.get_center_global(), Color("#ff9800"), 14)
            EventBus.log_append.emit("Plot unlocked (row %d, col %d) for %dG." % [plot.row, plot.col, Plot.PRICE], "")
            _refresh_build_hints()
            return true
    return false

func try_bulk_unlock(world_rect: Rect2) -> void:
    var unlockable: Array[Plot] = []
    var total_cost: int = 0
    for plot in plots:
        if plot.state != Plot.State.LOCKED:
            continue
        if not _is_adjacent_to_unlocked(plot.row, plot.col):
            continue
        if not world_rect.has_point(plot.position):
            continue
        unlockable.append(plot)
        total_cost += Plot.PRICE

    if unlockable.is_empty():
        return
    if GameState.money < total_cost:
        EventBus.log_append.emit("Insufficient funds for bulk unlock (need %d G)." % total_cost, "crit_b")
        return

    GameState.money -= total_cost
    for plot in unlockable:
        plot.unlock()
        EventBus.floating_text_requested.emit(plot.position, "-%dG" % Plot.PRICE, Color("#ff5252"))
        EventBus.particles_requested.emit(plot.get_center_global(), Color("#ff9800"), 10)
    EventBus.log_append.emit("Bulk unlock: %d plots for %dG." % [unlockable.size(), total_cost], "")
    _refresh_build_hints()
