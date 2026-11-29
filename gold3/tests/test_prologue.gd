extends SceneTree
## Exercises real projected anchors, input, journal blocking and persistence.

const CATALOG := preload("res://scripts/prologue_catalog.gd")
const PROGRESS := preload("res://scripts/prologue_progress.gd")
var sequence: Node3D
var prologue: CanvasLayer
var failures := 0
var checks := 0
var capture := false


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func settle(frames := 3) -> void:
	for frame in range(frames):
		await process_frame


func stage(index: int) -> void:
	sequence.go_to_scene(index)
	var deadline := Time.get_ticks_msec() + 30000
	while sequence.is_switching or sequence.current_index != index:
		if Time.get_ticks_msec() > deadline:
			push_error("Stage timeout: %d, current=%d, journal=%s, drag=%s" % [index, sequence.current_index, prologue.journal_open, prologue._frame.dragging])
			quit(1)
			return
		await process_frame
	await settle(4)


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	event = InputEventKey.new()
	event.keycode = code
	event.pressed = false
	Input.parse_input_event(event)


func snapshot(name: String) -> void:
	if not capture:
		return
	prologue._toast.hide()
	prologue._toast_time = 0
	await settle(5)
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://docs/prologue_" + name + ".png") == OK, "Save " + name)


func observe(id: String) -> void:
	if sequence.current_index == 2:
		# The outer candelabrum is beside the player when entering the nave.
		var camera := root.get_camera_3d()
		var direction: Vector3 = prologue._points[id].global_position - camera.global_position
		var yaw := atan2(-direction.x, -direction.z)
		var drag := InputEventMouseMotion.new()
		drag.position = Vector2(640, 180)
		drag.button_mask = MOUSE_BUTTON_MASK_RIGHT
		drag.screen_relative.x = -angle_difference(camera.rotation.y, yaw) / camera.LOOK_SENSITIVITY
		root.push_input(drag, true)
		await settle()
	prologue.focus_entry(id)
	await settle()
	check(prologue.target_id == id, "Projected anchor is reachable by the frame: " + id + " (found " + prologue.target_id + ")")
	key(KEY_E)
	await settle()
	check(prologue.progress.inspected.has(id), "E identifies " + id)


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	sequence = load("res://scenes/main.tscn").instantiate()
	prologue = sequence.get_node("Prologue")
	prologue.progress.persistence_enabled = false
	root.add_child(sequence)
	await stage(0)
	check(not prologue.lens_active and not prologue.journal_open, "Unobstructed first view")
	check(prologue._points.size() == 3, "Three cabin observations")
	await snapshot("01_cabin")
	key(KEY_Q)
	await settle()
	check(prologue.lens_active and prologue.progress.summoned, "Q summons observation")
	# Send a real GUI drag; it must teach moving without moving the camera.
	var frame: Control = prologue._frame
	var old_position := frame.position
	var press := InputEventMouseButton.new()
	press.position = frame.position + Vector2(80, -15)
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	Input.parse_input_event(press)
	await settle()
	check(frame.dragging, "Frame header captures drag")
	var motion := InputEventMouseMotion.new()
	motion.position = press.position + Vector2(75, 40)
	motion.relative = Vector2(75, 40)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(motion)
	await settle()
	press.position = motion.position
	press.pressed = false
	Input.parse_input_event(press)
	await settle()
	check(prologue.progress.frame_moved and frame.position.distance_to(old_position) > 24, "Dragging teaches control of the frame")
	check(not frame.dragging, "Drag releases outside the original handle")
	for index in range(3):
		if index > 0:
			await stage(index)
		for item in CATALOG.for_stage(index):
			await observe(item.id)
			if item.kind == "material":
				key(KEY_E)
				await settle()
				check(prologue.progress.samples.has(item.id), "E collects " + item.id)
				var count: int = prologue.progress.samples.size()
				key(KEY_E)
				await settle()
				check(prologue.progress.samples.size() == count, "No duplicate farming: " + item.id)
				if item.id in ["copper", "glass", "wax"]:
					await snapshot(item.id)
		check(prologue.progress.chapter_samples(index) == 2, "Two materials in each chapter")
		key(KEY_TAB)
		await settle()
		check(prologue.journal_open, "Tab opens journal")
		var room: Node3D = sequence.stage.get_child(0)
		if index == 1:
			check(not room.get_node("Camera3D").is_processing(), "Journal blocks corridor movement polling")
		if index == 2:
			check(room.get_node("TestPlayer").input_blocked, "Journal blocks player movement polling")
		sequence.next_scene()
		key(KEY_1)
		await settle()
		check(sequence.current_index == index and not sequence.is_switching, "Journal blocks scene buttons and shortcuts")
		key(KEY_ESCAPE)
		await settle()
		check(not prologue.journal_open, "Escape closes journal")
		if index == 1:
			check(room.get_node("Camera3D").is_processing(), "Camera input restored")
		if index == 2:
			check(not room.get_node("TestPlayer").input_blocked, "Player input restored")
	check(prologue.progress.can_reflect(), "Six samples plus final echo unlock reflection")
	if not prologue.progress.can_reflect():
		print("PROLOGUE FAILED before reflection: %d checks, %d failures" % [checks, failures])
		sequence.free()
		quit(1)
		return
	prologue.open_journal("reflection")
	await settle()
	await snapshot("reflection")
	prologue._journal_text.get_child(2).pressed.emit()
	await settle()
	check(not prologue.progress.reflection.is_empty(), "Reflection finishes the prologue")
	await snapshot("complete")
	key(KEY_TAB)
	await settle()
	await stage(0)
	check(prologue.progress.samples.size() == 6 and prologue.progress.inspected.size() == 9, "Knowledge persists across fresh room instances")
	check(not prologue.progress.collect("offering"), "A memory cannot be collected as a material")
	check(not prologue.progress.inspect("unknown"), "Unknown material rejected")
	# Save inside the test workspace; never read or overwrite the player's save.
	var save_path := "res://output/prologue-test-save.json"
	prologue.progress.persistence_enabled = true
	check(prologue.progress.save_progress(save_path) == OK, "Progress saves")
	prologue.progress.persistence_enabled = false
	var restored := PROGRESS.new()
	restored.load_progress(save_path)
	check(restored.samples == prologue.progress.samples and restored.reflection == prologue.progress.reflection, "Save round trip preserves samples and reflection")
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string('{"version":1,"inspected":["wood","wood","unknown"],"samples":["wood","wood","offering","unknown"],"reflection":"invalid"}')
	file.close()
	restored = PROGRESS.new()
	restored.load_progress(save_path)
	check(restored.samples == ["wood"] and restored.inspected == ["wood"] and restored.reflection.is_empty(), "Malformed save entries cannot invent progress")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	# Resizing must keep the frame and journal controls inside the viewport.
	root.size = Vector2i(960, 640)
	await settle()
	prologue._frame.position = Vector2(2000, 2000)
	prologue._layout()
	check(root.get_visible_rect().encloses(prologue._frame.get_global_rect()), "Frame clamps on resize")
	prologue.open_journal("reflection")
	await snapshot("compact")
	check(root.get_visible_rect().encloses(prologue._journal_panel.get_global_rect()), "Journal fits smaller window")
	sequence.free()
	await settle()
	print("PROLOGUE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
