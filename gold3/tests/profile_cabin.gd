extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var started := Time.get_ticks_usec()
	var packed := load("res://scenes/01_cabin.tscn") as PackedScene
	var loaded := Time.get_ticks_usec()
	var room := packed.instantiate()
	root.add_child(room)
	await process_frame
	await process_frame
	var ready_time := Time.get_ticks_usec()
	var script := load("res://worlds/cabin/scripts/scene_element.gd")
	var report := {
		"load_ms": (loaded - started) / 1000.0,
		"instantiate_and_ready_ms": (ready_time - loaded) / 1000.0,
		"total_ms": (ready_time - started) / 1000.0,
		"runtime_alpha_scans": script.alpha_scan_count,
		"nodes": room.find_children("*", "", true, false).size(),
	}
	var name := "cabin_baseline" if "--baseline" in OS.get_cmdline_user_args() else "cabin_optimized"
	var file := FileAccess.open("res://docs/%s.json" % name, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  ") + "\n")
	print(JSON.stringify(report))
	room.free()
	quit(0)
