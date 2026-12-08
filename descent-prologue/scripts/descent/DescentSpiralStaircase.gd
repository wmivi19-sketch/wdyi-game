extends Node2D
## Project a continuous helix into the 2D level and follow it through the tight turns.

const PITCH := 0.20
const TREAD_DEPTH := 76.0
const TREAD_RISE := 5.6
const CURVE_SUBDIVISIONS := 4
const RAIL_HEIGHT := 25.0
const PATH_ATTACH_DISTANCE_SQUARED := 100.0
const STONE_SHADER := preload("res://scripts/descent/SpiralStairMaterial.gdshader")
const UPPER_MASONRY := preload("res://assets/descent/details/stone_heaven.png")
const LOWER_MASONRY := preload("res://assets/descent/details/stone_abyss.png")
const Constants = preload("res://scripts/utils/Constants.gd")
const Layout = preload("res://scripts/descent/DescentLayout.gd")
const HALF_TURNS := Layout.SHAFT_TURNS * 2

enum Finish { STONE, NOSING, METAL, MASONRY, TREAD }

var _surface: SurfaceTool
var _view_size: Vector2
var _marble: bool
var _stone: Color
var _moulding: Color
var _rail: Color
var _body: StaticBody2D
var _player: CharacterBody2D
var _foot_offset := 0.0
var _viewport: SubViewport
var _material: ShaderMaterial
var _walk_segments: Array[Array] = []
var _mesh_section := 0
var _highlighted_section := -1
var _last_feet := Vector2.INF
var _was_on_floor := false
var _column_reveal := Vector2(9999, 9999)
var _walk_curve := Curve2D.new()
var _walk_length := 0.0
var _walk_offset := -1.0


func build(data: Dictionary, player: CharacterBody2D = null) -> void:
    _view_size = Vector2(data["width"], data["height"])
    _marble = data["material"] == "heaven"
    _stone = Color("#c9c2ab") if _marble else Color("#716161")
    _moulding = Color("#b3a483") if _marble else Color("#634749")
    _rail = Color("#ba9562") if _marble else Color("#654a47")
    _player = player
    set_process(_player != null)
    if _player:
        var shape := _player.get_node("CollisionShape2D") as CollisionShape2D
        _foot_offset = shape.position.y + (shape.shape as RectangleShape2D).size.y * 0.5
    _body = StaticBody2D.new()
    _body.collision_layer = Constants.GROUND
    _body.collision_mask = 0
    add_child(_body)

    _surface = SurfaceTool.new()
    _surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    _add_pier()
    _mesh_section = HALF_TURNS
    _add_deck(Layout.SHAFT_ENTRY, true)
    _mesh_section = HALF_TURNS + 1
    _add_deck(Layout.SHAFT_FLOOR, false)
    _add_helix()
    _surface.index()
    _show_mesh(_surface.commit())
    if _player:
        _player.ground_motion = _follow_helix
        var feet := _player_feet()
        if feet.y > Layout.SHAFT_ENTRY.position.y + 5.0 and feet.y < Layout.SHAFT_FLOOR.position.y - 8.0:
            # Saves from the former mid-shaft decks resume on the nearest turn.
            _walk_offset = _walk_curve.get_closest_offset(feet)
            _player.global_position = to_global(_walk_curve.sample_baked(_walk_offset)) - Vector2(0, _foot_offset)
            _player.camera.reset_smoothing()


func _player_feet() -> Vector2:
    return to_local(_player.global_position + Vector2(0, _foot_offset))


