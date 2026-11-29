extends Node3D

signal entry_requested

const DOOR_SHADER := preload("res://shaders/corridor_door.gdshader")
enum State { CLOSED, OPENING, OPEN }
var state := State.CLOSED
@onready var portal: Sprite3D = $CarvedPortalAndDoubleDoor


func interact(visitor: Vector3) -> bool:
	var local := to_local(visitor)
	if absf(local.x) > 1.35 or local.z < 0.0 or local.z > 3.2:
		return false
	if state == State.OPEN:
		entry_requested.emit()
	elif state == State.CLOSED:
		_open()
	return true


func _open() -> void:
	state = State.OPENING
	var material := ShaderMaterial.new()
	material.shader = DOOR_SHADER
	material.set_shader_parameter("artwork", portal.texture)
	portal.material_override = material
	var swing := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for side: int in [-1, 1]:
		var hinge := Node3D.new()
		add_child(hinge)
		# The jamb is 71 pixels off centre in the 320-pixel reference.
		hinge.position.x = side * 71.0 / 320.0 * portal.texture.get_width() * portal.pixel_size
		var leaf := portal.duplicate() as Sprite3D
		hinge.add_child(leaf)
		leaf.position += Vector3(-hinge.position.x, 0.0, 0.004)
		var leaf_material := material.duplicate() as ShaderMaterial
		leaf_material.set_shader_parameter("part", side)
		leaf.material_override = leaf_material
		swing.tween_property(hinge, "rotation:y", side * deg_to_rad(78.0), 0.9)
	await swing.finished
	state = State.OPEN
	entry_requested.emit()
