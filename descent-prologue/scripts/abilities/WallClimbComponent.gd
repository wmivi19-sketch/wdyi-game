extends "res://scripts/abilities/AbilityComponent.gd"
## Probe beside the player's lower edge so they can climb past a wall's lip.
const Constants = preload("res://scripts/utils/Constants.gd")

func priority() -> int:
    return 50

func apply_motion(player, input: Dictionary) -> bool:
    if input["x"] == 0.0 or input["y"] == 0.0 or input["jump"]:
        return false
    var from: Vector2 = player.global_position + Vector2(0, player.body_half_height())
    var reach: float = player.body_half_width() + float(params["wall_probe"])
    var query := PhysicsRayQueryParameters2D.create(
        from, from + Vector2(input["x"] * reach, 0), Constants.WALL
    )
    if player.get_world_2d().direct_space_state.intersect_ray(query).is_empty():
        return false
    var speed: float = params["climb_speed"] if input["y"] < 0.0 else params["descent_speed"]
    player.velocity.y = input["y"] * speed
    return true