func _follow_helix(direction: float, delta: float, grounded: bool, may_attach: bool) -> bool:
    if not may_attach:
        _walk_offset = -1.0
        return false
    var feet := _player_feet()
    if _walk_offset >= 0.0 and feet.distance_squared_to(_walk_curve.sample_baked(_walk_offset)) > PATH_ATTACH_DISTANCE_SQUARED:
        _walk_offset = -1.0
    if _walk_offset < 0.0:
        if not grounded or feet.y >= Layout.SHAFT_FLOOR.position.y - 8.0:
            return false
        var offset := _walk_curve.get_closest_offset(feet)
        if feet.distance_squared_to(_walk_curve.sample_baked(offset)) > PATH_ATTACH_DISTANCE_SQUARED:
            return false
        if offset < 1.0 and direction <= 0.0:
            return false
        _walk_offset = offset

    if (_walk_offset <= 0.0 and direction < 0.0) or (_walk_offset >= _walk_length and direction > 0.0):
        _walk_offset = -1.0
        return false

    var travel := direction * float(_player.tuning["speed"]) * delta
    _walk_offset = clampf(_walk_offset + travel, 0.0, _walk_length)
    var next_feet := _walk_curve.sample_baked(_walk_offset)
    var shift := next_feet - feet
    if absf(shift.x) > 0.03:
        _player.facing = signf(shift.x)
    _player.global_position = to_global(next_feet) - Vector2(0, _foot_offset)
    _player.velocity = Vector2(_player.facing * absf(travel) / delta, 0)
    if _walk_offset >= _walk_length:
        _walk_offset = -1.0
    return true


func _process(_delta: float) -> void:
    var feet := _player_feet()
    var on_floor: bool = _player.is_grounded()
    if feet.distance_squared_to(_last_feet) < 1.0 and on_floor == _was_on_floor:
        return
    _last_feet = feet
    _was_on_floor = on_floor
    var redraw := false
    if on_floor:
        var section := _section_at(feet)
        if section != _highlighted_section:
            _highlighted_section = section
            _material.set_shader_parameter("highlighted_section", float(section))
            redraw = true
    var reveal := Vector2(9999, 9999)
    var shaft_x := feet.x - _view_size.x * 0.5
    if _highlighted_section < HALF_TURNS and _highlighted_section % 2 == 1 and absf(shaft_x) < 68.0:
        reveal = Vector2(shaft_x, _view_size.y * 0.5 - feet.y).snapped(Vector2(3, 3))
    if reveal != _column_reveal:
        _column_reveal = reveal
        _material.set_shader_parameter("column_reveal", reveal)
        redraw = true
    if redraw:
        _viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _section_at(feet: Vector2) -> int:
    var closest_section := -1
    var closest_distance := INF
    for segment: Array in _walk_segments:
        var distance := feet.distance_squared_to(Geometry2D.get_closest_point_to_segment(feet, segment[0], segment[1]))
        if distance < closest_distance:
            closest_distance = distance
            closest_section = segment[2]
    return closest_section


func _add_deck(landing: Rect2, entrance: bool) -> void:
    var start := landing.position
    var finish := Vector2(landing.end.x, start.y)
    _add_walk_surface(start, finish)
    var height := _height_at(start.y, 0.0)
    var left := Vector4(start.x, height, 0.0, PI * 0.5)
    var right := Vector4(finish.x, height, 0.0, PI * 0.5)
    var panels := ceili(landing.size.x / 39.0)
    for panel in panels:
        var a := left.lerp(right, float(panel) / panels)
        var b := left.lerp(right, float(panel + 1) / panels)
        _tread(a, b, 6.0, _stone.darkened(0.033 * (panel % 4)))
    _deck_fascia([left, right], landing.size.y + 6.0, _moulding)
    if not entrance:
        return

    # Leave the arrival doorway open between newels.
    _landing_rail(start.x + 8.0, 43.0, height)
    _landing_rail(101.0, finish.x - 4.0, height)

    for fraction: float in [0.25, 0.76]:
        var x := lerpf(start.x, finish.x, fraction)
        var corbel := [Vector4(x - 10.0, height - 13.0, 0, PI * 0.5),
            Vector4(x + 10.0, height - 13.0, 0, PI * 0.5)]
        var profile := PackedVector2Array([
            Vector2(0.10, 0), Vector2(0.91, 0), Vector2(0.91, -7), Vector2(0.75, -9),
            Vector2(0.66, -19), Vector2(0.42, -29), Vector2(0.10, -32),
        ])
        _sweep(corbel, profile, _stone.darkened(0.46), [0.12, 0.12, 0.01, 0.28, 0.40, 0.49, 0.53],
            Finish.MASONRY)


