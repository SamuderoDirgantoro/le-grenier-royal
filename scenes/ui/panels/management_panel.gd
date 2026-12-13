extends PanelContainer

const POLICY_NAMES: Array[String] = [
	"Harvest First", "Plant First", "Plant Only", "Harvest Only"
]
const HIRE_COST: int = 100
const PARTNER_SCENE: PackedScene = preload("res://scenes/entities/partner/partner.tscn")

const UNIT_TYPES: Array[String] = ["militia", "infantry", "cavalry"]
const MILITARY_ROWS: Array[String] = ["RowMilitia", "RowInfantry", "RowCavalry"]
const MILITARY_COUNTS: Array[int] = [1, 5, 10]
const UNIT_SCENES := {
	"militia": preload("res://scenes/entities/military_unit/military_unit.tscn"),
}
const UNIT_DEFS := {
	"militia": preload("res://resources/data/militia.tres"),
	"infantry": preload("res://resources/data/infantry.tres"),
	"cavalry": preload("res://resources/data/cavalry.tres"),
}

var policy_quota: Array[int] = [1, 0, 0, 0]
var collapsed: bool = false

@onready var vbox: VBoxContainer = $VBox
@onready var policy_section: VBoxContainer = $VBox/PolicySection
@onready var hire_button: Button = $VBox/HireButton
@onready var military_section: VBoxContainer = get_node_or_null("VBox/MilitarySection")
@onready var collapse_button: Button = $VBox/Header/CollapseButton

var partner_container: Node2D = null  # di-set oleh main
var mil_container: Node2D = null  # di-set oleh main
var warehouse_pos: Vector2 = Vector2.ZERO

var _plus_buttons: Array[Button] = []
var _minus_buttons: Array[Button] = []
var _count_labels: Array[Label] = []

func _ready() -> void:
	hire_button.pressed.connect(_on_hire_pressed)
	collapse_button.pressed.connect(_on_collapse_pressed)
	_rebuild_policy_rows()
	_ensure_military_section()
	_setup_military_buttons()
	EventBus.partner_count_changed.connect(_on_partner_count_changed)
	_update_count_labels()

func set_partner_container(container: Node2D) -> void:
	partner_container = container
	_update_count_labels()

func set_military_spawn(container: Node2D, wh_pos: Vector2) -> void:
	mil_container = container
	warehouse_pos = wh_pos

## Fallback: bangun section dari kode bila .tscn lama tidak memilikinya.
func _ensure_military_section() -> void:
	if military_section != null:
		return
	military_section = VBoxContainer.new()
	military_section.name = "MilitarySection"
	military_section.add_theme_constant_override("separation", 2)

	var title := Label.new()
	title.name = "MilitaryTitle"
	title.text = "Military Recruitment"
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color("#ffd54f"))
	military_section.add_child(title)

	for i in range(UNIT_TYPES.size()):
		var def: UnitDef = UNIT_DEFS[UNIT_TYPES[i]]
		var row := HBoxContainer.new()
		row.name = MILITARY_ROWS[i]
		row.add_theme_constant_override("separation", 4)

		var name_label := Label.new()
		name_label.name = "NameLabel"
		name_label.text = "%s (%dG)" % [def.display_name, def.cost]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 12)
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(name_label)

		for count in MILITARY_COUNTS:
			var btn := Button.new()
			btn.name = "Btn%d" % count
			btn.text = "%dx" % count
			btn.custom_minimum_size = Vector2(32, 20)
			row.add_child(btn)

		military_section.add_child(row)

	vbox.add_child(military_section)

func _setup_military_buttons() -> void:
	for i in range(UNIT_TYPES.size()):
		var row: HBoxContainer = military_section.get_node(MILITARY_ROWS[i])
		for j in range(MILITARY_COUNTS.size()):
			var btn: Button = row.get_node("Btn%d" % MILITARY_COUNTS[j])
			btn.pressed.connect(_on_recruit_pressed.bind(UNIT_TYPES[i], MILITARY_COUNTS[j]))

func _on_recruit_pressed(unit_type: String, count: int) -> void:
	var def: UnitDef = UNIT_DEFS[unit_type]
	var total_cost: int = def.cost * count
	var total_power: int = def.power * count

	if GameState.money < total_cost:
		EventBus.log_append.emit(
			"Insufficient funds for recruitment (need %d G)." % total_cost, "crit_b")
		return

	GameState.money -= total_cost
	WarSystem.add_power_a(total_power)
	StatsTracker.total_military_donated += count
	StatsTracker.current_day_military += count

	EventBus.floating_text_requested.emit(
		warehouse_pos, "-%dG" % total_cost, Color("#ff5252"))
	EventBus.particles_requested.emit(warehouse_pos, Color("#42a5f5"), 10)
	EventBus.log_append.emit(
		"Recruited %dx %s (+%d PWR)." % [count, def.display_name, total_power], "crit_a")
	EventBus.military_recruited.emit(unit_type, count, total_power)

	if mil_container == null:
		return

	for _i in range(count):
		var u: MilitaryUnit = UNIT_SCENES["militia"].instantiate() as MilitaryUnit
		u.unit_def = def
		mil_container.add_child(u)
		u.global_position = warehouse_pos + Vector2(
			randf_range(-45.0, 45.0), 50.0 + randf_range(0.0, 40.0))
		u.start_delay = randf_range(0.0, 2.0)
		u.walk_speed = randf_range(0.5, 0.7)

