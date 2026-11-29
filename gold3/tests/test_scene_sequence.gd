extends SceneTree

var sequence: Node3D
var checks := 0
var capture := false


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		push_error(message)
		quit(1)
		assert(condition, message)


func _wait_for_stage(index: int) -> void:
	var deadline := Time.get_ticks_msec() + 30000
	while sequence.is_switching or sequence.current_index != index:
		check(Time.get_ticks_msec() < deadline, "Scene switch timed out: %d" % index)
		await process_frame
	for frame in range(12):
		await process_frame
	check(sequence.stage.get_child_count() == 1, "Exactly one room must be active")
	var room: Node = sequence.stage.get_child(0)
	check(sequence.find_children("*", "WorldEnvironment", true, false).size() == 1,
		"Old environment must be removed")
	check(room.get_node("Camera3D") == root.get_camera_3d(), "Current room camera must be active")
	var eyes := root.get_camera_3d()
	check(eyes.projection == Camera3D.PROJECTION_PERSPECTIVE, "Every playable stage uses perspective")
	if index == 2:
		var player: Node3D = room.get_node("TestPlayer")
		check(eyes.global_position.is_equal_approx(player.global_position + Vector3.UP * 2.4),
			"Church camera follows at eye level")
		check(not player.get_node("ArtPivot").is_visible_in_tree(), "Player art stays outside the first-person view")
	check((sequence.find_child("CabinFinish", true, false) != null) == (index == 0), "Cabin finish must leave with cabin")
	check(not sequence.find_child("Stage%d" % (index + 1), true, false).disabled, "Navigation must unlock")
	var ray := PhysicsRayQueryParameters3D.create(Vector3(0, 5, 0), Vector3(0, -2, 0), 1)
	check(not root.world_3d.direct_space_state.intersect_ray(ray).is_empty(), "Room floor collision must work")
	if capture:
		await RenderingServer.frame_post_draw
		var file := "res://docs/sequence_%02d.png" % (index + 1)
		check(root.get_texture().get_image().save_png(file) == OK, "Save scene preview")
	print("STAGE %d OK: %s" % [index + 1, room.name])


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	event = InputEventKey.new()
	event.keycode = code
	event.pressed = false
	Input.parse_input_event(event)


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	sequence = load("res://scenes/main.tscn").instantiate()
	root.add_child(sequence)
	await _wait_for_stage(0)
	var first_cabin_id: int = sequence.stage.get_child(0).get_instance_id()
	var cabin_resource: PackedScene = sequence._scene_cache[0]
	check(sequence.find_child("Previous", true, false).disabled, "First room has no previous room")
	sequence.previous_scene()
	sequence.go_to_scene(-1)
	check(not sequence.is_switching and sequence.current_index == 0, "First-room boundary")
	# A click during prefetch must share the request rather than consume it twice.
	check(sequence._request_scene(1) == OK and sequence._request_scene(1) == OK,
		"Repeated requests must reuse loaded or in-flight resources")
	sequence.find_child("Next", true, false).pressed.emit()
	sequence.go_to_scene(2)
	await _wait_for_stage(1)
	var first_corridor_id: int = sequence.stage.get_child(0).get_instance_id()
	var camera: Camera3D = sequence.stage.get_child(0).get_node("Camera3D")
	var camera_home := camera.transform
	var camera_fov := camera.fov
	camera.position.x += 1.0
	camera.fov = 35.0
	_key(KEY_PAGEDOWN)
	await _wait_for_stage(2)
	var player: CharacterBody3D = sequence.stage.get_child(0).get_node("TestPlayer")
	var first_player_id := player.get_instance_id()
	var original_art: Texture2D = player.character_texture
	check(player.is_on_floor(), "Church character must retain its floor collision")
	check(sequence.find_child("Next", true, false).disabled, "Last room has no next room")
	sequence.next_scene()
	sequence.go_to_scene(3)
	check(not sequence.is_switching and sequence.current_index == 2, "Last-room boundary")
	player.input_blocked = true
	_key(KEY_1)
	await process_frame
	check(not sequence.is_switching, "File picker must block scene hotkeys")
	player.input_blocked = false
	player.character_texture = null
	player.position.x = 2.0
	_key(KEY_PAGEUP)
	await _wait_for_stage(1)
	check(sequence.stage.get_child(0).get_instance_id() != first_corridor_id, "Cached resources must create a fresh corridor")
	camera = sequence.stage.get_child(0).get_node("Camera3D")
	check(camera.transform.is_equal_approx(camera_home) and is_equal_approx(camera.fov, camera_fov),
		"Revisiting a cached room must reset its camera")
	_key(KEY_1)
	await _wait_for_stage(0)
	check(sequence.stage.get_child(0).get_instance_id() != first_cabin_id, "Cached resources must create a fresh cabin")
	check(sequence._scene_cache[0] == cabin_resource, "Revisits must reuse the packed resource")
	sequence.find_child("Stage3", true, false).pressed.emit()
	await _wait_for_stage(2)
	player = sequence.stage.get_child(0).get_node("TestPlayer")
	check(player.get_instance_id() != first_player_id, "Cached resources must create a fresh church player")
	check(player.character_texture == original_art and not player.input_blocked and is_zero_approx(player.position.x),
		"Church player art, input and position must reset on revisit")
	_key(KEY_2)
	await _wait_for_stage(1)
	var corridor: Node = sequence.stage.get_child(0)
	var door := corridor.get_node("Architecture/GreatDoor")
	_key(KEY_F)
	await process_frame
	check(door.state == door.State.CLOSED, "The entrance is too far away to open the door")
	corridor.get_node("Camera3D").position.z = -18.0
	_key(KEY_F)
	await process_frame
	check(door.state == door.State.OPENING, "F at the threshold starts the door swing")
	await _wait_for_stage(2)
	sequence.find_child("Stage1", true, false).pressed.emit()
	await _wait_for_stage(0)
	check(sequence._scene_cache.size() == 3 and sequence._load_requests.is_empty(), "All three packed resources must be cached")
	check(not sequence.is_processing(), "Background polling must stop after warming the cache")
	print("PASS: scene sequence, resource reuse, fresh room state, buttons, hotkeys, boundaries, cameras, environments and collisions")
	sequence.free()
	quit(0)