func _add_helix() -> void:
    var height := Layout.SHAFT_FLOOR.position.y - Layout.SHAFT_ENTRY.position.y
    var steps_per_half := ceili(height / HALF_TURNS / TREAD_RISE)
    var steps := steps_per_half * HALF_TURNS
    var divisions := steps * CURVE_SUBDIVISIONS
    var course: Array[Vector4] = []
    for index in range(divisions + 1):
        var section := _helix_section(float(index) / divisions)
        course.append(section)
        _walk_curve.add_point(_project_section(section))
        if index > 0 and index % CURVE_SUBDIVISIONS == 0:
            _mesh_section = floori(float(index - 1) / (steps_per_half * CURVE_SUBDIVISIONS))
            _add_walk_surface(_project_section(course[index - CURVE_SUBDIVISIONS]), _project_section(course[index]))
    _walk_length = _walk_curve.get_baked_length()
    _deck_fascia(course, 17.0 if _marble else 19.0, _moulding)

    var inner := 0.12
    for index in HALF_TURNS:
        var bracket := _helix_section((index + 0.5) / HALF_TURNS)
        _beam(_profile_point(bracket, Vector2(inner, -15.0)),
            Vector3(bracket.x, bracket.y - 42.0, 0.0), 18.0, _moulding.darkened(0.48), Finish.MASONRY)
    for index in steps:
        _mesh_section = floori(float(index) / steps_per_half)
        var a := course[index * CURVE_SUBDIVISIONS]
        var b := course[(index + 1) * CURVE_SUBDIVISIONS]
        var thickness := maxf(a.y - b.y + 4.0, 8.0)
        a.y = (a.y + b.y) * 0.5
        b.y = a.y
        var variation := posmod(index * 13, 7) * 0.016
        var shade := 0.13 if _mesh_section % 2 == 1 else 0.0
        _tread(a, b, thickness, _stone.darkened(variation + shade))

    var railing: Array[Vector4] = []
    var rail_length := TAU * Layout.SHAFT_TURNS * (Layout.SHAFT_RADIUS - TREAD_DEPTH * 0.38)
    var panels := ceili(rail_length / (16.0 if _marble else 19.0))
    var rail_divisions := panels * CURVE_SUBDIVISIONS
    for index in range(rail_divisions + 1):
        var section := _helix_section(float(index) / rail_divisions)
        var foot := _profile_point(section, Vector2(inner, 0.0))
        railing.append(Vector4(foot.x, foot.y, foot.z, section.w))
    _add_railing(railing, CURVE_SUBDIVISIONS, _rail)


func _helix_section(t: float) -> Vector4:
    var angle := TAU * Layout.SHAFT_TURNS * t
    var radial := Vector2(-cos(angle), sin(angle))
    var offset := radial * Layout.SHAFT_RADIUS
    # Give the right turn more vertical separation where the near and far arcs overlap on screen.
    var right := (radial.x + 1.0) * 0.5
    var drop := lerpf(Layout.SHAFT_ENTRY.position.y, Layout.SHAFT_FLOOR.position.y, t)
    drop -= radial.y * right * right * 32.0
    var height := _height_at(drop, 0.0)
    return Vector4(_view_size.x * 0.5 + offset.x, height, offset.y, radial.angle())


func _project_section(section: Vector4) -> Vector2:
    return Vector2(section.x, _view_size.y * 0.5 - cos(PITCH) * section.y + sin(PITCH) * section.z)


func _height_at(screen_y: float, depth: float) -> float:
    return (_view_size.y * 0.5 - screen_y + sin(PITCH) * depth) / cos(PITCH)


func _add_walk_surface(start: Vector2, finish: Vector2) -> void:
    if start.x > finish.x:
        var swap := start
        start = finish
        finish = swap
    _walk_segments.append([start, finish, _mesh_section])
    # The collision follows the tread nosings so the actor walks up the modeled steps.
    var floor := CollisionPolygon2D.new()
    floor.one_way_collision = true
    floor.one_way_collision_margin = 3.0
    floor.polygon = PackedVector2Array([start, finish, finish + Vector2(0, 12), start + Vector2(0, 12)])
    _body.add_child(floor)


