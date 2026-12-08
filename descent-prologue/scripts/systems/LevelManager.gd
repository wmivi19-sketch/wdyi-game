extends Node
## Load level data and set up physical keyboard bindings before instantiation.
const Config = preload("res://scripts/utils/ConfigLoader.gd")
const Constants = preload("res://scripts/utils/Constants.gd")
const Descent = preload("res://scripts/descent/DescentLayout.gd")

var current_level: Node
var pending_progress: Dictionary

func _ready() -> void:
    var controls: Dictionary = Config.read(Constants.GAMEPLAY)["controls"]
    for action: String in controls:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
        var event := InputEventKey.new()
        event.physical_keycode = OS.find_keycode_from_string(controls[action])
        InputMap.action_add_event(action, event)

## Queue dictionary state for the new scene and release the pause flag.
func load_progress(progress: Dictionary) -> Error:
    var level_id: Variant = progress.get("level")
    if level_id is not String:
        return ERR_FILE_CORRUPT
    var scene_path := Descent.SCENE
    if level_id != Descent.ID:
        var level := Config.read(Constants.LEVEL)
        if level_id != level["id"]:
            return ERR_FILE_CORRUPT
        scene_path = level["tilemap"]
    pending_progress = progress.duplicate(true)
    var result := get_tree().change_scene_to_file(scene_path)
    if result == OK:
        get_tree().paused = false
    else:
        pending_progress.clear()
    return result

func take_progress() -> Dictionary:
    var progress := pending_progress
    pending_progress = {}
    return progress

