extends CanvasLayer
## Campaign Debrief modal. Seluruh isi statistik dibentuk ulang via script.

@onready var title_label: Label = $Background/Panel/ScrollContainer/VBox/TitleLabel
@onready var rank_label: Label = $Background/Panel/ScrollContainer/VBox/RankLabel
@onready var stat_grid: GridContainer = $Background/Panel/ScrollContainer/VBox/StatGrid
@onready var crit_grid: GridContainer = $Background/Panel/ScrollContainer/VBox/CritGrid
@onready var fun_fact_label: RichTextLabel = $Background/Panel/ScrollContainer/VBox/FunFactBox/FunFactLabel
@onready var restart_btn: Button = $Background/Panel/ScrollContainer/VBox/RestartBtn


func _ready() -> void:
	# Tetap bisa menerima input saat get_tree().paused = true.
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	EventBus.game_over.connect(_on_game_over)
	restart_btn.pressed.connect(_on_restart_pressed)


func _on_game_over(is_win: bool, data: Dictionary) -> void:
	visible = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	title_label.text = "IRLIN TOTAL SUPREMACY" if is_win else "DEFEAT - CAMPAIGN LOST"
	title_label.modulate = Color("#4caf50") if is_win else Color("#ff5252")

	var score_a: int = int(data.get("score_a", 0))
	var score_b: int = int(data.get("score_b", 0))
	var militia_donated: int = int(data.get("militia_donated", 0))
	var money_earned: int = int(data.get("money_earned", 0))

	var rank := "Vanguard Commander"
	if militia_donated > 100:
		rank = "Legendary Warmaster"
	elif money_earned > 15000:
		rank = "Grand Magul Merchant"
	elif is_win and score_b == 0:
		rank = "Flawless Strategist"
	rank_label.text = "Rank: " + rank

	# Statistik utama
	_clear_grid(stat_grid)
	_add_stat_row(stat_grid, "Campaign Score:", "%d : %d" % [score_a, score_b])
	_add_stat_row(stat_grid, "Total Duration:", str(data.get("date_string", "-")))
	_add_stat_row(
		stat_grid,
		"Deployed (Irlin / Carim):",
		"%d / %d" % [int(data.get("total_deployed_a", 0)), int(data.get("total_deployed_b", 0))])
	_add_stat_row(
		stat_grid,
		"Casualties:",
		"%d / %d" % [int(data.get("total_loss_a", 0)), int(data.get("total_loss_b", 0))])
	_add_stat_row(stat_grid, "Total Recruited:", str(militia_donated))
	_add_stat_row(stat_grid, "Wheat Exported:", "%d 🌾" % int(data.get("wheat_sold", 0)))
	_add_stat_row(stat_grid, "Gold Acquired:", "%d 💰" % money_earned)

	# Statistik kritikal
	var crit_kita: Dictionary = data.get("crit_kita", {})
	var crit_musuh: Dictionary = data.get("crit_musuh", {})
	_clear_grid(crit_grid)
	_add_stat_row(
		crit_grid,
		"Minor Tactics:",
		"%d / %d" % [
			int(crit_kita.get("minor", 0)), int(crit_musuh.get("minor", 0))])
	_add_stat_row(
		crit_grid,
		"Decisive Strikes:",
		"%d / %d" % [
			int(crit_kita.get("telak", 0)), int(crit_musuh.get("telak", 0))])
	_add_stat_row(
		crit_grid,
		"Miracles:",
		"%d / %d" % [
			int(crit_kita.get("keajaiban", 0)), int(crit_musuh.get("keajaiban", 0))])
	_add_stat_row(
		crit_grid,
		"Catastrophes:",
		"%d / %d" % [
			int(crit_kita.get("katastropik", 0)), int(crit_musuh.get("katastropik", 0))])

	# Fun facts dari rekor campaign
	var ff_text := ""
	var most_outnumbered: Dictionary = StatsTracker.most_outnumbered_victory
	if not most_outnumbered.is_empty():
		ff_text += "• Fiercest Engagement: At wave #%d, Irlin held ground with %d power against %d Carim forces!\n" % [
			int(most_outnumbered.get("battle_num", 0)),
			int(most_outnumbered.get("us", 0)),
			int(most_outnumbered.get("enemy", 0)),
		]
	else:
		ff_text += "• War Equilibrium: The campaign maintained a balanced front.\n"

	var worst_fatal: Dictionary = StatsTracker.worst_fatal_event
	if not worst_fatal.is_empty():
		ff_text += "• Major Crisis: On Day %d, %s suffered a %s disaster!\n" % [
			int(worst_fatal.get("day", 0)),
			str(worst_fatal.get("side", "")),
			str(worst_fatal.get("name", "")),
		]

	var max_military: Dictionary = StatsTracker.max_military_per_day
	if int(max_military.get("count", 0)) > 0:
		ff_text += "• Mobilization Peak: Highest recruitment surge on Day %d with %d units!\n" % [
			int(max_military.get("day", 0)),
			int(max_military.get("count", 0)),
		]

	var max_wheat: Dictionary = StatsTracker.max_wheat_per_day
	if int(max_wheat.get("count", 0)) > 0:
		ff_text += "• Export Peak: Highest wheat export on Day %d with %d 🌾!\n" % [
			int(max_wheat.get("day", 0)),
			int(max_wheat.get("count", 0)),
		]

	fun_fact_label.text = ff_text


func _clear_grid(grid: GridContainer) -> void:
	for child in grid.get_children():
		child.queue_free()


func _add_stat_row(grid: GridContainer, label_text: String, value_text: String) -> void:
	var lbl := Label.new()
	lbl.text = label_text
	lbl.modulate = Color(0.7, 0.7, 0.7)
	grid.add_child(lbl)

	var val := Label.new()
	val.text = value_text
	val.modulate = Color.WHITE
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(val)


func _on_restart_pressed() -> void:
	get_tree().paused = false
	StatsTracker.reset_all()
	GameState.reset_all()
	SpeedController.set_speed(1.0)
	WarSystem.reset_campaign()
	get_tree().reload_current_scene()
