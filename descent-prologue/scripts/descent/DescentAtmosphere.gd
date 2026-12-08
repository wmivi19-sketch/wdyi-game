extends Node2D
## Sparse, pixel-aligned movement behind characters and room props.

const Layout = preload("res://scripts/descent/DescentLayout.gd")
const DUST := Color("#fff2ca")
const LANTERN := Color("#ffbf73")
const EMBER := Color("#fc7a68")

class Mote:
    var origin: Vector2
    var speed: Vector2
    var phase: float
    var size: Vector2

var _motes: Array[Mote] = []
var _camera: Camera2D
var _realm: String
var _section: String
var _width: float
var _height: float
var _time := 0.0
var _people := false


func build(data: Dictionary, camera: Camera2D) -> void:
    _camera = camera
    _realm = data["realm"]
    _section = data["section"]
    _width = data["width"]
    _height = data["height"] - (30.0 if _section in ["S1", "S2"] else 86.0)
    _people = _section in ["mortal", "05"]
    var rng := RandomNumberGenerator.new()
    rng.seed = 731
    var drifting_up := _realm == "abyss" or _section == "S2"
    for index in ceili(_width * _height / 8050.0):
        var mote := Mote.new()
        mote.origin = Vector2(rng.randf_range(0.0, _width), rng.randf_range(22.0, _height))
        mote.speed = Vector2(rng.randf_range(2.0, 8.0),
            rng.randf_range(-18.0, -6.0) if drifting_up else rng.randf_range(1.0, 5.0))
        mote.phase = rng.randf_range(0.0, TAU)
        mote.size = Vector2(2.0 if index % 4 == 0 else 1.0, 1.0)
        _motes.append(mote)


func _process(delta: float) -> void:
    _time += delta
    queue_redraw()


func _draw() -> void:
    if not is_instance_valid(_camera):
        return
    var focus := _camera.get_screen_center_position()
    var visible_area := Rect2(focus - get_viewport_rect().size * 0.5, get_viewport_rect().size).grow(20.0)
    if _people and visible_area.position.x < Layout.ROOM_WIDTH + Layout.PASSAGE_WIDTH:
        _draw_people()
    for mote in _motes:
        var at := Vector2(fposmod(mote.origin.x + _time * mote.speed.x + focus.x * 0.13, _width),
            fposmod(mote.origin.y + _time * mote.speed.y, _height))
        at.x += sin(_time * 1.6 + mote.phase) * 5.0
        if not visible_area.has_point(at):
            continue
        var flicker := 0.5 + 0.5 * sin(_time * 1.9 + mote.phase)
        var edge := smoothstep(0.0, 25.0, minf(minf(at.y, _height - at.y), minf(at.x, _width - at.x)))
        var color := _mote_color(at.y)
        color.a = edge * flicker * (0.67 if _realm == "abyss" else 0.43)
        draw_rect(Rect2(at.round(), mote.size), color)


func _mote_color(depth: float) -> Color:
    match _section:
        "S1":
            return DUST.lerp(LANTERN, smoothstep(330.0, 675.0, depth))
        "S2":
            return Color("#94d2cb").lerp(EMBER, smoothstep(160.0, 520.0, depth))
    match _realm:
        "abyss":
            return EMBER
        "mortal":
            return LANTERN
        _:
            return DUST


func _draw_people() -> void:
    # The smaller figures walk along the rear lane, below the shopfronts.
    for index in 5:
        var distance := 100.0 + index * 6.0
        var cycle := fposmod(_time * (8.0 + index * 1.5) + index * 34.0, distance * 2.0)
        var x := 212.0 + index * 21.0 + minf(cycle, distance * 2.0 - cycle)
        var foot := Vector2(x, 251.0 + index % 3 * 6.0).round()
        var coat := Color("#25343f") if index % 2 == 0 else Color("#49393b")
        var facing := 1 if cycle < distance else -1
        _draw_figure(foot, coat, facing, 17 + index % 3 * 3)
    if _section == "mortal":
        _draw_figure(Vector2(Layout.ROOM_WIDTH + 321, 258), Color("#453131"), 1, 24, false)
        _draw_figure(Vector2(Layout.ROOM_WIDTH + 337, 255), Color("#34403e"), -1, 21, false)


func _draw_figure(foot: Vector2, coat: Color, facing: int, height: int, walking := true) -> void:
    var stride := int(roundf(3.0 * sin(_time * 9.0 + foot.y))) if walking else 1
    var body := foot - Vector2(0, height)
    var hem := foot - Vector2(0, 4)
    var shade := coat.darkened(0.32)
    draw_rect(Rect2(foot + Vector2(-5, 0), Vector2(11, 1)), Color("#19242770"))
    draw_line(hem + Vector2(-2, -1), foot + Vector2(stride - 1, 0), shade, 2.0)
    draw_line(hem + Vector2(2, -1), foot + Vector2(1 - stride, 0), shade, 2.0)
    draw_colored_polygon(PackedVector2Array([body + Vector2(-3, 5), body + Vector2(3, 5),
        hem + Vector2(4, 1), hem + Vector2(-4, 0)]), coat)
    draw_rect(Rect2(body + Vector2(-2, 1), Vector2(5, 5)), coat)
    draw_rect(Rect2(body + Vector2(-3, 1), Vector2(6, 2)), coat.lightened(0.10))
    draw_rect(Rect2(body + Vector2(2 * facing, 3), Vector2(1, 2)), Color("#93765f"))
    draw_line(body + Vector2(3 * facing, 7), hem + Vector2((3 + absi(stride)) * facing, -2), shade, 2.0)
