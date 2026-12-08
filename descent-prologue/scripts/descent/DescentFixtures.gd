extends Node2D
## Draw stair treads, platforms and supports from the walkable geometry.

const Layout = preload("res://scripts/descent/DescentLayout.gd")
const LEDGE_FACES := "res://assets/descent/details/ledge_faces.png"
const BRACKETS := {
    "heaven": [Color("#354653"), Color("#839597"), Color("#b7b7a2")],
    "mortal": [Color("#302019"), Color("#75452a"), Color("#b77945")],
    "abyss": [Color("#241923"), Color("#623e4a"), Color("#ad745b")],
}

var _platforms: Array[Rect2] = []
var _walls: Array[Rect2] = []
var _palette: Array
var _gaps: Array[Vector2] = []
var _stepping_stones: Array[Rect2] = []
var _stairs: Array[Rect2] = []
var _balcony := Rect2()
var _realm: String
var _ledge_faces: Texture2D


func build(data: Dictionary) -> void:
    if data["section"] == "S4":
        _balcony = _world_rect(data["ground"][0])
        var deck := Sprite2D.new()
        deck.texture = preload("res://assets/descent/ground/S4.png")
        deck.centered = false
        deck.position = _balcony.position - Vector2(0, deck.texture.get_height() - _balcony.size.y)
        deck.scale.x = _balcony.size.x / deck.texture.get_width()
        deck.z_as_relative = false
        add_child(deck)
        queue_redraw()
        return
    if data["section"] in ["S3", "return"]:
        for tiles: Array in data["ground"]:
            _stairs.append(_world_rect(tiles))
        z_index = -3
        queue_redraw()
        return
    _realm = data["realm"]
    _palette = BRACKETS[_realm]
    _ledge_faces = load(LEDGE_FACES)
    var floor_gap: Vector2 = data.get("floor_gap", Vector2.ZERO)
    if floor_gap != Vector2.ZERO:
        _gaps.append(floor_gap)
    for passage: Dictionary in data.get("passages", []):
        if passage["gap"] != Vector2.ZERO:
            _gaps.append(passage["gap"])
        for step: Rect2i in passage["steps"]:
            _stepping_stones.append(Rect2(step))
    for tiles: Array in data.get("ground", []):
        var platform := _world_rect(tiles)
        if platform.position.y < Layout.FLOOR and platform not in _stepping_stones:
            _platforms.append(platform)
    if _realm == "abyss":
        for tiles: Array in data["walls"]:
            _walls.append(_world_rect(tiles))
    queue_redraw()


func _draw() -> void:
    if _balcony.has_area():
        _draw_balcony_corbels()
        return
    if not _stairs.is_empty():
        _draw_stairs()
        return
    for platform in _platforms:
        _draw_platform(platform)
        var y := platform.end.y
        _draw_bracket(Vector2(platform.position.x + 13, y), 1.0)
        _draw_bracket(Vector2(platform.end.x - 13, y), -1.0)
    for wall in _walls:
        _draw_ironwork(wall)
    for gap in _gaps:
        _draw_chasm_lip(Vector2(gap.x, Layout.FLOOR), -1)
        _draw_chasm_lip(Vector2(gap.y, Layout.FLOOR), 1)
    for step in _stepping_stones:
        _draw_stepping_stone(step)


func _draw_stepping_stone(step: Rect2) -> void:
    var left := step.position
    var right := left + Vector2(step.size.x, 0)
    var base_y := Layout.FLOOR + 78.0
    var dark: Color = _palette[0]
    var face: Color = _palette[1]
    var rim: Color = _palette[2]
    draw_colored_polygon(PackedVector2Array([
        left, left + Vector2(12, -9), right + Vector2(12, -9), right,
    ]), face)
    draw_line(left + Vector2(12, -9), right + Vector2(12, -9), Color(rim, 0.38))
    draw_polygon(PackedVector2Array([
        left, right, Vector2(right.x - 10, base_y), Vector2(left.x + 10, base_y),
    ]), PackedColorArray([face, dark, Color(dark, 0.0), Color(dark, 0.0)]))
    for depth: float in [20, 32, 48, 68]:
        var y := left.y + depth
        var inset := depth * 10.0 / (base_y - left.y)
        draw_line(Vector2(left.x + inset, y), Vector2(right.x - inset, y),
            Color(dark, 1.0 - depth / 100.0))
    _draw_platform(step, true)


