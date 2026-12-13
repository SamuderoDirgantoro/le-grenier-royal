class_name Partner
extends CharacterBody2D
## Vassal bot: state machine otonom (restock → plant/harvest → deposit).

enum State {
	IDLE,
	RESTOCK_SEEDS,
	FIND_PLOT,
	WALK_TO_PLOT,
	PLANTING,
	HARVESTING,
	DEPOSIT_WHEAT,
	RETURN_TO_DEPOSIT,
	WANDER,
	LOADING_WAGON,
}

const SPEED_NORMAL: float = 1.2  # px/frame @60fps ≈ 72 px/s
const SPEED_SLOW: float = 0.7
const ACTION_DURATION_SECONDS: float = 1.0
const MAX_CARRIED_WHEAT: int = 5
const MAX_CARRIED_SEEDS: int = 25
const ARRIVE_DISTANCE: float = 30.0
const WANDER_MIN_DIST: float = 50.0
const WANDER_MAX_DIST: float = 200.0
const TARGET_SPRITE_HEIGHT: float = 57.0
const FALLBACK_WALK_ANIMS: Array[StringName] = [
	&"walk_down", &"walk_left", &"walk_right", &"walk_up",
]

@export var partner_id: int = 1

var state: State = State.IDLE
var current_target_plot: Plot = null
var wander_target: Vector2 = Vector2.ZERO
var wander_timer: float = 0.0

var carried_wheat: int = 0
var carried_seeds: int = 25
var action_timer: float = 0.0

var policy: int = 0  # 0=HarvestFirst, 1=PlantFirst, 2=PlantOnly, 3=HarvestOnly

var show_tooltip: bool = false

@onready var status_label: Label = $StatusLabel
@onready var hover_area: Area2D = $HoverArea
@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	hover_area.mouse_entered.connect(_on_mouse_enter)
	hover_area.mouse_exited.connect(_on_mouse_leave)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _sprite.sprite_frames != null:
		_configure_sprite_scale()
		if _sprite.sprite_frames.has_animation(&"walk_down"):
			_sprite.animation = &"walk_down"
			_sprite.frame = 0
	_sprite.stop()
	_update_status_label()


func _configure_sprite_scale() -> void:
	var frames: SpriteFrames = _sprite.sprite_frames
	if not frames.has_animation(&"walk_down"):
		return
	if frames.get_frame_count(&"walk_down") <= 0:
		return
	var texture: Texture2D = frames.get_frame_texture(&"walk_down", 0)
	if texture == null:
		return
	var sprite_scale: float = TARGET_SPRITE_HEIGHT / float(texture.get_height())
	_sprite.scale = Vector2.ONE * sprite_scale
	_sprite.offset = Vector2(0.0, -texture.get_height() * sprite_scale)

func _exit_tree() -> void:
	_release_target()

func _on_mouse_enter() -> void:
	show_tooltip = true

func _on_mouse_leave() -> void:
	show_tooltip = false

func _physics_process(delta: float) -> void:
	if SpeedController.game_speed == 0.0:
		_sprite.stop()
		return

	var scaled_delta: float = delta * SpeedController.game_speed
	var start_position: Vector2 = global_position

	match state:
		State.IDLE:
			_state_idle(scaled_delta)
		State.RESTOCK_SEEDS:
			_state_restock(scaled_delta)
		State.FIND_PLOT:
			_state_find_plot(scaled_delta)
		State.WALK_TO_PLOT:
			_state_walk_to_plot(scaled_delta)
		State.PLANTING:
			_state_planting(scaled_delta)
		State.HARVESTING:
			_state_harvesting(scaled_delta)
		State.DEPOSIT_WHEAT:
			_state_deposit(scaled_delta)
		State.RETURN_TO_DEPOSIT:
			_state_return_to_deposit(scaled_delta)
		State.WANDER:
			_state_wander(scaled_delta)
		State.LOADING_WAGON:
			_state_loading_wagon(scaled_delta)

	_update_walk_animation(global_position - start_position)
	_update_status_label()

func _state_idle(_delta: float) -> void:
	if _try_start_caravan_loading():
		return
	if policy < 0 or policy > 3:
		return
	if carried_seeds <= 0 and policy != 3:
		state = State.RESTOCK_SEEDS
		action_timer = 0.0
		return
	if carried_wheat >= MAX_CARRIED_WHEAT:
		state = State.DEPOSIT_WHEAT
		action_timer = 0.0
		return
	state = State.FIND_PLOT

