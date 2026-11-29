@tool
extends Node3D
## Shared masonry and joinery for the first-person nave.
const PIER_ART := preload("res://worlds/church/assets/building/A09_后景左石柱-v2.png")
const PEW_ART := preload("res://worlds/church/assets/building/家具陈设/F01_左区第1排长椅.png")
const STEP_ART := preload("res://worlds/church/assets/building/A20_祭坛完整石阶-v2.png")
const CAPITAL := 10.8
const BAYS := [Vector2(14.38, -4.00), Vector2(15.87, 6.25), Vector2(16.83, 12.86), Vector2(16.83, 21.5),
	Vector2(16.83, 30.66), Vector2(16.83, 39.83), Vector2(16.83, 49.0)]


func _ready() -> void:
	var limestone := _material(PIER_ART, Color(0.61, 0.72, 0.86))
	var walnut := _material(PEW_ART, Color(0.79, 0.72, 0.65))
	var pier := _pier(limestone)
	for i in BAYS.size():
		var bay: Vector2 = BAYS[i]
		if i == 0:
			_place(_arch(bay.x * 2.0, 9.8, limestone), Vector3(0, CAPITAL, bay.y))
		elif bay.y >= 21.5:
			_place(_arch(bay.x * 2.0, 5.35, limestone), Vector3(0, CAPITAL, bay.y))
		for side in [-1.0, 1.0]:
			var foot := Vector3(bay.x * side, 0, bay.y)
			_place(pier, foot)
			var cylinder := CylinderShape3D.new()
			cylinder.radius = 1.04
			cylinder.height = CAPITAL
			_solid(cylinder, foot + Vector3.UP * CAPITAL * 0.5)
			# Carry the aisle vault into the wall, keeping the central rose open.
			var wall_x: float = 23.04 * side
			_place(_arch(absf(wall_x - foot.x), 5.4, limestone), Vector3((wall_x + foot.x) * .5, CAPITAL, bay.y))
			_place(pier, Vector3(wall_x, 0, bay.y))
			_solid(cylinder, Vector3(wall_x, CAPITAL * .5, bay.y))
			if i + 1 < BAYS.size():
				var following: Vector2 = BAYS[i + 1]
				var next := Vector3(following.x * side, 0, following.y)
				var run := next - foot
				var arcade := _place(_arch(run.length(), 4.6, limestone), (foot + next) * 0.5 + Vector3.UP * CAPITAL)
				arcade.rotation.y = -atan2(run.z, run.x)

	var pew := _pew(walnut)
	var footprint := BoxShape3D.new()
	footprint.size = Vector3(8.5, 1.4, 0.96)
	for original in get_node("../Elements/Pews").get_children():
		_place(pew, original.position)
		_solid(footprint, original.position + Vector3.UP * 0.7)

	_steps(_material(STEP_ART, Color(0.59, 0.72, 0.87)))


func _material(art: Texture2D, tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = art
	mat.albedo_color = tint
	mat.roughness = 0.89
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


func _place(model: Mesh, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = model
	part.position = at
	add_child(part)
	return part


func _solid(shape: Shape3D, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)


func _surface(mat: Material) -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(mat)
	return surface


# UV corners describe a rectangle on the original painted prop, top-left first.
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv: Rect2) -> void:
	var vertices := [a, b, c, d]
	var coords := [uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)]
	var normal := (c - a).cross(b - a).normalized()
	for index in [0, 1, 2, 0, 2, 3]:
		st.set_normal(normal)
		st.set_uv(coords[index])
		st.add_vertex(vertices[index])


func _finish(st: SurfaceTool) -> ArrayMesh:
	st.index()
	return st.commit()


func _pier(mat: Material) -> ArrayMesh:
	var st := _surface(mat)
	# Height, radius and painted V at each change in the carved silhouette.
	var profile := [Vector3(0, 1.25, .947), Vector3(.27, 1.25, .917),
		Vector3(.34, 1.12, .906), Vector3(.93, 1.12, .846), Vector3(1.07, 1.19, .826),
		Vector3(1.23, .98, .807), Vector3(1.39, .90, .777), Vector3(1.57, .82, .743),
		Vector3(9.22, .82, .176), Vector3(9.38, .94, .157), Vector3(9.65, 1.01, .137),
		Vector3(10.27, 1.28, .083), Vector3(10.44, 1.34, .074), Vector3(CAPITAL, 1.34, .044)]
	for j in range(1, profile.size()):
		var lo: Vector3 = profile[j - 1]
		var hi: Vector3 = profile[j]
		for k in 64:
			var a := TAU * k / 64
			var b := TAU * (k + 1) / 64
			var uv := Rect2(.425 + .15 * (k % 16) / 16.0, hi.z, .15 / 16.0, lo.z - hi.z)
			_quad(st, _pier_point(hi, a), _pier_point(hi, b), _pier_point(lo, b), _pier_point(lo, a), uv)
	return _finish(st)


func _pier_point(section: Vector3, angle: float) -> Vector3:
	var radius := section.y * (1.0 + .075 * cos(8.0 * angle))
	return Vector3(cos(angle) * radius, section.x, sin(angle) * radius)