func _add_pier() -> void:
    _mesh_section = -4
    var center := Vector3(_view_size.x * 0.5, 0, 0)
    var radius := 25.0 if _marble else 29.0
    var stone := Color("#5f6960") if _marble else Color("#46313e")
    var top := _view_size.y * 0.5 + 80.0
    var bottom := -top
    _band(center, PackedVector2Array([Vector2(radius, bottom), Vector2(radius, top)]),
        16, stone, Finish.MASONRY)
    for height in range(-310, 360, 108):
        var collar := Vector3(center.x, height, center.z)
        _band(collar, PackedVector2Array([
            Vector2(radius, -9), Vector2(radius + 6, -6), Vector2(radius + 6, -3),
            Vector2(radius + 3, 0), Vector2(radius + 3, 5), Vector2(radius + 7, 6),
            Vector2(radius + 7, 8), Vector2(radius, 11),
        ]), 16, stone.lightened(0.08))


func _deck_fascia(course: Array, drop: float, color: Color) -> void:
    # The continuous fascia tucks under the individual nosings, with a recessed ashlar course
    # between the two carved edges of the slab.
    var profile := PackedVector2Array([
        Vector2(0.06, -5), Vector2(0.94, -5), Vector2(0.98, -8), Vector2(0.98, -10),
        Vector2(0.94, -12), Vector2(0.94, 4.0 - drop), Vector2(0.91, 2.0 - drop),
        Vector2(0.91, -drop), Vector2(0.09, -drop), Vector2(0.06, 4.0 - drop),
    ])
    _sweep(course, profile, color, [0.22, 0.05, -0.10, 0.46, 0.26, 0.04, 0.37, 0.63, 0.56, 0.49],
        Finish.MASONRY, 4)


func _profile_point(section: Vector4, profile: Vector2) -> Vector3:
    # The first three components are the center of the section; w is its angle in the shaft.
    var width := TREAD_DEPTH * (profile.x - 0.5)
    return Vector3(section.x + cos(section.w) * width, section.y + profile.y,
        section.z + sin(section.w) * width)


func _sweep(course: Array, profile: PackedVector2Array, color: Color, shade: Array,
        finish := Finish.STONE, textured_edge := -1) -> void:
    for index in range(1, course.size()):
        for edge in profile.size():
            var a := profile[edge]
            var b := profile[(edge + 1) % profile.size()]
            var tone: float = shade[edge]
            var tint := color.darkened(tone) if tone >= 0.0 else color.lightened(-tone)
            var face_finish := finish if textured_edge == -1 or textured_edge == edge else Finish.STONE
            _quad(_profile_point(course[index - 1], a), _profile_point(course[index], a),
                _profile_point(course[index], b), _profile_point(course[index - 1], b),
                tint, face_finish)
    # Cap the profile as a fan around its interior.
    var center := Vector2.ZERO
    for point in profile:
        center += point
    center /= profile.size()
    for end: Vector4 in [course.front(), course.back()]:
        var hub := _profile_point(end, center)
        for edge in profile.size():
            _triangle(hub, _profile_point(end, profile[edge]),
                _profile_point(end, profile[(edge + 1) % profile.size()]), color.darkened(0.34), finish)


