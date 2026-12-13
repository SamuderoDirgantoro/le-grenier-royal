class_name ParticleBurst
extends Node2D

const CLEANUP_SECONDS: float = 1.0

@onready var particles: GPUParticles2D = $GPUParticles2D

var _cleanup_timer: float = CLEANUP_SECONDS


func setup(color: Color) -> void:
	# Warna partikel mengikuti konteks event.
	particles.modulate = color


func _ready() -> void:
	# FX dunia ikut pause saat Game Over maupun Speed 0x.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	EventBus.speed_changed.connect(_on_speed_changed)
	particles.emitting = true
	_apply_speed(SpeedController.game_speed)


func _process(delta: float) -> void:
	var speed: float = SpeedController.game_speed
	if speed <= 0.0:
		return
	_cleanup_timer -= delta * speed
	if _cleanup_timer <= 0.0:
		queue_free()


func _on_speed_changed(new_speed: float) -> void:
	_apply_speed(new_speed)


func _apply_speed(new_speed: float) -> void:
	if particles == null:
		return
	particles.speed_scale = maxf(0.0, new_speed)
