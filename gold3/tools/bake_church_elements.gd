extends SceneTree
## Rebuild exact alpha bounds after changing church art; no image/pivot/collision approximations.

const CHURCH := "res://worlds/church/scenes/cathedral.tscn"
const ELEMENT := preload("res://worlds/church/scripts/scene_element.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var room: Node3D = load(CHURCH).instantiate()
	var elements: Array[Node] = []
	for node in room.find_children("*", "Node3D", true, false):
		if node.get_script() != ELEMENT or node.texture == null:
			continue
		# Force a fresh analysis even when a previous bake is still valid.
		node._texture_changed()
		elements.append(node)
	root.add_child(room)
	for node in elements:
		node.baked_alpha_bounds = node._visible_rect
		node.baked_alpha_source = node.texture.resource_path
		node.baked_alpha_modified = FileAccess.get_modified_time(node.texture.resource_path)
		node.baked_alpha_threshold = node.alpha_threshold
		node.baked_alpha_simplification = node.outline_simplification
	var packed := PackedScene.new()
	var error := packed.pack(room)
	if error == OK:
		error = ResourceSaver.save(packed, CHURCH)
	print("CHURCH_BAKE result=%d cached_elements=%d" % [error, elements.size()])
	room.free()
	quit(error)