func _tread(a: Vector4, b: Vector4, thickness: float, color: Color) -> void:
    var boundary := PackedVector3Array([
        _profile_point(a, Vector2(0.0, 0)), _profile_point(b, Vector2(0.0, 0)),
        _profile_point(b, Vector2(1.0, 0)), _profile_point(a, Vector2(1.0, 0)),
    ])
    var along := minf(0.8 / Vector2(a.x - b.x, a.z - b.z).length(), 0.20)
    var across := 1.1 / TREAD_DEPTH
    var back_a := boundary[0].lerp(boundary[3], across)
    var back_b := boundary[1].lerp(boundary[2], across)
    var front_a := boundary[3].lerp(boundary[0], across)
    var front_b := boundary[2].lerp(boundary[1], across)
    var inset := PackedVector3Array([back_a.lerp(back_b, along), back_b.lerp(back_a, along),
        front_b.lerp(front_a, along), front_a.lerp(front_b, along)])
    _quad(inset[0], inset[1], inset[2], inset[3], color, Finish.TREAD)
    var drop := Vector3.DOWN * thickness
    var bevel := Vector3.DOWN * 1.7
    var fascia := [0.52, 0.37, 0.35, 0.30]
    for edge in 4:
        var next := (edge + 1) % 4
        var front := edge == 2 or edge == 0
        _quad(inset[edge], inset[next], boundary[next] + bevel, boundary[edge] + bevel,
            color.lightened(0.16) if front else color.darkened(0.21), Finish.NOSING if front else Finish.STONE)
        _quad(boundary[edge] + bevel, boundary[next] + bevel, boundary[next] + drop,
            boundary[edge] + drop, color.darkened(fascia[edge]))
    _quad(boundary[0] + drop, boundary[1] + drop, boundary[2] + drop, boundary[3] + drop, color.darkened(0.58))


func _landing_rail(left: float, right: float, y: float) -> void:
    var railing: Array[Vector4] = []
    var panels := ceili((right - left) / (16.0 if _marble else 19.0))
    for index in range(panels + 1):
        var x := lerpf(left, right, float(index) / panels)
        railing.append(Vector4(x, y, -TREAD_DEPTH * 0.38, PI * 0.5))
    _add_railing(railing, 1, _rail)


func _add_railing(rail_course: Array[Vector4], post_interval: int, metal: Color) -> void:
    for index in range(0, rail_course.size(), post_interval):
        var foot := _profile_point(rail_course[index], Vector2(0.5, 0.0))
        var newel := index == 0 or index == rail_course.size() - 1
        if _marble:
            var width_scale := 1.36 if newel else 1.0
            var tint := metal if newel else metal.lerp(_stone, 0.27)
            _band(foot, PackedVector2Array([
                Vector2(3.5 * width_scale, 0), Vector2(3.5 * width_scale, 3), Vector2(2.0 * width_scale, 4),
                Vector2(2.7 * width_scale, 8), Vector2(2.6 * width_scale, 11), Vector2(1.45 * width_scale, 17),
                Vector2(1.45 * width_scale, 21), Vector2(2.6 * width_scale, 23), Vector2(2.6 * width_scale, RAIL_HEIGHT),
            ]), 6, tint, Finish.METAL)
        else:
            var width := 3.3 if newel else 2.0
            _beam(foot, foot + Vector3.UP * RAIL_HEIGHT, width, metal, Finish.METAL)
            if index > 0:
                var previous := _profile_point(rail_course[index - post_interval], Vector2(0.5, 0.0))
                var peak := previous.lerp(foot, 0.5) + Vector3.UP * 22.0
                var left := previous + Vector3.UP * 9.0
                var right := foot + Vector3.UP * 9.0
                var shoulder := (foot - previous) * 0.08
                var left_shoulder := left.lerp(peak, 0.55) - shoulder
                var right_shoulder := right.lerp(peak, 0.55) + shoulder
                var iron := metal.lightened(0.07)
                _beam(left, left_shoulder, 1.6, iron, Finish.METAL)
                _beam(right, right_shoulder, 1.6, iron, Finish.METAL)
                _beam(left_shoulder, peak, 1.6, iron, Finish.METAL)
                _beam(right_shoulder, peak, 1.6, iron, Finish.METAL)
        if newel:
            _band(foot, PackedVector2Array([
                Vector2(4, 23), Vector2(4, 26), Vector2(2.7, 28),
                Vector2(2.7, 30), Vector2(0, 32 if _marble else 34),
            ]), 6, metal.lightened(0.08), Finish.METAL)
    _sweep(rail_course, PackedVector2Array([
        Vector2(0.468, RAIL_HEIGHT - 1.5), Vector2(0.467, RAIL_HEIGHT + 0.5),
        Vector2(0.483, RAIL_HEIGHT + 2.0), Vector2(0.517, RAIL_HEIGHT + 2.0),
        Vector2(0.533, RAIL_HEIGHT + 0.5), Vector2(0.532, RAIL_HEIGHT - 1.5),
    ]), metal, [0.34, 0.13, -0.13, -0.04, 0.20, 0.47], Finish.METAL)
    _sweep(rail_course, PackedVector2Array([
        Vector2(0.48, 4.5), Vector2(0.48, 6.5), Vector2(0.52, 6.5), Vector2(0.52, 4.5),
    ]), metal.darkened(0.20), [0.35, -0.12, 0.14, 0.43], Finish.METAL)