func _state_restock(delta: float) -> void:
	var cabinet_pos: Vector2 = _get_seed_cabinet_center()
	if global_position.distance_to(cabinet_pos) > ARRIVE_DISTANCE:
		_move_toward(cabinet_pos, SPEED_NORMAL, delta)
		return

	action_timer += delta
	if action_timer >= ACTION_DURATION_SECONDS:
		carried_seeds = MAX_CARRIED_SEEDS
		EventBus.sfx_requested.emit("click")
		action_timer = 0.0
		state = State.FIND_PLOT

func _state_find_plot(_delta: float) -> void:
	if _try_start_caravan_loading():
		return
	# Jaga-jaga: kalau butuh restock/deposit, lakukan dulu sebelum cari plot.
	if carried_wheat >= MAX_CARRIED_WHEAT:
		state = State.DEPOSIT_WHEAT
		action_timer = 0.0
		return
	if carried_seeds <= 0 and policy != 3:
		state = State.RESTOCK_SEEDS
		action_timer = 0.0
		return

	_release_target()
	current_target_plot = _pick_target_plot()
	if current_target_plot == null:
		state = State.WANDER
		wander_timer = 0.0
		return
	state = State.WALK_TO_PLOT

func _state_walk_to_plot(delta: float) -> void:
	if not is_instance_valid(current_target_plot):
		current_target_plot = null
		state = State.FIND_PLOT
		return

	var target_state: Plot.State = current_target_plot.state
	var invalid: bool = false
	match policy:
		2:
			invalid = target_state != Plot.State.EMPTY
		3:
			invalid = target_state != Plot.State.READY
		_:
			invalid = target_state == Plot.State.LOCKED or target_state == Plot.State.GROWING

	if invalid:
		_release_target()
		state = State.FIND_PLOT
		return

	var target_pos: Vector2 = current_target_plot.get_center_global()
	if global_position.distance_to(target_pos) > ARRIVE_DISTANCE:
		_move_toward(target_pos, SPEED_NORMAL, delta)
		return

	if target_state == Plot.State.EMPTY and carried_seeds > 0:
		state = State.PLANTING
		action_timer = 0.0
	elif target_state == Plot.State.READY and carried_wheat < MAX_CARRIED_WHEAT:
		state = State.HARVESTING
		action_timer = 0.0
	else:
		_release_target()
		state = State.FIND_PLOT

func _state_planting(delta: float) -> void:
	if not is_instance_valid(current_target_plot):
		current_target_plot = null
		state = State.FIND_PLOT
		return

	action_timer += delta
	if action_timer < ACTION_DURATION_SECONDS:
		return

	if current_target_plot.state == Plot.State.EMPTY and carried_seeds > 0:
		current_target_plot.plant()
		carried_seeds -= 1
		EventBus.sfx_requested.emit("click")
	_release_target()
	action_timer = 0.0
	state = State.FIND_PLOT

func _state_harvesting(delta: float) -> void:
	if not is_instance_valid(current_target_plot):
		current_target_plot = null
		state = State.FIND_PLOT
		return

	action_timer += delta
	if action_timer < ACTION_DURATION_SECONDS:
		return

	if current_target_plot.state == Plot.State.READY and carried_wheat < MAX_CARRIED_WHEAT:
		current_target_plot.harvest()
		carried_wheat += 1
		EventBus.sfx_requested.emit("harvest")
		EventBus.particles_requested.emit(
			current_target_plot.get_center_global(), Color("#aed581"), 8)
	_release_target()
	action_timer = 0.0
	state = State.FIND_PLOT

func _state_deposit(delta: float) -> void:
	var wh_pos: Vector2 = _get_warehouse_center()
	if global_position.distance_to(wh_pos) > ARRIVE_DISTANCE:
		_move_toward(wh_pos, SPEED_NORMAL, delta)
		return

	action_timer += delta
	if action_timer >= ACTION_DURATION_SECONDS:
		if carried_wheat > 0:
			var amount: int = carried_wheat
			GameState.add_warehouse_wheat(amount)
			EventBus.sfx_requested.emit("click")
			EventBus.floating_text_requested.emit(
				wh_pos, "+%d" % amount, Color("#ffb74d"))
			EventBus.particles_requested.emit(wh_pos, Color("#ffd54f"), 6)
			carried_wheat = 0
		action_timer = 0.0
		state = State.FIND_PLOT

