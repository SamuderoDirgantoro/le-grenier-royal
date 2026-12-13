extends Node

const DRAG_THRESHOLD: float = 10.0
const PLOT_INTERACT_RADIUS: float = 55.0

@onready var world: Node2D = $World
@onready var player: CharacterBody2D = $World/Player
@onready var plot_grid: Node2D = $World/PlotContainer
@onready var grid_overlay: Node2D = $World/GridOverlay
@onready var build_overlay: Node2D = $World/BuildOverlay
@onready var hud: CanvasLayer = $HUD
@onready var context_hint: Label = $HUD/ContextHint
@onready var management_panel: PanelContainer = $UILayer/ManagementPanel
@onready var partner_tooltip: PanelContainer = $UILayer/PartnerTooltip
@onready var partners_container: Node2D = $World/Partners
@onready var military_container: Node2D = $World/Entities/Military
@onready var side_log: PanelContainer = $LogLayer/SideLog
@onready var war_bar: PanelContainer = $HUD/WarBar
@onready var task_panel: PanelContainer = $UILayer/TaskPanel
@onready var sabotage_panel: SabotagePanel = $UILayer/SabotagePanel
@onready var guerilla_panel: GuerillaPanel = $UILayer/GuerillaPanel
@onready var caravan_system: Node = $CaravanSystem
@onready var sabotage_sys: SabotageSystem = $SabotageSystem

var _mouse_down_world_pos: Vector2 = Vector2.ZERO
var _mouse_dragging: bool = false
var _date_tick_accumulator: float = 0.0
var _panels_visible: bool = false

func _ready() -> void:
	AudioManager.play_gameplay_music()
	FXSpawner.world_node = world

	management_panel.set_partner_container(partners_container)
	management_panel.set_military_spawn(military_container, world.get_warehouse().get_center())
	task_panel.set_military_spawn(military_container, world.get_warehouse().get_center())
	hud.set_plot_grid(plot_grid)
	plot_grid.set_grid_overlay(grid_overlay)
	GameState.set_partner_count(_count_partners())
	WarSystem.update_war_ui()
	caravan_system.world = world
	sabotage_panel.sabotage_sys = sabotage_sys
	sabotage_panel.refresh_costs()
	hud.panel_toggle_requested.connect(_on_panel_toggle_requested)
	EventBus.task_generated.connect(func(_task: Dictionary) -> void: _apply_panel_visibility())
	EventBus.task_completed.connect(func(_task: Dictionary, _power: int) -> void: _apply_panel_visibility())
	EventBus.task_expired.connect(func(_task: Dictionary) -> void: _apply_panel_visibility())
	_apply_panel_visibility()

func _on_panel_toggle_requested() -> void:
	_panels_visible = not _panels_visible
	_apply_panel_visibility()


func _apply_panel_visibility() -> void:
	side_log.visible = _panels_visible
	task_panel.visible = _panels_visible and not GameState.current_task.is_empty()


func _process(delta: float) -> void:
	if plot_grid.build_mode and player.has_target:
		player.clear_move_target()
	_update_context_hint()
	_update_partner_tooltip()
	_tick_date(delta)

func _tick_date(delta: float) -> void:
	if SpeedController.game_speed == 0.0:
		return
	_date_tick_accumulator += delta * SpeedController.game_speed
	while _date_tick_accumulator >= 1.0:
		_date_tick_accumulator -= 1.0
		StatsTracker.total_game_seconds += 1
		StatsTracker.track_daily_reset(StatsTracker.total_game_seconds)
		var date_str: String = DateUtils.format_date(StatsTracker.total_game_seconds)
		EventBus.date_changed.emit(date_str, StatsTracker.total_game_seconds)

func _count_partners() -> int:
	var count: int = 0
	for child in partners_container.get_children():
		if child is Partner:
			count += 1
	return count

func _update_partner_tooltip() -> void:
	var mouse_world: Vector2 = world.get_global_mouse_position()
	var hovering_partner: Partner = null
	for child in partners_container.get_children():
		if child is Partner:
			if mouse_world.distance_to(child.global_position) < 25.0:
				hovering_partner = child
				break

	if hovering_partner != null:
		var screen_pos: Vector2 = get_viewport().get_mouse_position()
		partner_tooltip.show_for(hovering_partner, screen_pos)
	else:
		partner_tooltip.hide_tooltip()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if plot_grid.build_mode and not _is_pointer_over_ui(event.position):
				var wp: Vector2 = world.get_global_mouse_position()
				_mouse_down_world_pos = wp
				_mouse_dragging = false
				build_overlay.begin_drag(wp)
		else:
			if plot_grid.build_mode and build_overlay.is_dragging:
				var wp: Vector2 = world.get_global_mouse_position()
				var drag_dist: float = wp.distance_to(_mouse_down_world_pos)
				var drag_rect: Rect2 = build_overlay.end_drag()
				if drag_dist < DRAG_THRESHOLD:
					plot_grid.try_unlock_at(_mouse_down_world_pos)
				else:
					plot_grid.try_bulk_unlock(drag_rect)

	if event is InputEventMouseMotion and build_overlay.is_dragging:
		var wp: Vector2 = world.get_global_mouse_position()
		build_overlay.update_drag(wp)

