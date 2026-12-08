extends CanvasLayer
## Pause input and menu buttons remain active while level physics is suspended.
@onready var panel: Control = $Overlay
@onready var heading: Label = $Overlay/Center/Card/Menu/Heading
@onready var message: Label = $Overlay/Center/Card/Menu/Message
@onready var resume_button: Button = $Overlay/Center/Card/Menu/Resume
@onready var save_button: Button = $Overlay/Center/Card/Menu/Save
@onready var load_button: Button = $Overlay/Center/Card/Menu/Load
var completed := false
var ending_heading := "Uplink restored"
var ending_message := "You reached the station exit."

func _ready() -> void:
    resume_button.pressed.connect(_close)
    save_button.pressed.connect(_save)
    load_button.pressed.connect(_load)
    $Overlay/Center/Card/Menu/Quit.pressed.connect(get_tree().quit)
    EventBus.level_completed.connect(_on_completed)

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("pause") and not completed:
        get_viewport().set_input_as_handled()
        if panel.visible:
            _close()
        else:
            _open()

func _open() -> void:
    message.text = ""
    load_button.disabled = not SaveSystem.exists()
    panel.show()
    get_tree().paused = true
    if not completed:
        resume_button.grab_focus()
    elif not load_button.disabled:
        load_button.grab_focus()
    else:
        $Overlay/Center/Card/Menu/Quit.grab_focus()

func _close() -> void:
    panel.hide()
    get_tree().paused = false

func _save() -> void:
    var result: Error = LevelManager.current_level.save_progress()
    message.text = "Progress saved." if result == OK else "Save unavailable (%s)." % error_string(result)
    load_button.disabled = not SaveSystem.exists()

func _load() -> void:
    var result := SaveSystem.continue_game()
    if result == ERR_FILE_CORRUPT:
        var level := LevelManager.current_level
        if is_instance_valid(level) and level.hud.descent_labels:
            message.text = "存档损坏或与当前游戏不匹配。"
        else:
            message.text = "The save is corrupt or belongs to a different game."
    elif result != OK:
        message.text = "Load failed (%s)." % error_string(result)

func _on_completed() -> void:
    completed = true
    heading.text = ending_heading
    resume_button.hide()
    save_button.hide()
    _open()
    message.text = ending_message