func _state_return_to_deposit(_delta: float) -> void:
	state = State.DEPOSIT_WHEAT
	action_timer = 0.0

func _state_wander(delta: float) -> void:
	if _try_start_caravan_loading():
		return
	if carried_wheat >= MAX_CARRIED_WHEAT:
		state = State.DEPOSIT_WHEAT
		action_timer = 0.0
		return
	if carried_seeds <= 0 and policy != 3:
		state = State.RESTOCK_SEEDS
		action_timer = 0.0
		return

	wander_timer -= delta
	if wander_timer <= 0.0:
		var wh_center: Vector2 = _get_warehouse_center()
		var angle: float = randf() * TAU
		var dist: float = randf_range(WANDER_MIN_DIST, WANDER_MAX_DIST)
		wander_target = wh_center + Vector2(cos(angle), sin(angle)) * dist
		wander_timer = 3.0 + randf() * 3.0

	if global_position.distance_to(wander_target) > 15.0:
		_move_toward(wander_target, SPEED_SLOW, delta)

	var target: Plot = _pick_target_plot()
	if target != null:
		current_target_plot = target
		state = State.WALK_TO_PLOT

func _state_loading_wagon(delta: float) -> void:
	var caravan: CaravanSystem = _get_caravan()
	if caravan == null or not caravan.is_loading:
		state = State.FIND_PLOT
		return
	if not caravan.loader_bot_ids.has(partner_id):
		state = State.FIND_PLOT
		return

	var wagon: Wagon = caravan.wagon_instance
	if wagon == null or not is_instance_valid(wagon):
		state = State.FIND_PLOT
		return

	# Tunggu wagon sampai di titik bongkar.
	if wagon.state == Wagon.State.ARRIVING:
		return
	if wagon.state != Wagon.State.WAITING:
		state = State.FIND_PLOT
		return

	var target_pos: Vector2 = wagon.global_position + Vector2(45.0, 25.0)
	var dist: float = global_position.distance_to(target_pos)

	if carried_wheat == 0:
		if GameState.warehouse_wheat > 0:
			# Ambil dari gudang
			var wh_pos: Vector2 = _get_warehouse_center()
			if global_position.distance_to(wh_pos) > ARRIVE_DISTANCE:
				_move_toward(wh_pos, SPEED_NORMAL, delta)
			else:
				action_timer += delta
				if action_timer >= ACTION_DURATION_SECONDS:
					var take: int = mini(MAX_CARRIED_WHEAT, GameState.warehouse_wheat)
					GameState.add_warehouse_wheat(-take)
					carried_wheat = take
					action_timer = 0.0
		else:
			# Gudang kosong
			caravan.check_wagon_completion()
			state = State.FIND_PLOT
	else:
		# Bawa padi ke kereta
		if dist > ARRIVE_DISTANCE:
			_move_toward(target_pos, SPEED_NORMAL, delta)
		else:
			action_timer += delta
			if action_timer >= ACTION_DURATION_SECONDS:
				caravan.bot_deposit_wheat(partner_id, carried_wheat)
				carried_wheat = 0
				action_timer = 0.0
				caravan.check_wagon_completion()


func _pick_target_plot() -> Plot:
	var world_node: Node2D = _get_world()
	if world_node == null:
		return null
	var plot_grid: Node = world_node.get_node_or_null("PlotContainer")
	if plot_grid == null:
		return null

	var allow_empty: bool = policy != 3 and carried_seeds > 0
	var allow_ready: bool = policy != 2 and carried_wheat < MAX_CARRIED_WHEAT

	var best_ready: Plot = null
	var best_ready_dist: float = INF
	var best_empty: Plot = null
	var best_empty_dist: float = INF

	for plot in plot_grid.plots:
		if plot.reserved_by != -1 and plot.reserved_by != partner_id:
			continue
		var dist: float = global_position.distance_to(plot.get_center_global())
		if plot.state == Plot.State.READY:
			if allow_ready and dist < best_ready_dist:
				best_ready_dist = dist
				best_ready = plot
		elif plot.state == Plot.State.EMPTY:
			if allow_empty and dist < best_empty_dist:
				best_empty_dist = dist
				best_empty = plot

	var chosen: Plot = null
	match policy:
		0:  # Harvest First → READY, fallback EMPTY
			chosen = best_ready if best_ready != null else best_empty
		1:  # Plant First → EMPTY, fallback READY
			chosen = best_empty if best_empty != null else best_ready
		2:  # Plant Only
			chosen = best_empty
		3:  # Harvest Only
			chosen = best_ready

	if chosen != null:
		chosen.reserved_by = partner_id
	return chosen