func _arch(span: float, rise: float, mat: Material) -> ArrayMesh:
	var st := _surface(mat)
	# Cross-section through the recessed soffit and the two projecting rolls.
	var profile := [Vector2(-.50, -.53), Vector2(-.50, -.65), Vector2(-.34, -.70),
		Vector2(-.21, -.53), Vector2(-.08, -.54), Vector2(.05, -.69), Vector2(.23, -.65),
		Vector2(.35, -.47), Vector2(.52, -.47), Vector2(.52, .47), Vector2(.35, .47),
		Vector2(.23, .65), Vector2(.05, .69), Vector2(-.08, .54), Vector2(-.21, .53),
		Vector2(-.34, .70), Vector2(-.50, .65)]
	var blocks := maxi(8, roundi(span * .77))
	for side in [-1.0, 1.0]:
		for k in blocks:
			var t0 := float(k) / blocks
			var t1 := float(k + 1) / blocks
			for j in profile.size():
				var p: Vector2 = profile[j]
				var q: Vector2 = profile[(j + 1) % profile.size()]
				var uv := Rect2(.445, .25 + .045 * (k % 7), .067, .043)
				_quad(st, _arch_point(span, rise, side, t0, p), _arch_point(span, rise, side, t0, q),
					_arch_point(span, rise, side, t1, q), _arch_point(span, rise, side, t1, p), uv)
	return _finish(st)


func _arch_point(span: float, rise: float, side: float, t: float, section: Vector2) -> Vector3:
	var angle := t * 1.24
	var width := span * .5 / (1.0 - cos(1.24))
	var height := rise / sin(1.24)
	var along := Vector2(width * sin(angle), height * cos(angle)).normalized()
	var across := Vector2(-along.y, along.x)
	var xy := Vector2(-span * .5 + width * (1.0 - cos(angle)), height * sin(angle)) + across * section.x
	# Mitre both halves on the central vertical plane.
	if is_equal_approx(t, 1.0):
		xy.x = 0
	return Vector3(xy.x * side, xy.y, section.y)


func _box(st: SurfaceTool, center: Vector3, size: Vector3, face: Rect2, edge: Rect2) -> void:
	var l := center - size * .5
	var h := center + size * .5
	var a := Vector3(l.x, h.y, h.z)
	var b := Vector3(h.x, h.y, h.z)
	var c := Vector3(h.x, l.y, h.z)
	var d := Vector3(l.x, l.y, h.z)
	var offset := Vector3.BACK * size.z
	_quad(st, a, b, c, d, face)
	_quad(st, b-offset, a-offset, d-offset, c-offset, face)
	_quad(st, a-offset, b-offset, b, a, edge)
	_quad(st, a-offset, a, d, d-offset, edge)
	_quad(st, b, b-offset, c-offset, c, edge)
	_quad(st, d, c, c-offset, d-offset, edge)


func _pew(mat: Material) -> ArrayMesh:
	var st := _surface(mat)
	var grain := Rect2(.135, .354, .30, .03)
	var rail := Rect2(.13, .297, .74, .045)
	_box(st, Vector3(0, 1.01, .36), Vector3(8.18, .78, .16), Rect2(.111, .32, .778, .198), grain)
	_box(st, Vector3(0, 1.43, .36), Vector3(8.43, .12, .22), rail, grain)
	_box(st, Vector3(0, .59, -.04), Vector3(8.36, .16, .81), rail, grain)
	var velvet := Rect2(.115, .69, .32, .031)
	_box(st, Vector3(0, .69, -.06), Vector3(8.11, .09, .70), velvet, velvet)
	for x in [-4.12, 4.12]:
		_box(st, Vector3(x, .46, 0), Vector3(.21, .92, .83), Rect2(.037, .548, .043, .187), grain)
		_box(st, Vector3(x, .14, 0), Vector3(.30, .23, .96), rail, grain)
		_box(st, Vector3(x, .92, 0), Vector3(.28, .12, .91), rail, grain)
		_box(st, Vector3(x, 1.22, .34), Vector3(.23, .68, .24), Rect2(.057, .309, .034, .125), grain)
		_box(st, Vector3(x, 1.57, .34), Vector3(.31, .10, .31), rail, grain)
		var finial := [Vector2(.13, 1.62), Vector2(.08, 1.67), Vector2(.12, 1.73), Vector2(.085, 1.8), Vector2(.012, 1.88)]
		for j in range(1, finial.size()):
			var low: Vector2 = finial[j - 1]
			var high: Vector2 = finial[j]
			for k in 8:
				var a := Vector3(cos(k * TAU / 8), 0, sin(k * TAU / 8))
				var b := a.rotated(Vector3.UP, -TAU / 8)
				var base := Vector3(x, 0, .34)
				_quad(st, base + a * high.x + Vector3.UP * high.y, base + b * high.x + Vector3.UP * high.y,
					base + b * low.x + Vector3.UP * low.y, base + a * low.x + Vector3.UP * low.y, Rect2(.071, .244, .029, .031))
	return _finish(st)


func _steps(mat: Material) -> void:
	var st := _surface(mat)
	const TOP := 2.3
	const RUN := 3.36
	const BACK := -.23
	for i in 8:
		var height := TOP * (i + 1) / 8.0
		var depth := RUN * (8 - i) / 8.0
		_box(st, Vector3(0, height - TOP / 16.0, BACK + depth * .5),
			Vector3(29.0 - .11 * i, TOP / 8.0, depth), Rect2(.055 + .045 * (i % 2), .56, .84, .087), Rect2(.09, .48, .82, .043))
	# Clad the exposed ends of the existing elevated sanctuary floor.
	_box(st, Vector3(0, TOP * .5 - .02, -4.2), Vector3(29, TOP, 8),
		Rect2(.055, .46, .89, .19), Rect2(.08, .54, .41, .10))
	_place(_finish(st), Vector3.ZERO)
	var ramp := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for x in [-14.15, 14.15]:
		points.append_array([Vector3(x, 0, BACK), Vector3(x, TOP, BACK),
			Vector3(x, TOP, BACK + RUN / 8.0), Vector3(x, 0, BACK + RUN + RUN / 8.0)])
	ramp.points = points
	_solid(ramp, Vector3.ZERO)
