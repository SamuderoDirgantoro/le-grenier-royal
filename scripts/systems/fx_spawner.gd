extends Node
## Pusat spawn FloatingText dan ParticleBurst untuk seluruh game.

const FLOATING_TEXT_SCENE := preload("res://scenes/fx/floating_text.tscn")
const PARTICLE_BURST_SCENE := preload("res://scenes/fx/particle_burst.tscn")

var world_node: Node2D = null  # Di-set dari main.gd


func _ready() -> void:
	EventBus.floating_text_requested.connect(_on_floating_text_requested)
	EventBus.particles_requested.connect(_on_particles_requested)


func _on_floating_text_requested(world_pos: Vector2, text: String, color: Color) -> void:
	if not is_instance_valid(world_node):
		return

	var ft: Node2D = FLOATING_TEXT_SCENE.instantiate() as Node2D
	# Set posisi sebelum add_child agar target Tween di _ready memakai posisi yang benar.
	ft.position = world_node.to_local(world_pos)
	world_node.add_child(ft)
	ft.call("setup", text, color)


func _on_particles_requested(world_pos: Vector2, color: Color, count: int) -> void:
	if not is_instance_valid(world_node):
		return

	var burst: Node2D = PARTICLE_BURST_SCENE.instantiate() as Node2D
	burst.position = world_node.to_local(world_pos)
	world_node.add_child(burst)
	burst.call("setup", color)

	var particles: GPUParticles2D = burst.get_node("GPUParticles2D") as GPUParticles2D
	if particles != null:
		particles.amount = maxi(1, count)
