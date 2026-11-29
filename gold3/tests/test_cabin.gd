extends SceneTree

const ELEMENT := preload("res://worlds/cabin/scripts/scene_element.gd")
const TEMPLATE := preload("res://worlds/cabin/scenes/scene_element.tscn")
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
	root.size = Vector2i(1280, 720)
	var sequence: Node3D = load("res://scenes/main.tscn").instantiate()
	root.add_child(sequence)
	var deadline := Time.get_ticks_msec() + 30000
	while sequence.current_index != 0 or sequence.is_switching:
		if Time.get_ticks_msec() > deadline:
			push_error("Cabin startup timed out")
			quit(1)
			return
		await process_frame
	await settle()
	var room: Node3D = sequence.stage.get_child(0)
	check(ELEMENT.alpha_scan_count == 0, "Existing cabin art must use saved alpha bounds")
	check(room.has_node("ContactShadows") and room.has_node("WindowDaylight"), "Polished details are saved")
	var bed_position: Vector3 = room.get_node("Bed/BedBase").global_position + Vector3(0, 4, 0)
	for position in [Vector3(0, 4, 3), bed_position, Vector3(-4.55, 4, -3.4)]:
		var hit := room.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(position, position - Vector3(0, 8, 0), 1))
		check(not hit.is_empty(), "Floor, bed and desk collision preserved")
	var crate: Node3D = room.get_node("Storage/Crate")
	var old_bounds: Rect2 = crate._bounds
	crate.baked_alpha_modified -= 1
	crate.texture = crate.texture
	await settle()
	check(ELEMENT.alpha_scan_count == 1 and crate._bounds == old_bounds, "Changed source timestamp must use live analysis")
	crate.collision_mode = 1
	await settle()
	check(crate.get_node("Body").get_child(0) is CollisionPolygon3D, "Silhouette collision remains available")
	var image := Image.create(64, 48, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	image.fill_rect(Rect2i(8, 6, 40, 24), Color(1, 1, 1, 0.5))
	var texture := ImageTexture.create_from_image(image)
	var first := TEMPLATE.instantiate()
	var second := TEMPLATE.instantiate()
	first.texture = texture
	second.texture = texture
	var before: int = ELEMENT.alpha_scan_count
	root.add_child(first)
	root.add_child(second)
	await settle()
	check(ELEMENT.alpha_scan_count == before + 1, "New shared texture is analyzed once")
	second.alpha_threshold = 0.75
	await settle()
	check(second.get_node("Body").get_child_count() == 0, "Threshold changes rebuild collisions")
	image.fill(Color.TRANSPARENT)
	image.fill_rect(Rect2i(8, 6, 20, 12), Color(1, 1, 1, 0.5))
	texture.set_image(image)
	texture.emit_changed()
	await settle()
	check(first._bounds.size == Vector2(20, 12), "Texture edits invalidate the cached bounds")
	first.free()
	second.free()
	var fire: Sprite3D = room.get_node("Hearth/Fire")
	for frame in range(30):
		await process_frame
		var bottom := fire.position.y - fire.texture.get_height() * fire.pixel_size * fire.scale.y * 0.5
		var base: float = room._base_position.y - room._fire_height * 0.5
		check(absf(bottom - base) < 0.0001, "Animated flame stays attached to hearth")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var screenshot := root.get_texture().get_image()
		check(screenshot.save_png("res://docs/cabin_after.png") == OK, "Cabin screenshot saved")
		screenshot.save_png("res://docs/sequence_01.png")
	print("CABIN_TESTS failures=%d" % failures)
	sequence.free()
	quit(failures)
