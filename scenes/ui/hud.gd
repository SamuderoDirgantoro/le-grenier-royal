extends CanvasLayer
## HUD top bar + context hint. Semua nilai resource di-update via EventBus.

@onready var money_label: Label = $TopBar/TopBarHBox/MoneyGroup/MoneyLabel
@onready var wheat_label: Label = $TopBar/TopBarHBox/WheatGroup/WheatLabel
@onready var seeds_label: Label = $TopBar/TopBarHBox/SeedsGroup/SeedsLabel
@onready var granary_label: Label = $TopBar/TopBarHBox/GranaryGroup/GranaryLabel
@onready var partners_label: Label = $TopBar/TopBarHBox/PartnersGroup/PartnersLabel
@onready var caravan_label: Label = $TopBar/TopBarHBox/CaravanGroup/CaravanLabel
@onready var date_label: Label = $TopBar/TopBarHBox/DateGroup/DateLabel
@onready var speed_buttons: Dictionary = {
	0.0: $TopBar/TopBarHBox/SpeedGroup/SpeedBtn0,
	1.0: $TopBar/TopBarHBox/SpeedGroup/SpeedBtn1,
	2.0: $TopBar/TopBarHBox/SpeedGroup/SpeedBtn2,
	5.0: $TopBar/TopBarHBox/SpeedGroup/SpeedBtn5,
	10.0: $TopBar/TopBarHBox/SpeedGroup/SpeedBtn10,
}
@onready var build_btn: Button = $TopBar/TopBarHBox/BuildBtn
@onready var panel_toggle_btn: Button = $PanelToggleBtn

signal panel_toggle_requested

var plot_grid: Node2D = null  # di-set oleh main

var _build_on_style: StyleBoxFlat

func _ready() -> void:
	EventBus.money_changed.connect(_on_money_changed)
	EventBus.inventory_changed.connect(_on_inventory_changed)
	EventBus.warehouse_changed.connect(_on_warehouse_changed)
	EventBus.partner_count_changed.connect(_on_partner_count_changed)
	EventBus.speed_changed.connect(_on_speed_changed)
	EventBus.date_changed.connect(_on_date_changed)
	EventBus.wagon_state_changed.connect(_on_wagon_state_changed)
	EventBus.wagon_cargo_changed.connect(_on_wagon_cargo_changed)
	EventBus.caravan_dispatched.connect(_on_caravan_dispatched)
	EventBus.caravan_deficit.connect(_on_caravan_deficit)

	_build_on_style = StyleBoxFlat.new()
	_build_on_style.bg_color = Color("#e67e22")
	_build_on_style.border_color = Color("#f39c12")
	_build_on_style.set_border_width_all(1)
	_build_on_style.set_corner_radius_all(6)
	_build_on_style.content_margin_left = 12.0
	_build_on_style.content_margin_top = 6.0
	_build_on_style.content_margin_right = 12.0
	_build_on_style.content_margin_bottom = 6.0

	_setup_speed_buttons()
	build_btn.pressed.connect(_on_build_pressed)
	panel_toggle_btn.pressed.connect(func() -> void: panel_toggle_requested.emit())

	# Init dari state saat ini (hot-reload / boot)
	_on_money_changed(GameState.money, 0)
	_on_inventory_changed(GameState.carried_wheat, GameState.carried_seeds)
	_on_warehouse_changed(GameState.warehouse_wheat, 0)
	_on_partner_count_changed(GameState.partner_count)
	_on_speed_changed(SpeedController.game_speed)
	_on_date_changed(
		DateUtils.format_date(StatsTracker.total_game_seconds),
		StatsTracker.total_game_seconds)
	refresh_build_state()

func set_plot_grid(pg: Node2D) -> void:
	plot_grid = pg
	refresh_build_state()

## True kalau posisi layar berada di atas top bar HUD.
## Dipakai main agar klik UI tidak memicu build/unlock di dunia.
func is_pointer_over_ui(screen_pos: Vector2) -> bool:
	var top_bar = $TopBar
	if top_bar != null and top_bar.get_global_rect().has_point(screen_pos):
		return true
	if panel_toggle_btn != null and panel_toggle_btn.get_global_rect().has_point(screen_pos):
		return true
	return false

func _setup_speed_buttons() -> void:
	for speed in speed_buttons.keys():
		var btn: Button = speed_buttons[speed]
		btn.pressed.connect(_on_speed_btn_pressed.bind(speed))

func _on_speed_btn_pressed(speed: float) -> void:
	SpeedController.set_speed(speed)

func _on_speed_changed(new_speed: float) -> void:
	for speed in speed_buttons.keys():
		var btn: Button = speed_buttons[speed]
		var is_active: bool = is_equal_approx(float(speed), new_speed)
		btn.modulate = Color(1, 1, 1, 1) if is_active else Color(1, 1, 1, 0.6)
		btn.disabled = is_active

func _on_money_changed(new_amount: int, _delta: int) -> void:
	money_label.text = str(new_amount)

func _on_inventory_changed(wheat: int, seeds: int) -> void:
	wheat_label.text = "%d/%d" % [wheat, GameState.MAX_CARRIED_WHEAT]
	seeds_label.text = "%d/%d" % [seeds, GameState.MAX_CARRIED_SEEDS]

func _on_warehouse_changed(wheat: int, _delta: int) -> void:
	granary_label.text = str(wheat)

func _on_partner_count_changed(new_count: int) -> void:
	partners_label.text = str(new_count)

func _on_date_changed(date_string: String, _total_days: int) -> void:
	date_label.text = date_string

func _on_build_pressed() -> void:
	if plot_grid != null:
		plot_grid.toggle_build_mode()
		refresh_build_state()

func refresh_build_state() -> void:
	var is_on: bool = plot_grid != null and plot_grid.build_mode
	build_btn.text = "Build: ON" if is_on else "Build: OFF"
	if is_on:
		build_btn.add_theme_stylebox_override("normal", _build_on_style)
		build_btn.add_theme_stylebox_override("hover", _build_on_style)
		build_btn.add_theme_stylebox_override("pressed", _build_on_style)
	else:
		build_btn.remove_theme_stylebox_override("normal")
		build_btn.remove_theme_stylebox_override("hover")
		build_btn.remove_theme_stylebox_override("pressed")

func _on_wagon_state_changed(state_info: String) -> void:
	if state_info == "ARRIVING":
		caravan_label.text = "Approaching..."
	elif state_info == "WAITING":
		caravan_label.text = "Loading Cargo..."
	elif state_info == "RETURNING":
		caravan_label.text = "Departing..."
	elif state_info.begins_with("IDLE:"):
		var parts := state_info.split(":")
		if parts.size() == 3:
			caravan_label.text = "%s:%s" % [parts[1], parts[2]]

func _on_wagon_cargo_changed(cargo_amount: int, tax_demand: int) -> void:
	caravan_label.tooltip_text = "Cargo: %d grain / Tax: %d grain" % [
		cargo_amount, tax_demand]

func _on_caravan_dispatched(revenue: int, tax_paid: int) -> void:
	caravan_label.tooltip_text = "Last caravan: +%dG revenue, %d grain tax" % [
		revenue, tax_paid]

func _on_caravan_deficit(deficit: int, power_penalty: int, gold_penalty: int) -> void:
	caravan_label.tooltip_text = "Last caravan short %d grain: -%d PWR, -%dG" % [
		deficit, power_penalty, gold_penalty]
