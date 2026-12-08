extends Node
## Keep a versioned, extensible dictionary in the user data directory.
const VERSION := 1

func _path(extension: String) -> String:
    var level := LevelManager.current_level
    var slot: String = level.save_slot() if is_instance_valid(level) else "progress"
    return "user://%s.%s" % [slot, extension]

func exists() -> bool:
    return FileAccess.file_exists(_path("json"))

## Stage the complete JSON before replacing the previous save.
func write(progress: Dictionary) -> Error:
    var record := progress.duplicate(true)
    record["version"] = VERSION
    var staged := _path("tmp")
    var file := FileAccess.open(staged, FileAccess.WRITE)
    if file == null:
        return FileAccess.get_open_error()
    file.store_string(JSON.stringify(record, "  "))
    file.flush()
    var result := file.get_error()
    file.close()
    if result != OK:
        return result
    return DirAccess.rename_absolute(staged, _path("json"))

## Accept dictionaries from earlier revisions. Level applies defaults and validates fields.
func read() -> Dictionary:
    if not exists():
        return {}
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path("json")))
    return parsed if parsed is Dictionary else {}

func continue_game() -> Error:
    var progress := read()
    if progress.is_empty():
        return ERR_FILE_CORRUPT if exists() else ERR_FILE_NOT_FOUND
    var level_id: Variant = progress.get("level")
    if level_id is not String:
        return ERR_FILE_CORRUPT
    var level := LevelManager.current_level
    if is_instance_valid(level) and level_id != level.data["id"]:
        return ERR_FILE_CORRUPT
    return LevelManager.load_progress(progress)

