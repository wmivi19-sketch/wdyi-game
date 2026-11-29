extends Camera3D

const LOOK_SENSITIVITY := 0.003


static func mouse_look(event: InputEvent, yaw: Node3D, pitch: Node3D) -> bool:
	if not event is InputEventMouseMotion or not (event.button_mask & MOUSE_BUTTON_MASK_RIGHT):
		return false
	yaw.rotation.y -= event.screen_relative.x * LOOK_SENSITIVITY
	pitch.rotation.x = clampf(pitch.rotation.x - event.screen_relative.y * LOOK_SENSITIVITY, -1.35, 1.35)
	return true


func _unhandled_input(event: InputEvent) -> void:
	if mouse_look(event, self, self):
		get_viewport().set_input_as_handled()
