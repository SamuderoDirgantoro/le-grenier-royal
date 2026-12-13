class_name Plot
extends Area2D

enum State { LOCKED, EMPTY, GROWING, READY }

const GROW_TIME_SECONDS: float = 90  # 180 frames @ 60fps × 0.025 = 4.5s (sesuai HTML: timer -= 0.025 per frame → 180/40=4.5s)
const PRICE: int = 20
const SIZE: Vector2 = Vector2(70, 70)

@export var row: int = 0
@export var col: int = 0

var state: State = State.LOCKED
var grow_timer: float = 0.0
var reserved_by: int = -1  # partner ID, dipakai Request 5

# Visual Build Mode: hanya plot LOCKED yang bersebelahan dengan plot terbuka
# yang menampilkan ikon gembok + harga saat build mode aktif.
var build_hint_visible: bool = false
var build_hint_affordable: bool = false

@onready var _visual: Node2D = get_node_or_null("Visual") as Node2D

func setup(p_row: int, p_col: int, p_state: State) -> void:
	row = p_row
	col = p_col
	state = p_state
	_refresh_visual()

func _process(delta: float) -> void:
	if state == State.GROWING:
		grow_timer -= delta * SpeedController.game_speed
		if grow_timer <= 0.0:
			state = State.READY
			grow_timer = 0.0
		_refresh_visual()  # progress animation

func unlock() -> void:
	if state == State.LOCKED:
		state = State.EMPTY
		_refresh_visual()

func plant() -> void:
	if state == State.EMPTY:
		state = State.GROWING
		grow_timer = GROW_TIME_SECONDS
		_refresh_visual()

func harvest() -> void:
	if state == State.READY:
		state = State.EMPTY
		grow_timer = 0.0
		_refresh_visual()

## plot.position di-set ke center plot oleh plot_grid. Visual (Sprite2D)
## memakai texture Atlas yang centered di origin → global_position SUDAH center.
## (Spec menambahkan SIZE/2 → radius interaksi 55 px jadi bergeser 35 px.)
func get_center_global() -> Vector2:
	return global_position

## Minta refresh visual (dipakai plot_grid saat build mode berubah).
func refresh() -> void:
	_refresh_visual()

## Atur state visual hint build. Hanya refresh kalau nilainya berubah agar
## ikon gembok tidak berkedip setiap frame.
func set_build_hint(p_visible: bool, p_affordable: bool) -> void:
	if build_hint_visible == p_visible and build_hint_affordable == p_affordable:
		return
	build_hint_visible = p_visible
	build_hint_affordable = p_affordable
	_refresh_visual()

## Satu-satunya pintu refresh visual: Area2D sendiri tidak menggambar apa pun,
## jadi child Visual yang memperbarui texture/hint-nya.
func _refresh_visual() -> void:
	if is_instance_valid(_visual) and _visual.has_method("refresh_state"):
		_visual.call("refresh_state")
