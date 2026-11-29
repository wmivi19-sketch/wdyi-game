extends CharacterBody3D

const WALK_SPEED := 3.0
const FIRST_PERSON := preload("res://scripts/first_person_camera.gd")
var input_blocked := false
@onready var eyes: RemoteTransform3D = $Eyes


func _unhandled_input(event: InputEvent) -> void:
	if not input_blocked and FIRST_PERSON.mouse_look(event, self, eyes):
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	var motion := Vector3.ZERO
	if not input_blocked:
		motion.x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		motion.z = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	var walk := global_basis * motion.normalized() * WALK_SPEED
	velocity.x = walk.x
	velocity.z = walk.z
	velocity.y -= get_gravity().length() * delta
	move_and_slide()
