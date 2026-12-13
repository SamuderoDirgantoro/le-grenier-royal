extends Node2D

var build_mode: bool = false

@onready var _canvas: ColorRect = $GridCanvas


func _ready() -> void:
	_apply_build_mode()


func set_build_mode(enabled: bool) -> void:
	if build_mode == enabled:
		return
	build_mode = enabled
	_apply_build_mode()


func _apply_build_mode() -> void:
	if _canvas == null:
		return
	var material := _canvas.material as ShaderMaterial
	if material != null:
		material.set_shader_parameter("build_mode", build_mode)
