extends Node
## Umpan balik tombol global: hover membesar, klik mengecil + SFX + debu.
## Autoload ini memasang dirinya ke semua BaseButton yang masuk scene tree.

var _fx_layer: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fx_layer = CanvasLayer.new()
	_fx_layer.name = "UIFeedbackFX"
	_fx_layer.layer = 100
	add_child(_fx_layer)

	var tree := get_tree()
	if tree.node_added.is_connected(_on_node_added):
		tree.node_added.disconnect(_on_node_added)
	tree.node_added.connect(_on_node_added)
	_attach_recursive(tree.root)


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		_attach_button(node)


func _attach_recursive(node: Node) -> void:
	if node is BaseButton:
		_attach_button(node)
	for child in node.get_children():
		_attach_recursive(child)


func _attach_button(btn: BaseButton) -> void:
	if btn == null or btn.has_meta("ui_feedback_attached"):
		return
	btn.set_meta("ui_feedback_attached", true)
	btn.mouse_entered.connect(_on_hover_in.bind(btn))
	btn.mouse_exited.connect(_on_hover_out.bind(btn))
	btn.pressed.connect(_on_pressed.bind(btn))


func _on_hover_in(btn: BaseButton) -> void:
	if not is_instance_valid(btn) or btn.disabled:
		return
	var c := btn as Control
	c.pivot_offset = c.size * 0.5
	var tw: Tween = btn.create_tween()
	tw.tween_property(c, "scale", Vector2(1.08, 1.08), 0.08)
	tw.set_trans(Tween.TRANS_QUAD)
	tw.set_ease(Tween.EASE_OUT)


func _on_hover_out(btn: BaseButton) -> void:
	if not is_instance_valid(btn) or btn.disabled:
		return
	var c := btn as Control
	c.pivot_offset = c.size * 0.5
	var tw: Tween = btn.create_tween()
	tw.tween_property(c, "scale", Vector2.ONE, 0.1)
	tw.set_trans(Tween.TRANS_QUAD)
	tw.set_ease(Tween.EASE_OUT)


func _on_pressed(btn: BaseButton) -> void:
	if not is_instance_valid(btn):
		return
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.play_sfx("click")

	var c := btn as Control
	c.pivot_offset = c.size * 0.5
	var tw: Tween = btn.create_tween()
	tw.tween_property(c, "scale", Vector2(0.92, 0.92), 0.05)
	tw.tween_property(c, "scale", Vector2.ONE, 0.09)
	tw.set_trans(Tween.TRANS_QUAD)
	tw.set_ease(Tween.EASE_OUT)

	_spawn_dust(c)


func _spawn_dust(c: Control) -> void:
	if _fx_layer == null:
		return
	var p := CPUParticles2D.new()
	p.position = c.get_global_rect().get_center()
	p.amount = 14
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.55
	p.direction = Vector2(0.0, -1.0)
	p.spread = 180.0
	p.gravity = Vector2(0.0, 220.0)
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 110.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	p.color = Color(0.85, 0.78, 0.60, 0.9)
	p.local_coords = false
	p.emitting = true
	_fx_layer.add_child(p)

	var timer: SceneTreeTimer = get_tree().create_timer(0.9)
	timer.timeout.connect(p.queue_free)