func _band(center: Vector3, profile: PackedVector2Array, sides: int, color: Color,
        finish := Finish.STONE) -> void:
    for side in sides:
        var angle := TAU * side / sides
        var next := TAU * (side + 1) / sides
        var a := Vector3(cos(angle), 0, sin(angle))
        var b := Vector3(cos(next), 0, sin(next))
        var lit := clampf((a + b).dot(Vector3(-0.38, 0, 0.27)), -0.65, 0.65)
        var tint := color.darkened(0.23 - 0.30 * lit)
        for row in range(1, profile.size()):
            var lower := profile[row - 1]
            var upper := profile[row]
            var face := tint.lightened(0.17) if upper.x < lower.x else tint
            _quad(center + a * lower.x + Vector3.UP * lower.y,
                center + b * lower.x + Vector3.UP * lower.y,
                center + b * upper.x + Vector3.UP * upper.y,
                center + a * upper.x + Vector3.UP * upper.y, face, finish)


func _beam(from: Vector3, to: Vector3, width: float, color: Color, finish := Finish.STONE) -> void:
    var axis := (to - from).normalized()
    var reference := Vector3.UP if absf(axis.y) < 0.9 else Vector3.FORWARD
    var side := axis.cross(reference).normalized() * width * 0.5
    var face := side.cross(axis).normalized() * width * 0.5
    var offsets := [side + face, -side + face, -side - face, side - face]
    for index in 4:
        var a: Vector3 = offsets[index]
        var b: Vector3 = offsets[(index + 1) % 4]
        _quad(from + a, to + a, to + b, from + b, color.darkened(index * 0.11), finish)
    _quad(from + offsets[0], from + offsets[1], from + offsets[2], from + offsets[3],
        color.darkened(0.3), finish)
    _quad(to + offsets[0], to + offsets[1], to + offsets[2], to + offsets[3], color, finish)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, finish := Finish.STONE) -> void:
    _triangle(a, b, c, color, finish)
    _triangle(a, c, d, color, finish)


func _triangle(a: Vector3, b: Vector3, c: Vector3, color: Color, finish: Finish) -> void:
    for point: Vector3 in [a, b, c]:
        _surface.set_color(color)
        _surface.set_uv(Vector2(_mesh_section, finish))
        _surface.add_vertex(point - Vector3(_view_size.x * 0.5, 0, 0))


func _show_mesh(mesh: ArrayMesh) -> void:
    _viewport = SubViewport.new()
    _viewport.size = Vector2i(_view_size)
    _viewport.own_world_3d = true
    _viewport.transparent_bg = true
    _viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
    add_child(_viewport)

    var model := MeshInstance3D.new()
    model.name = "SpiralStaircase"
    model.mesh = mesh
    _material = ShaderMaterial.new()
    _material.shader = STONE_SHADER
    _material.set_shader_parameter("marble", _marble)
    _material.set_shader_parameter("masonry", UPPER_MASONRY if _marble else LOWER_MASONRY)
    _material.set_shader_parameter("camera_pitch", Vector2(cos(PITCH), sin(PITCH)))
    model.material_override = _material
    _viewport.add_child(model)

    var camera := Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.keep_aspect = Camera3D.KEEP_HEIGHT
    camera.size = _view_size.y
    camera.position = Vector3(0, sin(PITCH), cos(PITCH)) * 900.0
    camera.rotation.x = -PITCH
    _viewport.add_child(camera)
    camera.current = true

    var art := Sprite2D.new()
    art.centered = false
    art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    art.texture = _viewport.get_texture()
    add_child(art)
