extends "res://scripts/first_person_camera.gd"
## Runtime inspection controls. The saved camera is also the reference composition.

@export var pan_speed := 7.0
@export var corridor_walk := false
@export var walk_bounds := Vector4(-3.45, 3.45, -18.0, 3.8)
var _home_transform: Transform3D
var _home_size: float
var _home_fov: float


func _ready() -> void:
	_home_transform = transform
	_home_size = size
	_home_fov = fov


func _unhandled_input(event: InputEvent) -> void:
	if corridor_walk:
		super(event)
	if corridor_walk and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F:
		var door := get_node("../Architecture/GreatDoor")
		if door.interact(global_position):
			get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			size = clampf(size * 0.90, 7.0, 34.0)
			fov = clampf(fov * 0.92, 20.0, maxf(_home_fov, 65.0))
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			size = clampf(size * 1.10, 7.0, 34.0)
			fov = clampf(fov * 1.08, 20.0, maxf(_home_fov, 65.0))
	if not corridor_walk and event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		var pixels_to_world := size / float(get_viewport().get_visible_rect().size.y)
		position -= (global_basis.x * event.relative.x - global_basis.y * event.relative.y) * pixels_to_world
	if event is InputEventKey and event.pressed and event.keycode == KEY_HOME:
		transform = _home_transform
		size = _home_size
		fov = _home_fov


func _process(delta: float) -> void:
	var movement := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		movement.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		movement.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		movement.y += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		movement.y -= 1.0
	if corridor_walk:
		var forward := -global_basis.z
		forward.y = 0.0
		forward = forward.normalized()
		var walk := global_basis.x * movement.x + forward * movement.y
		position += walk.limit_length(1.0) * delta * pan_speed
		position.x = clampf(position.x, walk_bounds.x, walk_bounds.y)
		position.z = clampf(position.z, walk_bounds.z, walk_bounds.w)
	else:
		position += (global_basis.x * movement.x + global_basis.y * movement.y) * delta * pan_speed * size / 19.0
