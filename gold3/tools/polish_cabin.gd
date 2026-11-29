extends SceneTree
## Persist ordinary editable nodes and reuse the existing art.

const CABIN := "res://worlds/cabin/scenes/attic.tscn"
const ELEMENT := preload("res://worlds/cabin/scripts/scene_element.gd")
const SHADOW := preload("res://worlds/cabin/shaders/contact_shadow.gdshader")
const WINDOW := preload("res://worlds/cabin/shaders/window_light.gdshader")
var room: Node3D

func _initialize() -> void:
	_run.call_deferred()

func put(node: Node, label: String, parent: Node) -> void:
	node.name = label
	parent.add_child(node)
	node.owner = room

func plane(label: String, position: Vector3, size: Vector2, material: Material, parent: Node) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = position
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	put(node, label, parent)
	return node

func shadow(label: String, position: Vector3, size: Vector2, strength: float, parent: Node) -> void:
	var material := ShaderMaterial.new()
	material.shader = SHADOW
	material.set_shader_parameter("strength", strength)
	plane(label, position, size, material, parent)

func beam(label: String, top: Vector3, bottom: Vector3, across: Vector3, parent: Node) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([top - across * 0.35, top + across * 0.35, bottom - across, bottom + across])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 1, 3, 2])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = WINDOW
	material.set_shader_parameter("beam", true)
	material.set_shader_parameter("strength", 0.055)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	put(node, label, parent)

func polish() -> void:
	if room.has_meta("cabin_polish_v2"):
		return
	room.set_meta("cabin_polish_v2", true)
	for label in ["Pillow", "LinenTop"]:
		room.get_node("Bed/" + label).material_override.set_shader_parameter("tint", Color(0.72, 0.73, 0.73))
	room.get_node("Lighting/FireGlow").light_energy = 0.85
	room.get_node("Lighting/FireGlow").light_color = Color(1.0, 0.58, 0.28)
	room.get_node("Lighting/FireGlow").omni_range = 3.4
	room.get_node("Lighting/CoolLeftWindow").light_energy = 1.1
	room.get_node("Lighting/CoolRightWindow").light_energy = 0.95
	room.get_node("Lighting/OilLampGlow").light_energy = 0.6
	room.get_node("SkyEnvironment").environment.ambient_light_energy = 0.54
	room.get_node("SkyEnvironment").environment.ambient_light_color = Color(0.69, 0.73, 0.83)
	room.get_node("Hearth/Fire").modulate = Color(1, 0.93, 0.85, 0.88)
	var camera := room.get_node("Camera3D") as Camera3D
	camera.size = 6.5
	camera.position += camera.basis.y * 0.18
	var contacts := Node3D.new()
	put(contacts, "ContactShadows", room)
	shadow("Bed", Vector3(1.2, 0.043, -0.15), Vector2(3.3, 4.7), 0.38, contacts)
	shadow("Desk", Vector3(-4.4, 0.026, -3.25), Vector2(2.9, 3.3), 0.38, contacts)
	shadow("Crates", Vector3(-4.45, 0.026, 2.8), Vector2(3.3, 3.1), 0.36, contacts)
	shadow("Bookcase", Vector3(-1.35, 0.027, -4.25), Vector2(3.2, 1.5), 0.33, contacts)
	shadow("BedsideStool", Vector3(3.0, 0.044, -2.0), Vector2(1.0, 0.85), 0.26, contacts)
	shadow("Hearth", Vector3(4.6, 0.041, -3.75), Vector2(2.9, 1.7), 0.29, contacts)
	shadow("Cauldron", Vector3(4.4, 0.043, -1.2), Vector2(1.35, 1.2), 0.24, contacts)
	shadow("FrontPlant", Vector3(-5, 0.027, 5), Vector2(1.3, 1.1), 0.32, contacts)
	var daylight := Node3D.new()
	put(daylight, "WindowDaylight", room)
	for old in room.get_node("Windows").get_children():
		if str(old.name).begins_with("WindowLightPatch") or old.name in ["LeftShaft", "RightShaft"]:
			old.hide()
	var projection := ShaderMaterial.new()
	projection.shader = WINDOW
	projection.set_shader_parameter("strength", 0.28)
	var left := plane("LeftWindowPanes", Vector3(-3.4, 0.038, 0.1), Vector2(1.8, 2.8), projection, daylight)
	left.rotation.y = -0.35
	var right := plane("RightWindowPanes", Vector3(2.3, 0.039, -2.3), Vector2(2.1, 2.5), projection, daylight)
	right.rotation.y = -0.35
	beam("LeftWindowShaft", Vector3(-5.65, 3.0, -1.45), Vector3(-3.4, 0.08, 0.1), Vector3(0, 0, 1.1), daylight)
	beam("RightWindowShaft", Vector3(1.3, 3.0, -4.58), Vector3(2.3, 0.08, -2.3), Vector3(0.95, 0, 0), daylight)
	var finish := CanvasLayer.new()
	finish.layer = 4
	put(finish, "CabinFinish", room)
	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var finish_material := ShaderMaterial.new()
	finish_material.shader = load("res://worlds/cabin/shaders/warm_finish.gdshader")
	overlay.material = finish_material
	put(overlay, "WarmVignette", finish)

func _run() -> void:
	room = load(CABIN).instantiate()
	room.set_process(false)
	root.add_child(room)
	await process_frame
	await process_frame
	polish()
	var baked := 0
	for element in room.find_children("*", "Node3D", true, false):
		if element.get_script() == ELEMENT and element.texture != null:
			element.baked_alpha_bounds = element._bounds
			element.baked_alpha_source = element.texture.resource_path
			element.baked_alpha_modified = FileAccess.get_modified_time(element.texture.resource_path)
			element.baked_alpha_threshold = element.alpha_threshold
			baked += 1
	var packed := PackedScene.new()
	var error := packed.pack(room)
	if error == OK:
		error = ResourceSaver.save(packed, CABIN)
	print("CABIN_POLISH result=%d cached_elements=%d" % [error, baked])
	room.free()
	quit(error)
