extends Node
## Central signal hub. Semua sistem komunikasi lewat sini.
## TIDAK menyimpan state. Hanya relay event.

# --- Economy ---
signal money_changed(new_amount: int, delta: int)
signal inventory_changed(wheat: int, seeds: int)
signal warehouse_changed(wheat: int, delta: int)
signal partner_count_changed(new_count: int)

# --- Time ---
signal date_changed(date_string: String, total_days: int)
signal speed_changed(new_speed: float)

# --- War ---
signal war_power_changed(power_a: float, power_b: float)
signal war_score_changed(score_a: int, score_b: int)
signal battle_started(round_number: int, power_a: float, power_b: float)
signal battle_ended(round_number: int, winner: String, score_a: int, score_b: int)
signal clash_occurred(log_text: String, color_tag: String)

# --- Guerilla ---
signal guerilla_activated(boost_percent: int)
signal guerilla_deactivated()

# --- Requisition / Tasks ---
signal task_generated(task_data: Dictionary)
signal task_completed(task_data: Dictionary, power_gained: int)
signal task_expired(task_data: Dictionary)

# --- Caravan / Tax ---
signal wagon_state_changed(new_state: String)
signal wagon_cargo_changed(cargo_amount: int, tax_demand: int)
signal caravan_dispatched(revenue: int, tax_paid: int)
signal caravan_deficit(deficit: int, power_penalty: int, gold_penalty: int)

# --- Sabotage ---
signal sabotage_ready(cost_gold: int, cost_wheat: int)
signal sabotage_executed(success: bool, power_drained: int, cooldown_seconds: int)

# --- Military ---
signal military_recruited(unit_type: String, count: int, total_power: int)
signal reinforcement_arrived()

# --- Audio ---
signal sfx_requested(sfx_name: String)

# --- Log ---
signal log_append(text: String, color_tag: String)

# --- FX ---
signal floating_text_requested(world_position: Vector2, text: String, color: Color)
signal particles_requested(world_position: Vector2, color: Color, count: int)

# --- Game Flow ---
signal game_over(is_player_win: bool, summary: Dictionary)
signal game_paused(is_paused: bool)

# --- Save / Meta ---
signal save_loaded()
signal achievement_unlocked(achievement_id: String)
