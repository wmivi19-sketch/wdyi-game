extends "res://scripts/abilities/AbilityComponent.gd"
## Reset aerial charges on landing and consume one on an airborne jump press.
var remaining := 0

func tick(player, _delta: float) -> void:
    if player.is_grounded():
        remaining = int(params["air_jumps"])

func apply_motion(player, input: Dictionary) -> bool:
    if input["jump"] and not player.is_grounded() and remaining > 0:
        remaining -= 1
        player.velocity.y = float(params["jump_force"])
        return true
    return false

