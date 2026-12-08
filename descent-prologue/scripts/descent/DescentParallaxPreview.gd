extends Node2D

const Layout = preload("res://scripts/descent/DescentLayout.gd")
const Scenery = preload("res://scripts/descent/DescentScenery.gd")
const ROOMS := [
    "heaven", "mortal", "abyss",
    "01", "02", "03", "04", "05", "06", "07", "08", "09", "10", "11", "12",
    "B1", "bridge_gate", "B2", "E1", "E2", "E3", "S1", "S2", "S3", "S4",
]

@onready var camera: Camera2D = $Camera2D
@onready var caption: Label = $Overlay/Toolbar/Caption
@onready var toolbar: ColorRect = $Overlay/Toolbar
## 提示条在不动的时候淡出，免得验收取景时压住画面上沿。
const TOOLBAR_HOLD := 3.0
var _toolbar_idle := 0.0
var scenery: Node2D
var index := 0
var room_size := Vector2.ZERO


func _ready() -> void:
    _show_room()


func _process(delta: float) -> void:
    var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    if direction != Vector2.ZERO:
        _toolbar_idle = 0.0
    var half_view := get_viewport_rect().size * 0.5
    var x_margin := half_view.x if room_size.x > half_view.x * 2.0 else 40.0
    var next := camera.position + direction * 210.0 * delta
    camera.position = next.clamp(Vector2(x_margin, half_view.y),
        Vector2(room_size.x - x_margin, room_size.y - half_view.y))
    _update_toolbar(delta)


func _update_toolbar(delta: float) -> void:
    _toolbar_idle += delta
    var target := 1.0 if _toolbar_idle < TOOLBAR_HOLD else 0.0
    toolbar.modulate.a = move_toward(toolbar.modulate.a, target, delta * 1.6)


func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    _toolbar_idle = 0.0
    match event.keycode:
        KEY_PAGEUP:
            index = posmod(index - 1, ROOMS.size())
        KEY_PAGEDOWN:
            index = posmod(index + 1, ROOMS.size())
        _:
            return
    _show_room()
    get_viewport().set_input_as_handled()


func _show_room() -> void:
    if is_instance_valid(scenery):
        remove_child(scenery)
        scenery.queue_free()
    var key: String = ROOMS[index]
    var data: Dictionary = {"section": key, "art": [key], "width": Layout.ROOM_WIDTH, "height": 360, "realm": ""}
    var show_terrain := not key.is_valid_int()
    $Terrain.visible = show_terrain
    if show_terrain:
        data = Layout.build(key, "")
        $Terrain.build(data)
    else:
        for realm in Layout.CHAPTER:
            if key in Layout.CHAPTER[realm]:
                data["realm"] = realm
                break
        if key == "02":
            data["floor_gap"] = Layout.NAVE_GAP
    room_size = Vector2(data["width"], data["height"])
    camera.limit_right = int(room_size.x)
    camera.limit_bottom = int(room_size.y)
    camera.position = room_size * 0.5
    if key in Layout.CHAPTER:
        camera.position.x = Layout.ROOM_WIDTH + Layout.PASSAGE_WIDTH * 0.5 if key == "mortal" else (
            Layout.ROOM_STRIDE * 3 - Layout.PASSAGE_WIDTH * 0.5)
    elif key == "S4":
        camera.position.y = room_size.y - get_viewport_rect().size.y * 0.5
    scenery = Scenery.new()
    add_child(scenery)
    scenery.build(data, camera)
    caption.text = "%02d/%02d　%s　　　　方向键移动视点　·　Page Up / Page Down 切换" % [
        index + 1, ROOMS.size(), Layout.NAMES.get(key, Layout.REALMS.get(key, key)),
    ]
    _toolbar_idle = 0.0
    toolbar.modulate.a = 1.0
