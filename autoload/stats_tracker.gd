extends Node
## Tracking statistik untuk game over modal.

var total_game_seconds: int = 0
var total_military_donated: int = 0
var total_wheat_sold: int = 0
var total_money_earned: int = 1000

var total_deployed_a: int = 0
var total_deployed_b: int = 0
var total_loss_a: int = 0
var total_loss_b: int = 0

var stats_crit_kita: Dictionary = {"minor": 0, "telak": 0, "great": 0, "keajaiban": 0, "katastropik": 0}
var stats_crit_musuh: Dictionary = {"minor": 0, "telak": 0, "great": 0, "keajaiban": 0, "katastropik": 0}

var most_outnumbered_victory: Dictionary = {}
var worst_fatal_event: Dictionary = {}
var max_military_per_day: Dictionary = {"day": 1, "count": 0}
var current_day_military: int = 0
var max_wheat_per_day: Dictionary = {"day": 1, "count": 0}
var current_day_wheat: int = 0
var current_tracking_day: int = 1


func track_daily_reset(new_day: int) -> void:
	if new_day > current_tracking_day:
		_record_current_day_peak()
		current_day_military = 0
		current_day_wheat = 0
		current_tracking_day = new_day


## Dipanggil saat campaign berakhir agar rekor hari terakhir tetap tercatat.
func finalize_daily_records() -> void:
	_record_current_day_peak()


func _record_current_day_peak() -> void:
	if current_day_military > int(max_military_per_day.count):
		max_military_per_day = {"day": current_tracking_day, "count": current_day_military}
	if current_day_wheat > int(max_wheat_per_day.count):
		max_wheat_per_day = {"day": current_tracking_day, "count": current_day_wheat}


func track_fatal_event(side: String, name: String, time_sec: int) -> void:
	# Hitung "hari" berdasarkan total detik (1 hari = 1 detik game).
	var day := int(time_sec)
	worst_fatal_event = {"side": side, "name": name, "time_sec": time_sec, "day": day}


func reset_all() -> void:
	total_game_seconds = 0
	total_military_donated = 0
	total_wheat_sold = 0
	total_money_earned = 1000
	total_deployed_a = 0
	total_deployed_b = 0
	total_loss_a = 0
	total_loss_b = 0
	stats_crit_kita = {"minor": 0, "telak": 0, "great": 0, "keajaiban": 0, "katastropik": 0}
	stats_crit_musuh = {"minor": 0, "telak": 0, "great": 0, "keajaiban": 0, "katastropik": 0}
	most_outnumbered_victory = {}
	worst_fatal_event = {}
	max_military_per_day = {"day": 1, "count": 0}
	current_day_military = 0
	max_wheat_per_day = {"day": 1, "count": 0}
	current_day_wheat = 0
	current_tracking_day = 1
