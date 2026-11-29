extends SceneTree

const ELEMENT := preload("res://worlds/church/scripts/scene_element.gd")
const TEMPLATE := preload("res://worlds/church/scenes/scene_element.tscn")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func settle() -> void:
	await process_frame
	await process_frame
	await physics_frame

func _run() -> void:
	var packed: PackedScene = load("res://scenes/03_church.tscn")
	var room: Node3D = packed.instantiate()
	root.add_child(room)
	await settle()
	check(ELEMENT.alpha_scan_count == 0, "Fixed church art must use baked bounds")
	var elements := 0
	for node in room.find_children("*", "Node3D", true, false):
		if node.get_script() != ELEMENT:
			continue
		elements += 1
		check(node._visible_rect == node.baked_alpha_bounds, "Exact saved bounds: %s" % node.name)
		check(node.get_node("Body").get_child_count(true) == (1 if node.collision_mode == 1 else 0),
			"Church collision mode preserved: %s" % node.name)
	check(elements == 90, "All church elements must be covered")
	var pillar: Node3D = room.get_node("Elements/Columns/Pillar_Rear_Left")
	var saved_rect: Rect2 = pillar._visible_rect
	pillar.baked_alpha_modified -= 1
	pillar.texture = pillar.texture
	await settle()
	check(ELEMENT.alpha_scan_count == 1 and pillar._visible_rect == saved_rect,
		"Source timestamp changes must fall back to exact live analysis")
	pillar.baked_alpha_modified += 1
	var before: int = ELEMENT.alpha_scan_count
	pillar.alpha_threshold = 0.75
	await settle()
	check(ELEMENT.alpha_scan_count == before + 1, "Changed threshold must reject a saved bake")
	before = ELEMENT.alpha_scan_count
	pillar.outline_simplification = 0.5
	await settle()
	check(ELEMENT.alpha_scan_count == before + 1, "Changed precision must reject a saved bake")
	pillar.alpha_threshold = 0.1
	pillar.outline_simplification = 3.0
	await settle()
	pillar.collision_mode = 0
	await settle()
	check(pillar.get_node("Body").get_child_count(true) > 0,
		"Baked bounds can still switch to silhouette collision")
	check(pillar.get_node("Body").get_child(0, true) is CollisionPolygon3D,
		"Silhouette mode generates polygon colliders")
	before = ELEMENT.alpha_scan_count
	pillar.texture.emit_changed()
	await settle()
	check(ELEMENT.alpha_scan_count == before + 1 and not pillar.baked_alpha_bounds.has_area(),
		"Changed imported texture must invalidate saved and shared analysis")
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	image.fill_rect(Rect2i(2, 3, 10, 20), Color(1, 1, 1, 0.5))
	var texture := ImageTexture.create_from_image(image)
	var first = TEMPLATE.instantiate()
	var second = TEMPLATE.instantiate()
	first.texture = texture
	second.texture = texture
	before = ELEMENT.alpha_scan_count
	root.add_child(first)
	root.add_child(second)
	await settle()
	check(ELEMENT.alpha_scan_count == before + 1, "Shared art is analyzed once")
	check(first._visible_rect == Rect2(2, 3, 10, 20), "Alpha bounds preserve image padding")
	second.alpha_threshold = 0.75
	await settle()
	check(not second.get_node("Visual").visible and second.get_node("Body").get_child_count(true) == 0,
		"Threshold changes hide transparent art and clear collision")
	second.alpha_threshold = 0.1
	await settle()
	before = ELEMENT.alpha_scan_count
	second.outline_simplification = 0.5
	await settle()
	check(ELEMENT.alpha_scan_count == before + 1, "Outline precision changes invalidate analysis")
	for index in range(12):
		second.outline_simplification = 0.5 + index
		await process_frame
	check(texture.get_meta(ELEMENT.ALPHA_CACHE_META)["entries"].size() <= ELEMENT.MAX_ALPHA_CACHE_ENTRIES,
		"Per-texture cache must remain bounded")
	image.fill(Color.TRANSPARENT)
	image.fill_rect(Rect2i(4, 5, 8, 12), Color(1, 1, 1, 0.5))
	before = ELEMENT.alpha_scan_count
	texture.set_image(image)
	texture.emit_changed()
	await settle()
	check(ELEMENT.alpha_scan_count > before, "ImageTexture changes invalidate cached analysis")
	if DisplayServer.get_name() != "headless":
		# The dummy renderer discards texture_replace; verify changed pixels with a renderer.
		check(first._visible_rect == Rect2(4, 5, 8, 12), "ImageTexture changes refresh alpha bounds")
	var fresh = TEMPLATE.instantiate()
	fresh.texture = texture
	before = ELEMENT.alpha_scan_count
	root.add_child(fresh)
	await settle()
	check(fresh._visible_rect == first._visible_rect and ELEMENT.alpha_scan_count == before,
		"Future instances share the refreshed analysis")
	first.free()
	second.free()
	fresh.free()
	var missing_source = TEMPLATE.instantiate()
	var missing_texture := ImageTexture.create_from_image(image)
	missing_texture.resource_path = "res://missing_church_art_for_test.png"
	missing_source.texture = missing_texture
	missing_source.collision_mode = 1
	missing_source.baked_alpha_source = missing_texture.resource_path
	missing_source.baked_alpha_modified = 123456
	missing_source.baked_alpha_bounds = Rect2(0, 0, 1, 1)
	root.add_child(missing_source)
	await settle()
	check(missing_source._visible_rect == Rect2(4, 5, 8, 12),
		"A missing source in the editor build must reject stale saved bounds")
	missing_source.free()
	room.free()
	# Re-enter with the same PackedScene: room state resets and fixed art stays baked.
	before = ELEMENT.alpha_scan_count
	room = packed.instantiate()
	root.add_child(room)
	await settle()
	check(ELEMENT.alpha_scan_count == before, "Re-entering church must skip fixed-art analysis")
	check(room.get_node("Elements/Columns/Pillar_Rear_Left").collision_mode == 1,
		"Re-entering church restores scene defaults")
	room.free()
	print("CHURCH_TESTS failures=%d" % failures)
	quit(failures)
