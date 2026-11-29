@tool
extends StaticBody3D
## A semicircular ambulatory, sprung from the two openings beside the sanctuary.
const CENTER_Z := -5.75
const R := 18.85
const HALF_WIDTH := 2.55
const SPRING := 3.85
const BAYS := 14
const SEGMENTS := BAYS * 4
const BELL_TOWER_BAY := 6
const LIMESTONE := preload("res://shaders/chapel_limestone.gdshader")
const WINDOWS := [
	preload("res://worlds/church/assets/building/A11_后墙左彩窗.png"),
	preload("res://worlds/church/assets/building/A12_后墙中央彩窗.png"),
	preload("res://worlds/church/assets/building/A13_后墙右彩窗.png")
]
const GLASS_BOUNDS := [Rect2(252,10,383,1698), Rect2(204,39,479,1692), Rect2(240,48,408,1664)]

var surfaces: Dictionary = {}
var materials: Dictionary = {}
var collision_faces := PackedVector3Array()


func _ready() -> void:
	_surface("Ivory ashlar", Color("#f2f0ed"), Vector2(1.95, .84), .13)
	_surface("Paving", Color("#8c98a8"), Vector2(1.1, .82), .16, .85)
	_surface("Vault", Color("#e3dcd0"), Vector2(1.2, .54), .10)
	_surface("Mouldings", Color("#c3b8a4"), Vector2(1.1, .58), .075)
	_surface("Brass", Color("#ba9b61"), Vector2(4, 4), .03)
	_surface("Sanctuary limestone", Color("#d9ccba"), Vector2(1.95, .84), .10)
	materials["Sanctuary limestone"].set_shader_parameter("apse_wash", true)
	_facade()
	for i in SEGMENTS:
		var a := PI * i / SEGMENTS
		var b := PI * (i + 1) / SEGMENTS
		_band("Paving", a, b, R - HALF_WIDTH, .026, R + HALF_WIDTH, .026, true)
		for side in [-1.0, 1.0]:
			var r: float = R + side * HALF_WIDTH
			var tower_opening: bool = side > 0 and floori(i / 4.0) == BELL_TOWER_BAY
			var sill := 3.44 if tower_opening else .02
			_band("Ivory ashlar", a, b, r, sill, r, SPRING, true)
			for h in [.30, .43, 3.64, 3.80]:
				if h < sill:
					continue
				_band("Mouldings", a, b, r - side * .075, h - .05, r - side * .075, h + .05)
				_band("Mouldings", a, b, r, h + .10, r - side * .075, h + .05)
			for inset in [.38, .50]:
				var line_r: float = r - side * inset
				_band("Brass", a, b, line_r, .032, line_r + .028, .032)
		for j in 20:
			var v0 := PI * j / 20
			var v1 := PI * (j + 1) / 20
			_band("Vault", a, b, R + cos(v0)*HALF_WIDTH, SPRING + sin(v0)*HALF_WIDTH,
				R + cos(v1)*HALF_WIDTH, SPRING + sin(v1)*HALF_WIDTH, true, v0*HALF_WIDTH, v1*HALF_WIDTH)
	for k in range(BAYS + 1):
		var theta := PI * k / BAYS
		_rib(theta)
		if k < BAYS and k != BELL_TOWER_BAY:
			_window(PI * (k + .5) / BAYS, k)
	_flush()


func _surface(label: String, color: Color, course: Vector2, joints: float, glass := 0.0) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = LIMESTONE
	mat.set_shader_parameter("stone", color)
	mat.set_shader_parameter("stone_detail", preload("res://assets/ground/T01_floor_stone.png"))
	mat.set_shader_parameter("lancet", WINDOWS[0])
	mat.set_shader_parameter("course", course)
	mat.set_shader_parameter("joint_strength", joints)
	mat.set_shader_parameter("glass_light", glass)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	surfaces[label] = st
	materials[label] = mat


func _quad(label: String, pts: PackedVector3Array, uv: PackedVector2Array, solid := false) -> void:
	var st: SurfaceTool = surfaces[label]
	var normal := (pts[2]-pts[0]).cross(pts[1]-pts[0]).normalized()
	for i in [0,1,2,0,2,3]:
		st.set_normal(normal)
		st.set_uv(uv[i])
		st.add_vertex(pts[i])
		if solid:
			collision_faces.append(pts[i])


func _ring(t: float, r: float, h: float) -> Vector3:
	return Vector3(r*cos(t), h, CENTER_Z-r*sin(t))


func _band(label: String, a: float, b: float, r0: float, h0: float, r1: float, h1: float,
		solid := false, v0 := -1.0, v1 := -1.0) -> void:
	if v0 < 0:
		v0 = r0 - R + HALF_WIDTH if is_equal_approx(h0,h1) else h0
		v1 = r1 - R + HALF_WIDTH if is_equal_approx(h0,h1) else h1
	_quad(label, [_ring(a,r0,h0), _ring(b,r0,h0), _ring(b,r1,h1), _ring(a,r1,h1)],
		[Vector2(a*R,v0), Vector2(b*R,v0), Vector2(b*R,v1), Vector2(a*R,v1)], solid)