func _rebuild_policy_rows() -> void:
	for child in policy_section.get_children():
		policy_section.remove_child(child)
		child.queue_free()
	_plus_buttons.clear()
	_minus_buttons.clear()
	_count_labels.clear()

	for i in range(4):
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 24)

		var name_label := Label.new()
		name_label.text = POLICY_NAMES[i]
		name_label.custom_minimum_size = Vector2(130, 0)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 12)
		row.add_child(name_label)

		var minus_btn := Button.new()
		minus_btn.text = "-"
		minus_btn.custom_minimum_size = Vector2(24, 20)
		minus_btn.pressed.connect(_on_policy_minus.bind(i))
		row.add_child(minus_btn)
		_minus_buttons.append(minus_btn)

		var count_label := Label.new()
		count_label.text = " %d " % policy_quota[i]
		count_label.custom_minimum_size = Vector2(30, 0)
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count_label.add_theme_font_size_override("font_size", 12)
		count_label.name = "CountLabel"
		row.add_child(count_label)
		_count_labels.append(count_label)

		var plus_btn := Button.new()
		plus_btn.text = "+"
		plus_btn.custom_minimum_size = Vector2(24, 20)
		plus_btn.pressed.connect(_on_policy_plus.bind(i))
		row.add_child(plus_btn)
		_plus_buttons.append(plus_btn)

		policy_section.add_child(row)

func _on_policy_minus(index: int) -> void:
	if policy_quota[index] > 0:
		policy_quota[index] -= 1
		_apply_policies()
		_update_count_labels()

func _on_policy_plus(index: int) -> void:
	var total: int = _quota_total()
	if total < _get_partner_count():
		policy_quota[index] += 1
		_apply_policies()
		_update_count_labels()

func _update_count_labels() -> void:
	var total: int = _quota_total()
	var count: int = _get_partner_count()
	for i in range(4):
		if i >= _count_labels.size():
			return
		_count_labels[i].text = " %d " % policy_quota[i]
		var can_add: bool = total < count
		_plus_buttons[i].disabled = not can_add
		_minus_buttons[i].disabled = policy_quota[i] <= 0

func _quota_total() -> int:
	var total: int = 0
	for v in policy_quota:
		total += v
	return total

func _apply_policies() -> void:
	if partner_container == null:
		return
	var partners: Array[Partner] = _get_partners()

	var assigned_index: int = 0
	for i in range(4):
		for _j in range(policy_quota[i]):
			if assigned_index >= partners.size():
				break
			partners[assigned_index].set_policy(i)
			assigned_index += 1

	# Sisanya tanpa policy → idle
	for k in range(assigned_index, partners.size()):
		partners[k].set_policy(0)
		partners[k].policy = -1

func _get_partners() -> Array[Partner]:
	var result: Array[Partner] = []
	if partner_container == null:
		return result
	for child in partner_container.get_children():
		if child is Partner:
			result.append(child as Partner)
	return result

func _get_partner_count() -> int:
	if partner_container == null:
		return 1
	return _get_partners().size()

func _on_partner_count_changed(_new_count: int) -> void:
	_apply_policies()
	_update_count_labels()

func _on_hire_pressed() -> void:
	if GameState.money < HIRE_COST:
		EventBus.log_append.emit(
			"Insufficient funds for hiring (need %d G)." % HIRE_COST, "crit_b")
		return
	if partner_container == null:
		return

	GameState.money -= HIRE_COST

	var current_count: int = _get_partner_count()
	var new_partner: Partner = PARTNER_SCENE.instantiate() as Partner
	new_partner.partner_id = current_count + 1
	new_partner.name = "Partner%d" % new_partner.partner_id
	partner_container.add_child(new_partner)
	# Spawn di bawah warehouse (y=1450 ada DI DALAM gedung 1350..1500).
	new_partner.global_position = Vector2(1450 + new_partner.partner_id * 20, 1530)

	GameState.set_partner_count(_get_partner_count())
	policy_quota[0] += 1  # default assign ke Harvest First
	_apply_policies()
	_update_count_labels()
	EventBus.log_append.emit("Vassal hired. Total: %d" % _get_partner_count(), "")

func _on_collapse_pressed() -> void:
	collapsed = not collapsed
	policy_section.visible = not collapsed
	hire_button.visible = not collapsed
	military_section.visible = not collapsed
	collapse_button.text = "[+]" if collapsed else "[-]"