func _release_target() -> void:
	if is_instance_valid(current_target_plot):
		if current_target_plot.reserved_by == partner_id:
			current_target_plot.reserved_by = -1
	current_target_plot = null

func _update_walk_animation(movement: Vector2) -> void:
	if _sprite.sprite_frames == null:
		return
	if movement.length_squared() < 0.01:
		_play_idle_animation()
		return

	var anim: StringName
	if absf(movement.x) >= absf(movement.y):
		anim = &"walk_right" if movement.x > 0.0 else &"walk_left"
	else:
		anim = &"walk_down" if movement.y > 0.0 else &"walk_up"

	if not _sprite.sprite_frames.has_animation(anim):
		anim = _first_walk_animation()
		if anim == &"":
			_play_idle_animation()
			return

	if _sprite.animation != anim or not _sprite.is_playing():
		_sprite.play(anim)
	_sprite.speed_scale = SpeedController.game_speed


func _play_idle_animation() -> void:
	if _sprite.sprite_frames.has_animation(&"idle"):
		if _sprite.animation != &"idle" or not _sprite.is_playing():
			_sprite.play(&"idle")
		_sprite.speed_scale = SpeedController.game_speed
	else:
		_sprite.stop()


func _first_walk_animation() -> StringName:
	for candidate in FALLBACK_WALK_ANIMS:
		if _sprite.sprite_frames.has_animation(candidate):
			return candidate
	return &""


func _move_toward(target: Vector2, speed: float, delta: float) -> void:
	var dir: Vector2 = target - global_position
	if dir.length_squared() < 0.0001:
		return
	global_position += dir.normalized() * speed * 60.0 * delta

func _try_start_caravan_loading() -> bool:
	var caravan: CaravanSystem = _get_caravan()
	if caravan == null or not caravan.is_loading:
		return false
	if not caravan.loader_bot_ids.has(partner_id):
		return false

	_release_target()
	state = State.LOADING_WAGON
	action_timer = 0.0
	return true


func _get_caravan() -> CaravanSystem:
	var cs: Node = get_tree().current_scene
	if cs == null:
		return null
	return cs.get_node_or_null("CaravanSystem") as CaravanSystem


func _get_world() -> Node2D:
	var cs: Node = get_tree().current_scene
	if cs != null:
		var from_scene := cs.get_node_or_null("World") as Node2D
		if from_scene != null:
			return from_scene
	# Fallback: Partner → Partners → World
	var container := get_parent()
	if container != null:
		var grand := container.get_parent()
		if grand is Node2D:
			return grand as Node2D
	return null

func _get_warehouse_center() -> Vector2:
	var world_node: Node2D = _get_world()
	if world_node == null:
		return Vector2.ZERO
	var wh: Warehouse = world_node.get_node_or_null("Buildings/Warehouse") as Warehouse
	if wh == null:
		return Vector2.ZERO
	return wh.get_center()

func _get_seed_cabinet_center() -> Vector2:
	var world_node: Node2D = _get_world()
	if world_node == null:
		return Vector2.ZERO
	var sc: SeedCabinet = world_node.get_node_or_null("Buildings/SeedCabinet") as SeedCabinet
	if sc == null:
		return Vector2.ZERO
	return sc.get_center()

func _update_status_label() -> void:
	var text: String = ""
	match state:
		State.IDLE: text = "Idle"
		State.RESTOCK_SEEDS: text = "Restocking Seeds"
		State.FIND_PLOT: text = "Looking..."
		State.WALK_TO_PLOT: text = "Walking"
		State.PLANTING: text = "Planting"
		State.HARVESTING: text = "Harvesting"
		State.DEPOSIT_WHEAT: text = "Depositing"
		State.RETURN_TO_DEPOSIT: text = "Returning"
		State.WANDER: text = "Patrolling"
		State.LOADING_WAGON: text = "Loading Wagon"
		_: text = "Idle"
	status_label.text = text

func set_policy(new_policy: int) -> void:
	_release_target()
	policy = clampi(new_policy, 0, 3)
	state = State.IDLE
	action_timer = 0.0