func _rib(t: float) -> void:
	# Swept, stepped archivolt with a narrow gilt bead at the springing.
	for j in 24:
		var a := PI * j / 24
		var b := PI * (j + 1) / 24
		var section := [Vector2(-.18,.025),Vector2(-.18,.11),Vector2(-.095,.11),
			Vector2(-.07,.19),Vector2(.07,.19),Vector2(.095,.11),Vector2(.18,.11),Vector2(.18,.025)]
		for n in range(section.size()-1):
			var p: Vector2 = section[n]
			var q: Vector2 = section[n+1]
			var pts := PackedVector3Array()
			for pair: Vector2 in [Vector2(a,0),Vector2(b,0),Vector2(b,1),Vector2(a,1)]:
				var v := p if pair.y == 0 else q
				var radius := HALF_WIDTH-v.y
				pts.append(_ring(t+v.x/R, R+cos(pair.x)*radius, SPRING+sin(pair.x)*radius))
			_quad("Mouldings",pts,[Vector2(a*HALF_WIDTH,p.x),Vector2(b*HALF_WIDTH,p.x),
				Vector2(b*HALF_WIDTH,q.x),Vector2(a*HALF_WIDTH,q.x)])
	for side in [-1.0,1.0]:
		var r: float = R + side*(HALF_WIDTH-.075)
		var post := _box(Vector3(.29,SPRING,.20), _ring(t,r,SPRING*.5), "Mouldings")
		post.rotation.y = t + PI*.5
		var cap := _box(Vector3(.48,.18,.32),_ring(t,r,SPRING-.10),"Brass")
		cap.rotation.y = post.rotation.y


func _box(size: Vector3, at: Vector3, label: String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = materials[label]
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = at
	add_child(piece)
	return piece


func _window(t: float, index: int) -> void:
	var s := Sprite3D.new()
	var kind := index % WINDOWS.size()
	s.texture = WINDOWS[kind]
	s.region_enabled = true
	s.region_rect = GLASS_BOUNDS[kind]
	s.pixel_size = 3.10 / s.region_rect.size.y
	s.scale.x = 1.6
	s.position = _ring(t,R+HALF_WIDTH-.11,2.04)
	s.rotation.y = t - PI*.5
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	if index % 2 == 0:
		var light := OmniLight3D.new()
		light.light_color = Color("#ffe6b9") if index % 4 == 0 else Color("#cbdfff")
		light.light_energy = 1.0
		light.omni_range = 8.5
		light.position = _ring(t,R+.65,3.1)
		add_child(light)


func _facade() -> void:
	# Use the same barrel profile for the passage and both actual wall openings.
	var cuts: Array[float] = [-23.4,-13.4,-10.0,-7.0,-3.4,0.0,3.4,7.0,10.0,13.4,23.4]
	for side in [-1.0,1.0]:
		for j in range(21):
			cuts.append(side * (R + HALF_WIDTH * cos(PI*j/20)))
	cuts.sort()
	for i in range(cuts.size()-1):
		var a := cuts[i]
		var b := cuts[i+1]
		var doorway := absf(absf((a+b)*.5)-R) < HALF_WIDTH
		var bottom_a := _opening(a) if doorway else 0.0
		var bottom_b := _opening(b) if doorway else 0.0
		var pts := PackedVector3Array([_wall(a,bottom_a),_wall(a,_crown(a)),_wall(b,_crown(b)),_wall(b,bottom_b)])
		var uv := PackedVector2Array()
		for v in pts:
			uv.append(Vector2(v.x,v.y))
		_quad("Sanctuary limestone",pts,uv,true)
	# Set out the window bays with projecting pilasters and a moulded sill.
	for x in [-12.0,-3.48,3.48,12.0]:
		var z := _wall(x,0).z+.06
		var h := _crown(x)-.32
		_box(Vector3(.49,h,.23),Vector3(x,h*.5,z),"Sanctuary limestone")
		_box(Vector3(.32,h-.75,.29),Vector3(x,h*.5,z+.04),"Sanctuary limestone")
		_box(Vector3(.77,.22,.42),Vector3(x,h-.08,z+.02),"Sanctuary limestone")
	for y in [2.56,7.96,8.16]:
		_box(Vector3(23.8,.12,.40),Vector3(0,y,_wall(0,0).z+.04),"Sanctuary limestone")


func _opening(x: float) -> float:
	return SPRING + sqrt(maxf(0.0, HALF_WIDTH*HALF_WIDTH - pow(absf(x)-R,2)))


func _crown(x: float) -> float:
	return 16.55 + 4.12 * (1.0 - smoothstep(0,14.8,absf(x)))


func _wall(x: float, y: float) -> Vector3:
	return Vector3(x,y,lerpf(-3.68,CENTER_Z,smoothstep(12.0,16.1,absf(x))))


func _flush() -> void:
	var model := ArrayMesh.new()
	for label in surfaces:
		var st: SurfaceTool = surfaces[label]
		st.index()
		st.commit(model)
		model.surface_set_name(model.get_surface_count()-1,label)
	var instance := MeshInstance3D.new()
	instance.mesh = model
	add_child(instance)
	var solid := ConcavePolygonShape3D.new()
	solid.backface_collision = true
	solid.set_faces(collision_faces)
	var collider := CollisionShape3D.new()
	collider.shape = solid
	add_child(collider)
