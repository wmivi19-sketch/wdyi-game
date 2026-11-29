extends SceneTree

const TEMPLATE = preload("res://scenes/scene_element.tscn")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	# 不对称留白可检出镜像时图像、九宫格锚点与碰撞不一致的问题。
	var image := Image.create(16, 20, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	image.fill_rect(Rect2i(2, 3, 8, 12), Color.WHITE)
	var texture := ImageTexture.create_from_image(image)
	var element = TEMPLATE.instantiate()
	element.texture = texture
	element.pixel_size = 0.1
	element.outline_simplification = 0.5
	root.add_child(element)
	await process_frame
	check(element.pivot == 7, "Default anchor must be bottom center")
	check(element._visible_rect == Rect2(2, 3, 8, 12), "Transparent padding must be excluded")
	check(element.get("detected_texture_pixels") == Vector2i(16, 20), "Detected texture size")
	for anchor in range(9):
		for mirror in range(4):
			element.pivot = anchor
			element.flip_h = bool(mirror & 1)
			element.flip_v = bool(mirror & 2)
			element.size_scale = Vector2(1.7, 0.6)
			await process_frame
			var fraction := Vector2(float(anchor % 3) / 2.0, floorf(float(anchor) / 3.0) / 2.0)
			var expected_min := Vector2(-8 * fraction.x * 0.17, -12 * (1.0 - fraction.y) * 0.06)
			var expected_max := Vector2(8 * (1.0 - fraction.x) * 0.17, 12 * fraction.y * 0.06)
			var actual_min := Vector2(INF, INF)
			var actual_max := Vector2(-INF, -INF)
			for collider in element.get_node("Body").get_children(true):
				for point in collider.polygon:
					actual_min = actual_min.min(point)
					actual_max = actual_max.max(point)
				check(is_equal_approx(collider.depth, 0.51), "Collision depth must scale")
			check(actual_min.is_equal_approx(expected_min), "Wrong collision minimum: anchor %s mirror %s" % [anchor, mirror])
			check(actual_max.is_equal_approx(expected_max), "Wrong collision maximum: anchor %s mirror %s" % [anchor, mirror])
			# 独立模拟图片中可见中心在 Sprite3D 上的位置。
			var visible_center := Vector2(6, 9)
			if mirror & 1:
				visible_center.x = 16 - visible_center.x
			if mirror & 2:
				visible_center.y = 20 - visible_center.y
			var visual: Sprite3D = element.get_node("Visual")
			var drawn_center := Vector2(visual.position.x, visual.position.y) + Vector2((visible_center.x - 8) * 0.17, (10 - visible_center.y) * 0.06)
			check(drawn_center.is_equal_approx((actual_min + actual_max) / 2), "Visual and physics must coincide")
	check(element.get_node("Body").scale == Vector3.ONE, "Physics body must keep unit scale")
	element.pivot = 7
	element.flip_h = false
	element.flip_v = false
	element.size_scale = Vector2.ONE
	element.pivot_offset_pixels = Vector2(2, 1)
	await process_frame
	check(element.get_pivot_pixels().is_equal_approx(Vector2(8, 16)), "Custom pixel offset")
	element.trim_transparent_border = false
	element.pivot_offset_pixels = Vector2.ZERO
	await process_frame
	check(element.get_pivot_pixels().is_equal_approx(Vector2(8, 20)), "Full canvas anchor")
	element.collision_mode = 2
	await process_frame
	check(element.get_node("Body").get_child_count(true) == 0, "Disabled collision")
	element.collision_mode = 1
	await process_frame
	check(element.get_node("Body").get_child_count(true) == 1, "Bounding box mode")
	element.texture = null
	await process_frame
	check(not element.get_node("Visual").visible, "Cleared texture must hide visual")
	check(element.get_node("Body").get_child_count(true) == 0, "Cleared texture must remove collision")
	image.fill(Color.TRANSPARENT)
	element.texture = ImageTexture.create_from_image(image)
	await process_frame
	check(element.get_node("Body").get_child_count(true) == 0, "Transparent image must not collide")
	var second = TEMPLATE.instantiate()
	second.texture = texture
	root.add_child(second)
	await process_frame
	check(second.get_node("Body").get_child_count(true) > 0, "Independent instances")
	element.queue_free()
	second.queue_free()
	# 验证凹形外轮廓的透明缺角可穿过，且翻转后碰撞跟随图像。
	var l_image := Image.create(20, 20, false, Image.FORMAT_RGBA8)
	l_image.fill(Color.TRANSPARENT)
	l_image.fill_rect(Rect2i(2, 2, 4, 16), Color.WHITE)
	l_image.fill_rect(Rect2i(2, 14, 16, 4), Color.WHITE)
	var l_element = TEMPLATE.instantiate()
	l_element.texture = ImageTexture.create_from_image(l_image)
	l_element.pixel_size = 0.1
	l_element.trim_transparent_border = false
	l_element.pivot = 0
	l_element.outline_simplification = 0.5
	root.add_child(l_element)
	for mirror in range(4):
		l_element.flip_h = bool(mirror & 1)
		l_element.flip_v = bool(mirror & 2)
		await process_frame
		await physics_frame
		await physics_frame
		var solid := Vector2(4, 6)
		var empty := Vector2(12, 6)
		if mirror & 1:
			solid.x = 20 - solid.x
			empty.x = 20 - empty.x
		if mirror & 2:
			solid.y = 20 - solid.y
			empty.y = 20 - empty.y
		var space: PhysicsDirectSpaceState3D = l_element.get_world_3d().direct_space_state
		var solid_ray := PhysicsRayQueryParameters3D.create(Vector3(solid.x * 0.1, -solid.y * 0.1, 2), Vector3(solid.x * 0.1, -solid.y * 0.1, -2))
		var empty_ray := PhysicsRayQueryParameters3D.create(Vector3(empty.x * 0.1, -empty.y * 0.1, 2), Vector3(empty.x * 0.1, -empty.y * 0.1, -2))
		check(not space.intersect_ray(solid_ray).is_empty(), "Solid region must collide after mirroring")
		check(space.intersect_ray(empty_ray).is_empty(), "Transparent concave region must stay empty")
	l_element.queue_free()
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await physics_frame
	await physics_frame
	var column = main.get_node("Elements/ExampleColumn")
	check(column.get_node("Body").get_child_count(true) > 0, "Real PNG collision must exist")
	var space := main.get_world_3d().direct_space_state
	var ground_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(4, 2, 2), Vector3(4, -2, 2)))
	check(not ground_hit.is_empty(), "Ground must physically collide")
	if not ground_hit.is_empty():
		check(is_zero_approx(ground_hit.position.y), "Ground collision top must be Y=0")
	var column_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, 3, 3), Vector3(0, 3, -3)))
	check(not column_hit.is_empty(), "Real column must physically collide")
	if not column_hit.is_empty():
		check(column_hit.collider == column.get_node("Body"), "Column ray must hit element")
	check(main.get_node("WorldEnvironment").environment.sky.sky_material.panorama != null, "Sky panorama assigned")
	# 多次编辑后仍然只有一组碰撞，且新实例保留原始尺寸。
	var original_world_size: Vector2 = column.get("detected_world_size")
	column.size_scale = Vector2(2, 0.5)
	await process_frame
	check(column.get("detected_world_size").is_equal_approx(original_world_size * Vector2(2, 0.5)), "Real asset dimensions must resize")
	var fresh = load("res://scenes/main.tscn").instantiate()
	root.add_child(fresh)
	await process_frame
	check(fresh.get_node("Elements/ExampleColumn").size_scale == Vector2.ONE, "Scene instances must not share scale state")
	fresh.queue_free()
	main.queue_free()
	await process_frame
	print("Scene element: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
