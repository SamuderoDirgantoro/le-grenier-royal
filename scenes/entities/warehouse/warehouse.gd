class_name Warehouse
extends StaticBody2D

const SIZE: Vector2 = Vector2(180, 150)
const INTERACT_RADIUS: float = 110.0
## Node berada di titik kaki bangunan (bottom-center). Offset ini menjaga
## pusat interaksi tetap di posisi lama (tengah gedung).
const CENTER_OFFSET: Vector2 = Vector2(0.0, -75.0)

@onready var interaction_area: Area2D = $InteractionArea

func get_center() -> Vector2:
    return global_position + CENTER_OFFSET

func is_player_in_range(player_pos: Vector2) -> bool:
    return player_pos.distance_to(get_center()) < INTERACT_RADIUS
