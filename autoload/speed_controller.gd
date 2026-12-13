extends Node
## Global game speed multiplier. JANGAN pakai Engine.time_scale!

var game_speed: float = 1.0

func set_speed(new_speed: float) -> void:
    var allowed = [0.0, 1.0, 2.0, 5.0, 10.0]
    if not new_speed in allowed:
        push_warning("Invalid speed: %s. Allowed: %s" % [new_speed, allowed])
        return
    game_speed = new_speed
    EventBus.speed_changed.emit(game_speed)
