extends PanelContainer

const POLICY_NAMES: Array[String] = [
	"Harvest First", "Plant First", "Plant Only", "Harvest Only"
]

@onready var id_label: Label = $VBox/IdLabel
@onready var policy_label: Label = $VBox/PolicyLabel
@onready var status_label: Label = $VBox/StatusLabel
@onready var grain_label: Label = $VBox/GrainLabel
@onready var seeds_label: Label = $VBox/SeedsLabel

var target_partner: Partner = null

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS

func show_for(partner: Partner, screen_position: Vector2) -> void:
	target_partner = partner
	visible = true
	global_position = screen_position + Vector2(15, 15)
	_refresh()

func hide_tooltip() -> void:
	target_partner = null
	visible = false

func _process(_delta: float) -> void:
	if not visible:
		return
	if is_instance_valid(target_partner):
		_refresh()
	else:
		hide_tooltip()

func _refresh() -> void:
	if not is_instance_valid(target_partner):
		return
	id_label.text = "Vassal #%d" % target_partner.partner_id
	var policy_name: String = POLICY_NAMES[target_partner.policy] if target_partner.policy >= 0 else "Idle"
	policy_label.text = "Policy: %s" % policy_name
	status_label.text = "Status: %s" % target_partner.status_label.text
	grain_label.text = "Grain: %d/%d" % [
		target_partner.carried_wheat, Partner.MAX_CARRIED_WHEAT]
	seeds_label.text = "Seeds: %d/%d" % [
		target_partner.carried_seeds, Partner.MAX_CARRIED_SEEDS]
