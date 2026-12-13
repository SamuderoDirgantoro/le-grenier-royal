extends Node
## War simulation: countdown, clash, dan pergantian wave.

var power_a: float = 0.0  # Irlin (player)
var power_b: float = 0.0  # Carim Magna (enemy)
var score_a: int = 0
var score_b: int = 0
var battle_number: int = 0

var guerilla_active: bool = false
var guerilla_boost_percent: int = 0

var war_countdown_frames: float = 480.0
var battle_is_over: bool = false
var campaign_over: bool = false

# Countdown reset wave (detik ter-scale oleh game speed)
var _reset_countdown: float = 0.0

# Kekuatan awal wave, dipakai untuk rekor "most outnumbered victory".
var _wave_start_power_a: float = 0.0
var _wave_start_power_b: float = 0.0

# Statistik kritikal (sementara di sini, bisa dipindah ke StatsTracker nanti)
var stats_crit_kita: Dictionary = {"minor": 0, "telak": 0, "great": 0, "keajaiban": 0, "katastropik": 0}
var stats_crit_musuh: Dictionary = {"minor": 0, "telak": 0, "great": 0, "keajaiban": 0, "katastropik": 0}

func _ready() -> void:
	reset_wave(true)

func _process(delta: float) -> void:
	if campaign_over:
		return
	if SpeedController.game_speed == 0.0:
		return

	var scaled_delta: float = delta * SpeedController.game_speed

	if battle_is_over:
		_reset_countdown -= scaled_delta
		if _reset_countdown <= 0.0:
			reset_wave(false)
		return

	war_countdown_frames -= delta * 60.0 * SpeedController.game_speed
	if war_countdown_frames <= 0.0:
		simulate_war_clash()
		war_countdown_frames = 480.0

func update_war_ui() -> void:
	EventBus.war_power_changed.emit(power_a, power_b)
	EventBus.war_score_changed.emit(score_a, score_b)

func add_power_a(amount: float) -> void:
	power_a += amount
	StatsTracker.total_deployed_a += int(amount)  # update stat
	update_war_ui()

func add_power_b(amount: float) -> void:
	power_b += amount
	StatsTracker.total_deployed_b += int(amount)
	update_war_ui()

func simulate_war_clash() -> void:
	if battle_is_over or campaign_over:
		return
	if power_a <= 0.0 or power_b <= 0.0:
		_end_battle()
		return

	# Cek status Guerilla (sebelum kalkulasi RNG)
	var is_underdog := (score_b - score_a) >= 3
	if is_underdog:
		if not guerilla_active:
			guerilla_active = true
			guerilla_boost_percent = randi_range(5, 15)
			EventBus.guerilla_activated.emit(guerilla_boost_percent)
			EventBus.log_append.emit(
				"GUERILLA WARFARE ENGAGED: Forest ambushes locked at +%d%% enemy casualty efficiency!" % guerilla_boost_percent,
				"laststand")
	else:
		if guerilla_active:
			guerilla_active = false
			guerilla_boost_percent = 0
			EventBus.guerilla_deactivated.emit()

	var main_roll := randf() * 100.0
	var mult_a := 1.0
	var mult_b := 1.0
	var event_prefix := "CLASH: "
	var log_type := ""

	if main_roll < 15.0:
		var crit: Dictionary = _roll_crit_severity()
		mult_a = crit.mult
		event_prefix = "[IRLIN: %s (x%.1f)] " % [crit.name, crit.mult]
		log_type = "crit_a"
		_add_crit_stat(true, crit.tier)
		if crit.tier == 5:
			StatsTracker.track_fatal_event("IRLIN", crit.name, StatsTracker.total_game_seconds)
	elif main_roll < 30.0:
		var crit: Dictionary = _roll_crit_severity()
		mult_b = crit.mult
		event_prefix = "[CARIM MAGNA: %s (x%.1f)] " % [crit.name, crit.mult]
		log_type = "crit_b"
		_add_crit_stat(false, crit.tier)
		if crit.tier == 5:
			StatsTracker.track_fatal_event(
				"CARIM MAGNA", crit.name, StatsTracker.total_game_seconds)

	# Skor pertempuran
	var score_roll_a := (randf() * 0.4 + 0.8) * mult_a
	var score_roll_b := (randf() * 0.4 + 0.8) * mult_b

	# Kalkulasi kerugian
	var base_loss := 15.0
	var loss_a := int(base_loss + (power_a * 0.02) + (power_b * score_roll_b * 0.005))
	var loss_b := int(base_loss + (power_b * 0.02) + (power_a * score_roll_a * 0.005))

	# Multiplier crit mengurangi power musuh lebih banyak
	if mult_a > 2.0:
		loss_b = int(loss_b * (mult_a * 0.5))
	if mult_b > 2.0:
		loss_a = int(loss_a * (mult_b * 0.5))

	# Last stand (jika power < 500)
	if power_a < 500.0 or power_b < 500.0:
		loss_a = int(loss_a * 1.8)
		loss_b = int(loss_b * 1.8)
		event_prefix = "LAST STAND! " + event_prefix
		if log_type == "":
			log_type = "laststand"

	# Efek Guerilla: defensif untuk Irlin, ofensif ke Carim Magna.
	if guerilla_active:
		var extra_loss_b := int(loss_b * (guerilla_boost_percent / 100.0))
		loss_b += extra_loss_b
		loss_a = int(loss_a * 0.85)
		event_prefix = "[GUERILLA +%d%%] " % guerilla_boost_percent + event_prefix

	# Apply losses
	power_a = maxf(0.0, power_a - loss_a)
	power_b = maxf(0.0, power_b - loss_b)
	StatsTracker.total_loss_a += loss_a
	StatsTracker.total_loss_b += loss_b

	var log_msg := ""
	if score_roll_a > score_roll_b:
		log_msg = "%sIrlin pushes forward! Casualties: -%d vs -%d" % [event_prefix, loss_a, loss_b]
	else:
		log_msg = "%sCarim Magna pushes forward! Casualties: -%d vs -%d" % [event_prefix, loss_a, loss_b]

	EventBus.log_append.emit(log_msg, log_type)
	EventBus.clash_occurred.emit(log_msg, log_type)
	update_war_ui()

	if power_a <= 0.0 or power_b <= 0.0:
		_end_battle()