func _draw_platform(platform: Rect2, stepping_stone := false) -> void:
    var row := 0
    match _realm:
        "mortal":
            row = 1 if stepping_stone or platform.get_center().x < Layout.ROOM_STRIDE else 2
        "abyss":
            row = 3
    var size := float(Layout.TILE)
    var end_width := 6.0
    var middle := platform.size.x - 2.0 * end_width
    var at := platform.position
    var source_y := row * size
    draw_texture_rect_region(_ledge_faces, Rect2(at, Vector2(end_width, size)),
        Rect2(0, source_y, end_width, size))
    draw_texture_rect_region(_ledge_faces, Rect2(at + Vector2(end_width, 0), Vector2(middle, size)),
        Rect2(end_width, source_y, middle, size))
    draw_texture_rect_region(_ledge_faces, Rect2(at + Vector2(platform.size.x - end_width, 0), Vector2(end_width, size)),
        Rect2(_ledge_faces.get_width() - end_width, source_y, end_width, size))


func _draw_stairs() -> void:
    var material: Texture2D = preload("res://assets/descent/ground/S3.png")
    const TREAD_DEPTH := 6.0
    for step in _stairs:
        var surface := Rect2(step.position - Vector2(0, TREAD_DEPTH),
            step.size + Vector2(0, TREAD_DEPTH))
        var offset := posmod(int(step.position.x), material.get_width() - int(step.size.x) + 1)
        var light := smoothstep(0.0, 640.0, step.get_center().x)
        var tint := Color("#8db5b7").lerp(Color("#ffd3a0"), light)
        draw_texture_rect_region(material, surface, Rect2(Vector2(offset, 0), surface.size), tint)


func _draw_balcony_corbels() -> void:
    for direction in [Vector2.RIGHT, Vector2.LEFT]:
        var x := _balcony.position.x if direction == Vector2.RIGHT else _balcony.end.x
        var at := Vector2(x, _balcony.end.y)
        var corbel := PackedVector2Array([
            at, at + direction * 52, at + direction * 52 + Vector2(0, 6),
            at + direction * 38 + Vector2(0, 9), at + direction * 28 + Vector2(0, 18),
            at + direction * 18 + Vector2(0, 21), at + direction * 18 + Vector2(0, 28),
            at + Vector2(0, 28),
        ])
        draw_colored_polygon(corbel, Color("#576878"))
        draw_line(at + Vector2(0, 1), at + direction * 51 + Vector2(0, 1), Color("#9fa59e"), 2)
        draw_line(at + Vector2(0, 8), at + direction * 38 + Vector2(0, 8), Color("#354452"), 2)


func _draw_chasm_lip(edge: Vector2, inward: int) -> void:
    var recess := -inward * 18.0
    var back := edge + Vector2(recess, -18)
    var stone: Color = _palette[1].darkened(0.24)
    var face := PackedVector2Array([edge, back, back + Vector2(0, 98), edge + Vector2(0, 80)])
    draw_polygon(face, PackedColorArray([stone, stone.darkened(0.45),
        Color(stone.darkened(0.65), 0.0), stone.darkened(0.73)]))
    for depth in [6, 13, 22, 36, 51, 70]:
        var offset := Vector2(0, depth)
        draw_line(edge + offset, back + offset, Color(_palette[0], 0.63))
    draw_line(edge, back, Color(_palette[2], 0.67))
    draw_line(edge, edge + Vector2(0, 25), Color(_palette[2], 0.65))


func _draw_bracket(at: Vector2, direction: float) -> void:
    var outer := Vector2(direction * 23, 0)
    var heel := Vector2(direction * 6, 20)
    draw_colored_polygon(PackedVector2Array([at, at + outer, at + outer * 0.76 + Vector2(0, 5),
        at + heel, at + Vector2(0, 20)]), _palette[0])
    draw_colored_polygon(PackedVector2Array([at + Vector2(direction * 3, 1),
        at + outer - Vector2(direction * 5, 0), at + heel - Vector2(0, 4)]), _palette[1])
    draw_rect(Rect2(at + Vector2(minf(direction * 5, 0), 2), Vector2(5, 2)), _palette[2])


func _draw_ironwork(wall: Rect2) -> void:
    for offset: float in [2.0, wall.size.x - 6.0]:
        draw_rect(Rect2(wall.position + Vector2(offset, 4), Vector2(4, wall.size.y - 4)), Color("#2c2029"))
        draw_rect(Rect2(wall.position + Vector2(offset, 4), Vector2(1, wall.size.y - 4)), Color("#896158"))
    for y in range(int(wall.position.y) + 13, int(wall.end.y), 24):
        draw_rect(Rect2(wall.position.x, y, wall.size.x, 5), Color("#34252a"))
        draw_rect(Rect2(wall.position.x, y, wall.size.x, 1), Color("#9b6b53"))
        for x: float in [wall.position.x + 3, wall.end.x - 5]:
            draw_rect(Rect2(x, y + 2, 2, 2), Color("#c0805c"))
    draw_rect(Rect2(wall.position, Vector2(wall.size.x, 4)), Color("#77544e"))


func _world_rect(tiles: Array) -> Rect2:
    var size := Layout.TILE
    return Rect2(tiles[0] * size, tiles[1] * size, tiles[2] * size, tiles[3] * size)
