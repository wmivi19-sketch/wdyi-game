extends "res://scripts/abilities/AbilityComponent.gd"
## Once per airborne sequence, lock facing and replace velocity for a short burst.
var remaining := 0.0
var cooldown := 0.0
var direction := 1.0
var used_in_air := false

func priority() -> int:
    return 100

func tick(player, delta: float) -> void:
    remaining = maxf(remaining - delta, 0.0)
    cooldown = maxf(cooldown - delta, 0.0)
    if player.is_grounded() and remaining == 0.0:
        used_in_air = false

func apply_motion(player, input: Dictionary) -> bool:
    if input["dash"] and remaining == 0.0 and cooldown == 0.0 and not used_in_air:
        remaining = float(params["duration"])
        cooldown = float(params["cooldown"])
        direction = player.facing
        used_in_air = true
    if remaining <= 0.0:
        return false
    player.velocity = Vector2(direction * float(params["dash_speed"]), 0)
    return true