## Klik yang dimulai di atas UI (HUD / panel) tidak boleh memicu build di dunia.
func _is_pointer_over_ui(screen_pos: Vector2) -> bool:
	if hud.is_pointer_over_ui(screen_pos):
		return true
	if management_panel.visible and management_panel.get_global_rect().has_point(screen_pos):
		return true
	if partner_tooltip.visible and partner_tooltip.get_global_rect().has_point(screen_pos):
		return true
	if side_log.visible and side_log.get_global_rect().has_point(screen_pos):
		return true
	if war_bar.visible and war_bar.get_global_rect().has_point(screen_pos):
		return true
	if task_panel.visible and task_panel.get_global_rect().has_point(screen_pos):
		return true
	if sabotage_panel.visible and sabotage_panel.get_global_rect().has_point(screen_pos):
		return true
	if guerilla_panel.visible and guerilla_panel.get_global_rect().has_point(screen_pos):
		return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT):
		if not plot_grid.build_mode and not _is_pointer_over_ui(event.position):
			player.set_move_target(world.get_global_mouse_position())
		return

	if event.is_action_pressed("toggle_build"):
		plot_grid.toggle_build_mode()
		hud.refresh_build_state()
		return

	if event.is_action_pressed("interact"):
		_handle_interact()
		return

func _handle_interact() -> void:
	var player_pos: Vector2 = player.global_position
	var warehouse: Warehouse = world.get_warehouse()
	var seed_cabinet: SeedCabinet = world.get_seed_cabinet()
	var plot_grid_ref: Node2D = world.get_plot_grid()

	# Priority 1: Deposit wheat to warehouse
	if warehouse.is_player_in_range(player_pos) and GameState.carried_wheat > 0:
		var deposited: int = GameState.carried_wheat
		GameState.add_warehouse_wheat(deposited)
		GameState.set_carried_wheat(0)
		EventBus.sfx_requested.emit("click")
		EventBus.floating_text_requested.emit(
			warehouse.get_center(), "+%d" % deposited, Color("#ffb74d"))
		EventBus.particles_requested.emit(
			warehouse.get_center(), Color("#ffd54f"), 8)
		return

	# Priority 2: Refill seeds from cabinet
	if seed_cabinet.is_player_in_range(player_pos):
		GameState.set_carried_seeds(GameState.MAX_CARRIED_SEEDS)
		EventBus.sfx_requested.emit("click")
		EventBus.floating_text_requested.emit(
			seed_cabinet.get_center(), "Seeds Refilled", Color("#ab47bc"))
		EventBus.particles_requested.emit(
			seed_cabinet.get_center(), Color("#ce93d8"), 8)
		return

	# Priority 3: Plot interaction (nearest in radius)
	var nearest_plot: Plot = null
	var nearest_dist: float = PLOT_INTERACT_RADIUS
	for plot in plot_grid_ref.plots:
		var dist: float = player_pos.distance_to(plot.get_center_global())
		if dist < nearest_dist:
			nearest_dist = dist
			nearest_plot = plot

	if nearest_plot != null:
		if nearest_plot.state == Plot.State.EMPTY and GameState.carried_seeds > 0:
			nearest_plot.plant()
			GameState.set_carried_seeds(GameState.carried_seeds - 1)
			EventBus.sfx_requested.emit("click")
			EventBus.floating_text_requested.emit(
				nearest_plot.position, "Planted", Color("#ffd54f"))
			EventBus.particles_requested.emit(
				nearest_plot.get_center_global(), Color("#81c784"), 8)
		elif nearest_plot.state == Plot.State.READY and GameState.carried_wheat < GameState.MAX_CARRIED_WHEAT:
			nearest_plot.harvest()
			GameState.set_carried_wheat(GameState.carried_wheat + 1)
			EventBus.sfx_requested.emit("harvest")
			EventBus.floating_text_requested.emit(
				nearest_plot.position, "+1 🌾", Color("#ffb74d"))
			EventBus.particles_requested.emit(
				nearest_plot.get_center_global(), Color("#aed581"), 12)
		return

func _update_context_hint() -> void:
	if not is_instance_valid(player):
		return
	var pos: Vector2 = player.global_position
	var hint: String = ""

	var wh: Warehouse = world.get_warehouse()
	var sc: SeedCabinet = world.get_seed_cabinet()

	if wh.is_player_in_range(pos) and GameState.carried_wheat > 0:
		hint = "[E] Deposit %d Wheat to Granary" % GameState.carried_wheat
	elif sc.is_player_in_range(pos):
		hint = "[E] Refill Seeds"
	else:
		var pg: Node2D = world.get_plot_grid()
		for plot in pg.plots:
			if pos.distance_to(plot.get_center_global()) < PLOT_INTERACT_RADIUS:
				if plot.state == Plot.State.EMPTY and GameState.carried_seeds > 0:
					hint = "[E] Plant"
				elif plot.state == Plot.State.READY and GameState.carried_wheat < GameState.MAX_CARRIED_WHEAT:
					hint = "[E] Harvest"
				break

	context_hint.text = hint