func _end_battle() -> void:
	if battle_is_over:
		return

	battle_is_over = true
	battle_number += 1
	var winner := "IRLIN" if power_a > power_b else "CARIM MAGNA"
	if power_a > power_b:
		score_a += 1
		_track_most_outnumbered_victory()
	else:
		score_b += 1

	EventBus.battle_ended.emit(battle_number, winner, score_a, score_b)
	EventBus.log_append.emit(
		"BATTLE WAVE #%d CONCLUDED. WINNER: %s" % [battle_number, winner], "laststand")
	update_war_ui()

	if score_a >= 10 or score_b >= 10:
		_trigger_game_over(score_a >= 10)
		return

	# Reset wave 3 detik (ter-scale oleh SpeedController)
	_reset_countdown = 3.0


func _track_most_outnumbered_victory() -> void:
	if _wave_start_power_a <= 0.0 or _wave_start_power_b <= _wave_start_power_a:
		return

	var us := int(_wave_start_power_a)
	var enemy := int(_wave_start_power_b)
	# Rasio, bukan selisih, agar last stand 100 vs 1500 tetap tercatat
	# sebagai pertempuran yang lebih outnumbered daripada 2000 vs 5000.
	var ratio := float(enemy) / float(us)
	var previous_ratio := 0.0
	var previous: Dictionary = StatsTracker.most_outnumbered_victory
	if not previous.is_empty():
		var previous_us := maxi(1, int(previous.get("us", 0)))
		previous_ratio = float(int(previous.get("enemy", 0))) / float(previous_us)
	if previous.is_empty() or ratio > previous_ratio:
		StatsTracker.most_outnumbered_victory = {
			"us": us,
			"enemy": enemy,
			"battle_num": battle_number,
		}


func _trigger_game_over(is_player_win: bool) -> void:
	campaign_over = true
	_reset_countdown = 0.0
	StatsTracker.finalize_daily_records()

	var summary := {
		"is_win": is_player_win,
		"score_a": score_a,
		"score_b": score_b,
		"date_string": DateUtils.format_date(StatsTracker.total_game_seconds),
		"total_deployed_a": StatsTracker.total_deployed_a,
		"total_deployed_b": StatsTracker.total_deployed_b,
		"total_loss_a": StatsTracker.total_loss_a,
		"total_loss_b": StatsTracker.total_loss_b,
		"militia_donated": StatsTracker.total_military_donated,
		"wheat_sold": StatsTracker.total_wheat_sold,
		"money_earned": StatsTracker.total_money_earned,
		"crit_kita": stats_crit_kita.duplicate(),
		"crit_musuh": stats_crit_musuh.duplicate(),
	}
	EventBus.game_over.emit(is_player_win, summary)


## Reset seluruh state campaign tanpa Save/Load. Dipanggil sebelum reload scene.
func reset_campaign() -> void:
	score_a = 0
	score_b = 0
	battle_number = 0
	battle_is_over = false
	campaign_over = false
	guerilla_active = false
	guerilla_boost_percent = 0
	_reset_countdown = 0.0
	war_countdown_frames = 480.0
	stats_crit_kita = {"minor": 0, "telak": 0, "great": 0, "keajaiban": 0, "katastropik": 0}
	stats_crit_musuh = {"minor": 0, "telak": 0, "great": 0, "keajaiban": 0, "katastropik": 0}
	reset_wave(true)

func reset_wave(is_first_time: bool) -> void:
	power_a = float(randi_range(2000, 5000))
	power_b = float(randi_range(2000, 5000))
	_wave_start_power_a = power_a
	_wave_start_power_b = power_b
	StatsTracker.total_deployed_a += int(power_a)
	StatsTracker.total_deployed_b += int(power_b)
	battle_is_over = false
	war_countdown_frames = 480.0
	_reset_countdown = 0.0

	if not is_first_time:
		EventBus.log_append.emit(
			"NEW WAVE COMMENCED: Irlin %d vs Carim %d." % [power_a, power_b], "laststand")

	update_war_ui()
	EventBus.battle_started.emit(battle_number, power_a, power_b)

func _roll_crit_severity() -> Dictionary:
	var sub_roll := randf() * 100.0
	if sub_roll < 50.0:
		return {"mult": randf_range(1.2, 1.7), "name": "MINOR TACTIC", "tier": 1}
	elif sub_roll < 75.0:
		return {"mult": randf_range(1.8, 2.5), "name": "DECISIVE STRIKE", "tier": 2}
	elif sub_roll < 90.0:
		return {"mult": randf_range(2.6, 4.0), "name": "AMBUSH", "tier": 3}
	elif sub_roll < 96.0:
		return {"mult": randf_range(4.1, 7.0), "name": "MIRACLE", "tier": 4}
	else:
		return {"mult": randf_range(8.0, 12.0), "name": "CATASTROPHE", "tier": 5}

func _add_crit_stat(is_kita: bool, tier: int) -> void:
	var dict: Dictionary = stats_crit_kita if is_kita else stats_crit_musuh
	match tier:
		1: dict["minor"] += 1
		2: dict["telak"] += 1
		3: dict["great"] += 1
		4: dict["keajaiban"] += 1
		5: dict["katastropik"] += 1
