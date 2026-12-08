extends RefCounted
## Components receive the player, frame delta and current input snapshot.
var params: Dictionary

## Update internal timers even while another component owns motion.
func tick(_player, _delta: float) -> void:
    pass

## Return true to own this frame's velocity. Higher priority runs first.
func apply_motion(_player, _input: Dictionary) -> bool:
    return false

func priority() -> int:
    return 0

