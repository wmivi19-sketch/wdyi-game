extends Camera3D

const FOLLOW_RATE := 6.0
const FOLLOW_WEIGHT := 0.7
const MIN_OFFSET := Vector3(-12.0, 0.0, -7.5)
const MAX_OFFSET := Vector3(12.0, 0.0, 8.0)

@export var follow_target: Node3D

@onready var _home_position := position
var _player_start: Vector3


func _ready() -> void:
	if follow_target == null:
		set_process(false)
		return
	_player_start = follow_target.position


func _process(delta: float) -> void:
	# Follow along the nave while keeping the angle and jump framing steady.
	var offset := (follow_target.position - _player_start) * FOLLOW_WEIGHT
	var destination := _home_position + offset.clamp(MIN_OFFSET, MAX_OFFSET)
	position = position.lerp(destination, 1.0 - exp(-FOLLOW_RATE * delta))
