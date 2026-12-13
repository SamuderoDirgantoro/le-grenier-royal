class_name Wagon
extends Node2D
## Kereta logistik kerajaan: datang, memuat padi, lalu pergi.

signal despawned

enum State { IDLE, ARRIVING, WAITING, RETURNING }

const START_X: float = 1000.0
const TARGET_X: float = 1420.0
const RETURN_X: float = -600.0
const SPEED: float = 60.0  # px/sec
const RETURN_SPEED: float = 180.0  # px/sec — 3x longer/visible retreat before despawn

var state: State = State.IDLE
var cargo_amount: int = 0
var tax_demand: int = 0

var _bob_time: float = 0.0

@onready var cargo_label: Label = $CargoLabel
@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_align_sprite_to_ground()
	_sprite.stop()
	_sprite.frame = 0


func _process(delta: float) -> void:
	if SpeedController.game_speed == 0.0:
		_sprite.speed_scale = 0.0
		_sprite.stop()
		return
	if state == State.IDLE:
		return

	var scaled_delta: float = delta * SpeedController.game_speed

	match state:
		State.ARRIVING:
			position.x += SPEED * scaled_delta
			if position.x >= TARGET_X:
				position.x = TARGET_X
				state = State.WAITING
				EventBus.wagon_state_changed.emit("WAITING")
		State.RETURNING:
			position.x -= RETURN_SPEED * scaled_delta
			if position.x <= RETURN_X:
				position.x = RETURN_X
				state = State.IDLE
				despawned.emit()
				queue_free()

	if state == State.ARRIVING or state == State.RETURNING:
		_bob_time += scaled_delta * 8.0
		_sprite.position.y = sin(_bob_time) * 2.0
		if not _sprite.is_playing():
			_sprite.play(&"move")
		_sprite.speed_scale = SpeedController.game_speed
	else:
		_sprite.position.y = 0.0
		_sprite.stop()
		_sprite.frame = 0

	_update_label()


## Pivot the wagon so its wheels rest on the node origin (the ground line).
func _align_sprite_to_ground() -> void:
	if _sprite.sprite_frames == null or _sprite.sprite_frames.get_frame_count(&"move") <= 0:
		return
	var tex: Texture2D = _sprite.sprite_frames.get_frame_texture(&"move", 0)
	if tex == null:
		return
	_sprite.offset = Vector2(0.0, -tex.get_height() * _sprite.scale.y)


func start_arriving(demand: int) -> void:
	position = Vector2(START_X, 1520.0)  # Sesuai HTML (y=1520)
	tax_demand = demand
	cargo_amount = 0
	state = State.ARRIVING
	_bob_time = 0.0
	_sprite.flip_h = false
	EventBus.wagon_state_changed.emit("ARRIVING")
	EventBus.wagon_cargo_changed.emit(cargo_amount, tax_demand)
	visible = true
	_update_label()


func deposit_cargo(amount: int) -> void:
	cargo_amount += amount
	EventBus.wagon_cargo_changed.emit(cargo_amount, tax_demand)
	_update_label()


func depart() -> void:
	state = State.RETURNING
	_sprite.flip_h = true
	EventBus.wagon_state_changed.emit("RETURNING")


func _update_label() -> void:
	if cargo_label == null:
		return
	if state == State.RETURNING:
		cargo_label.text = "Returning..."
	elif state == State.WAITING:
		cargo_label.text = "LOADING: %d 🌾" % cargo_amount
	elif state == State.ARRIVING:
		cargo_label.text = "Approaching..."
