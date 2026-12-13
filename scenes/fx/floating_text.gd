class_name FloatingText
extends Node2D

@onready var label: Label = $Label

var _tween: Tween = null


func setup(text: String, color: Color) -> void:
	label.text = text
	label.modulate = color


func _ready() -> void:
	# FX dunia ikut pause saat Game Over maupun Speed 0x.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	EventBus.speed_changed.connect(_on_speed_changed)

	# Animasi naik dan memudar
	_tween = create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	_tween.set_parallel(true)
	_tween.tween_property(self, "position:y", position.y - 40, 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tween.tween_property(label, "modulate:a", 0.0, 1.0).set_ease(Tween.EASE_IN).set_delay(0.3)

	# Hapus setelah selesai
	_tween.chain().tween_callback(queue_free)
	_apply_speed(SpeedController.game_speed)


func _on_speed_changed(new_speed: float) -> void:
	_apply_speed(new_speed)


func _apply_speed(new_speed: float) -> void:
	if _tween == null or not _tween.is_valid():
		return
	if new_speed <= 0.0:
		_tween.pause()
	else:
		_tween.set_speed_scale(new_speed)
		_tween.play()
