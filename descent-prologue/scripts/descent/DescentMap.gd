extends Control
## Overlay for the authored route, with the active room highlighted.
const Layout = preload("res://scripts/descent/DescentLayout.gd")
const POSITIONS := {
    "B1": Vector2(446, 61), "S3": Vector2(446, 99),
    "01": Vector2(151, 137), "02": Vector2(249, 137),
    "03": Vector2(347, 137), "04": Vector2(445, 137),
    "S1": Vector2(151, 175), "S4": Vector2(249, 175),
    "05": Vector2(151, 213), "06": Vector2(249, 213),
    "07": Vector2(347, 213), "08": Vector2(445, 213),
    "S2": Vector2(445, 251),
    "09": Vector2(151, 289), "10": Vector2(249, 289),
    "11": Vector2(347, 289), "12": Vector2(445, 289),
    "return": Vector2(69, 289), "bridge_gate": Vector2(69, 236),
}
const PATH := ["B1", "S3", "04", "03", "02", "01", "S1", "05", "06", "07", "08",
    "S2", "12", "11", "10", "09", "return", "bridge_gate"]

var level: Node
var font: Font


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    font = get_theme_default_font()
    hide()


func _input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    if visible and event.physical_keycode in [KEY_ESCAPE, KEY_M]:
        hide()
        get_tree().paused = false
    elif event.physical_keycode == KEY_M and not get_tree().paused:
        show()
        queue_redraw()
        get_tree().paused = true
    else:
        return
    get_viewport().set_input_as_handled()


func _draw() -> void:
    if not is_instance_valid(level):
        return
    var active: String = level.current_room()
    draw_rect(Rect2(Vector2.ZERO, size), Color("#11131dec"))
    draw_rect(Rect2(18, 14, 604, 330), Color("#697780"), false)
    draw_string(font, Vector2(34, 45), "逐神终焉  /  地图", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("#efddbb"))
    draw_string(font, Vector2(510, 45), "M / Esc  返回", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#afbabf"))
    for index in range(1, PATH.size()):
        var from: String = PATH[index - 1]
        var to: String = PATH[index]
        _connect_point(from, to, Color("#66727a"))
        if active in [from + "_" + to, to + "_" + from]:
            var at: Vector2 = (POSITIONS[from] + POSITIONS[to]) * 0.5
            draw_line(POSITIONS[from], POSITIONS[to], Color("#d7b783"), 2.0)
            draw_circle(at, 5.0, Color("#e4c581"))
    _connect_point("S1", "S4", Color("#91877c"))
    for key: String in POSITIONS:
        var at: Vector2 = POSITIONS[key]
        var zone := Color("#c5aa90")
        if key.is_valid_int():
            zone = [Color("#e4d197"), Color("#e4a86a"), Color("#e1919d")][(key.to_int() - 1) / 4]
        draw_circle(at, 8 if key == active else 4, zone)
        draw_circle(at, 2, Color("#212431"))
        var label: String = Layout.NAMES.get(key, "回桥")
        match key:
            "S1": label = "上段竖井"
            "S2": label = "下段竖井"
        var label_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
        draw_string(font, at + Vector2(-label_width * 0.5, 22), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, zone)
    draw_string(font, Vector2(523, 141), "天界  ←", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#e4d197"))
    draw_string(font, Vector2(523, 217), "凡间  →", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#e4a86a"))
    draw_string(font, Vector2(523, 293), "冥域  ←", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#e1919d"))
    draw_string(font, Vector2(34, 329), "当前位置  " + String(Layout.NAMES.get(active, "回桥")),
        HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#d8dcdb"))


func _connect_point(start: String, finish: String, color: Color) -> void:
    draw_line(POSITIONS[start], POSITIONS[finish], color)
