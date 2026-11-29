extends SceneTree
## Compare fresh-process runs; --baseline keeps the before-change report.

var sequence: Node3D
var samples: Array[Dictionary] = []


func _initialize() -> void:
	_run.call_deferred()


func _wait_for_switch(index: int, started: int) -> bool:
	var last_frame := started
	var longest_frame := 0
	while sequence.is_switching or sequence.current_index != index:
		if Time.get_ticks_usec() - started > 60000000:
			push_error("Scene switch timed out: %d" % index)
			quit(1)
			return false
		await process_frame
		var now := Time.get_ticks_usec()
		longest_frame = maxi(longest_frame, now - last_frame)
		last_frame = now
	var sample := {
		"scene": sequence.TITLES[index],
		"index": index,
		"total_ms": (Time.get_ticks_usec() - started) / 1000.0,
		"longest_frame_ms": longest_frame / 1000.0,
	}
	samples.append(sample)
	print(JSON.stringify(sample))
	return true


func _run() -> void:
	sequence = load("res://scenes/main.tscn").instantiate()
	var started := Time.get_ticks_usec()
	root.add_child(sequence)
	if not await _wait_for_switch(0, started):
		return
	# Allow background work while the player is in a room, as in normal play.
	for index in [1, 2, 1, 0, 2, 0, 1, 2]:
		await create_timer(0.5).timeout
		started = Time.get_ticks_usec()
		sequence.go_to_scene(index)
		if not await _wait_for_switch(index, started):
			return
	var report := {
		"engine": Engine.get_version_info().string,
		"display_server": DisplayServer.get_name(),
		"samples": samples,
		"static_memory_mb": OS.get_static_memory_usage() / 1048576.0,
	}
	var suffix := "baseline" if "--baseline" in OS.get_cmdline_user_args() else "optimized"
	var file := FileAccess.open("res://docs/scene_switch_%s.json" % suffix, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  ") + "\n")
	file.close()
	sequence.free()
	quit(0)
