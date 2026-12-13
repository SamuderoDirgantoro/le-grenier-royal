class_name SeedCabinet
extends StaticBody2D

const SIZE: Vector2 = Vector2(80, 90)
const INTERACT_RADIUS: float = 70.0
## Node berada di titik kaki bangunan (bottom-center).
const CENTER_OFFSET: Vector2 = Vector2(0.0, -45.0)

func get_center() -> Vector2:
    return global_position + CENTER_OFFSET

func is_player_in_range(player_pos: Vector2) -> bool:
    return player_pos.distance_to(get_center()) < INTERACT_RADIUS
