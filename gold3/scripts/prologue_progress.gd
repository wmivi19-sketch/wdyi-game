extends RefCounted
## Only knowledge persists; room instances and their visual state remain fresh.

const CATALOG := preload("res://scripts/prologue_catalog.gd")
const SAVE_PATH := "user://first_light_progress.json"

var inspected: Array[String] = []
var samples: Array[String] = []
var summoned := false
var frame_moved := false
var reflection := ""
var persistence_enabled := true


func inspect(id: String) -> bool:
	if CATALOG.entry(id).is_empty() or inspected.has(id):
		return false
	inspected.append(id)
	save_progress()
	return true


func collect(id: String) -> bool:
	var item := CATALOG.entry(id)
	if item.is_empty() or item.kind != "material" or not inspected.has(id) or samples.has(id):
		return false
	samples.append(id)
	save_progress()
	return true


func chapter_samples(index: int) -> int:
	var count := 0
	for id in samples:
		if CATALOG.entry(id).stage == index:
			count += 1
	return count


func can_reflect() -> bool:
	return frame_moved and samples.size() == 6 and inspected.has("offering")


func set_reflection(text: String) -> bool:
	if not can_reflect() or not reflection.is_empty() or text.is_empty():
		return false
	reflection = text
	save_progress()
	return true


func save_progress(path: String = SAVE_PATH) -> Error:
	if not persistence_enabled:
		return OK
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"version": 1, "inspected": inspected, "samples": samples,
		"summoned": summoned, "frame_moved": frame_moved, "reflection": reflection}))
	return OK


func load_progress(path: String = SAVE_PATH) -> void:
	if not persistence_enabled or not FileAccess.file_exists(path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or data.get("version") != 1:
		return
	inspected.clear()
	samples.clear()
	var saved_inspected = data.get("inspected", [])
	if saved_inspected is Array:
		for id in saved_inspected:
			if id is String and not CATALOG.entry(id).is_empty() and not inspected.has(id):
				inspected.append(id)
	var saved_samples = data.get("samples", [])
	if saved_samples is Array:
		for id in saved_samples:
			if id is String and inspected.has(id) and CATALOG.entry(id).kind == "material" and not samples.has(id):
				samples.append(id)
	summoned = data.get("summoned", false) == true
	frame_moved = data.get("frame_moved", false) == true
	reflection = str(data.get("reflection", "")) if can_reflect() else ""
