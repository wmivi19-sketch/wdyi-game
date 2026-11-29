@tool
extends Node3D
## Fourth morning: the bottle lights lead from the nave to the empty ringing floor.
const TIMBER_SHADER := preload("res://shaders/belfry_material.gdshader")
const DUST_SHADER := preload("res://shaders/falling_star_dust.gdshader")
const ASH_SHADER := preload("res://shaders/belfry_ash.gdshader")
const SKY_SHADER := preload("res://shaders/belfry_sky.gdshader")
const DECK := 6.0
const RUN := 9.4
const AMBULATORY := preload("res://scripts/church_ambulatory.gd")
const GATE_ANGLE := PI * (AMBULATORY.BELL_TOWER_BAY + 0.5) / AMBULATORY.BAYS

var oak := ShaderMaterial.new()
var bronze := ShaderMaterial.new()
var stone := ShaderMaterial.new()
var iron := StandardMaterial3D.new()
var cord := StandardMaterial3D.new()
var glass := StandardMaterial3D.new()
var pearl := StandardMaterial3D.new()
var rng := RandomNumberGenerator.new()
var bottle_mesh: ArrayMesh
var tower := Node3D.new()


func _ready() -> void:
	rng.seed = 92371
	_finish(oak, Color("#79563d"), true)
	_finish(bronze, Color("#a98552"), false, .70)
	_finish(stone, Color("#928c87"), false)
	iron.albedo_color = Color("#595758")
	iron.metallic = .62
	cord.albedo_color = Color("#9c8059")
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(.67,.87,.95,.14)
	glass.roughness = .12
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	pearl.albedo_color = Color("#e5f4ff")
	pearl.emission_enabled = true
	pearl.emission = Color("#c5e5ff")
	pearl.emission_energy_multiplier = 1.35
	bottle_mesh = _turn([Vector2(.13,0),Vector2(.17,.03),Vector2(.17,.36),
		Vector2(.14,.40),Vector2(.095,.43),Vector2(.097,.48)],glass)

	_votive_stand(Vector3(-2.76,0,15.05))
	_votive_stand(Vector3(21.28,0,-3.5))
	_dust(self,Vector3(0,0,6),Vector2(32,22),13,410)
	_dust(self,Vector3(0,0,35.4),Vector2(37,27),12,240)
	_dust(self,Vector3(-2.76,.70,14.9),Vector2(1.9,1.2),2.4,13)
	tower.name = "BellTower"
	tower.position = Vector3(21.35*cos(GATE_ANGLE),0,-5.75-21.35*sin(GATE_ANGLE))
	tower.rotation.y = GATE_ANGLE-PI*.5
	add_child(tower)
	_build_tower()


func _finish(mat: ShaderMaterial, color: Color, wood: bool, metallic := 0.0) -> void:
	mat.shader = TIMBER_SHADER
	mat.set_shader_parameter("base",color)
	mat.set_shader_parameter("masonry",preload("res://assets/ground/T01_floor_stone.png"))
	mat.set_shader_parameter("carving",preload("res://worlds/church/assets/building/家具陈设/F01_左区第1排长椅.png"))
	mat.set_shader_parameter("wood",wood)
	mat.set_shader_parameter("metal",metallic)


func _mesh(parent: Node3D, model: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = model
	obj.material_override = mat
	obj.position = at
	parent.add_child(obj)
	return obj


func _box(parent: Node3D, at: Vector3, size: Vector3, mat: Material, solid := false) -> MeshInstance3D:
	var model := BoxMesh.new()
	model.size = size
	var obj := _mesh(parent,model,at,mat)
	if solid:
		var shape := BoxShape3D.new()
		shape.size = size
		_body(parent,shape,at)
	return obj


func _body(parent: Node3D, shape: Shape3D, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var coll := CollisionShape3D.new()
	coll.shape = shape
	body.add_child(coll)
	parent.add_child(body)


func _ball(parent: Node3D, at: Vector3, radius: float, mat: Material) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = 2.0*radius
	sphere.radial_segments = 12
	sphere.rings = 6
	_mesh(parent,sphere,at,mat)


func _rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = a.distance_to(b)
	cyl.radial_segments = 12
	cyl.rings = 1
	var obj := _mesh(parent,cyl,(a+b)*.5,mat)
	obj.quaternion = Quaternion(Vector3.UP,(b-a).normalized())


func _rim(parent: Node3D, at: Vector3, radius: float, wire: float, mat: Material) -> MeshInstance3D:
	var ring := TorusMesh.new()
	ring.inner_radius = radius-wire
	ring.outer_radius = radius+wire
	ring.rings = 48
	ring.ring_segments = 8
	return _mesh(parent,ring,at,mat)


func _turn(profile: Array, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	for i in range(profile.size()-1):
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i+1]
		var slope := (b-a).normalized()
		for k in 64:
			for index in [0,1,2,0,2,3]:
				var angle := TAU*(k + (1 if index == 1 or index == 2 else 0))/64.0
				var v := a if index < 2 else b
				st.set_normal(Vector3(slope.y*cos(angle),-slope.x,slope.y*sin(angle)))
				st.add_vertex(Vector3(v.x*cos(angle),v.y,v.x*sin(angle)))
	st.index()
	return st.commit()


func _light(parent: Node3D, at: Vector3, color: Color, energy: float, reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	parent.add_child(lamp)


func _jar(parent: Node3D, at: Vector3, factor: float) -> void:
	var jar := Node3D.new()
	jar.position = at
	jar.scale = Vector3.ONE*factor
	parent.add_child(jar)
	_mesh(jar,bottle_mesh,Vector3.ZERO,glass)
	_rim(jar,Vector3.UP*.47,.10,.012,iron)
	_rim(jar,Vector3.UP*.026,.155,.009,glass)
	_rod(jar,Vector3.UP*.47,Vector3.UP*.515,.093,oak)
	_rim(jar,Vector3.UP*.444,.10,.013,cord)
	var points := MultiMesh.new()
	points.transform_format = MultiMesh.TRANSFORM_3D
	var grain := SphereMesh.new()
	grain.radius = .012
	grain.height = .024
	grain.radial_segments = 8
	grain.rings = 4
	grain.material = pearl
	points.mesh = grain
	points.instance_count = 54
	for i in points.instance_count:
		var angle := rng.randf()*TAU
		var r := sqrt(rng.randf())*.136
		var height := .045 + pow(rng.randf(),2.8)*.30
		points.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*rng.randf_range(.31,1.04)),Vector3(cos(angle)*r,height,sin(angle)*r)))
	var contents := MultiMeshInstance3D.new()
	contents.multimesh = points
	jar.add_child(contents)
	var haze := Sprite3D.new()
	var glow := GradientTexture2D.new()
	glow.width = 48
	glow.height = 48
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5,.5)
	glow.fill_to = Vector2(.99,.5)
	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0,.29,.69,1])
	falloff.colors = PackedColorArray([Color(.94,.96,1,.68),Color(.74,.89,1,.38),Color(.62,.76,1,.12),Color(.62,.76,1,0)])
	glow.gradient = falloff
	haze.texture = glow
	haze.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	haze.pixel_size = .0082
	haze.position.y = .17
	jar.add_child(haze)


func _votive_stand(at: Vector3) -> void:
	var stand := Node3D.new()
	stand.position = at
	add_child(stand)
	_box(stand,Vector3(0,.90,0),Vector3(1.55,.13,.62),oak,true)
	for x in [-.60,.60]:
		_box(stand,Vector3(x,.43,0),Vector3(.13,.86,.46),oak,true)
	_jar(stand,Vector3(-.43,.965,.01),1.08)
	_jar(stand,Vector3(.03,.965,-.08),.79)
	_jar(stand,Vector3(.49,.965,.08),.96)
	_light(stand,Vector3(0,1.28,.1),Color("#cbdffc"),.55,2.6)


func _dust(parent: Node3D, at: Vector3, area: Vector2, height: float, count: int) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = DUST_SHADER
	mat.set_shader_parameter("fall_height",height)
	var mote := QuadMesh.new()
	mote.material = mat
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.use_custom_data = true
	field.mesh = mote
	field.instance_count = count
	for i in count:
		var pos := Vector3(rng.randf_range(-area.x,area.x)*.5,0,rng.randf_range(-area.y,area.y)*.5)
		field.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))
		field.set_instance_custom_data(i,Color(rng.randf(),rng.randf_range(.11,.27),rng.randf(),rng.randf_range(.042,.135)))
	var motes := MultiMeshInstance3D.new()
	motes.position = at
	motes.multimesh = field
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.custom_aabb = AABB(Vector3(-area.x*.5-.3,-.2,-area.y*.5-.3),Vector3(area.x+.6,height+.4,area.y+.6))
	parent.add_child(motes)


func _build_tower() -> void:
	const WIDTH := 7.8
	const END := -16.0
	var sky := ShaderMaterial.new()
	sky.shader = SKY_SHADER
	sky.set_shader_parameter("clouds",preload("res://worlds/church/assets/sky.png"))
	# Deep reveals, parapets and louvres enclose the loft without hiding the grey dawn.
	for side in [-1.0,1.0]:
		var x: float = side*WIDTH*.5
		_box(tower,Vector3(x,3.68,-7.9),Vector3(.40,7.36,16.4),stone,true)
		_box(tower,Vector3(x,9.62,-7.9),Vector3(.09,4.55,16.4),sky,true)
		for z in [.02,-4.,-8.,-12.,END]:
			_box(tower,Vector3(x,9.45,z),Vector3(.55,4.4,.49),stone,true)
			_box(tower,Vector3(x,11.65,z),Vector3(.70,.24,.72),stone)
		_box(tower,Vector3(x*.88,3.85,.0),Vector3(2.05,7.7,.42),stone,true)
		_box(tower,Vector3(x,7.35,-7.9),Vector3(.61,.21,16.4),stone)
		for z in [-3.,-8.6,-14.4]:
			_box(tower,Vector3(x*.92,5.8,z),Vector3(.28,11.6,.30),oak)
	_box(tower,Vector3(0,3.68,END),Vector3(WIDTH,7.36,.44),stone,true)
	_box(tower,Vector3(0,9.52,END-.04),Vector3(WIDTH,4.35,.08),sky,true)
	for x in [-3.75,-1.85,0.,1.85,3.75]:
		_box(tower,Vector3(x,9.52,END+.05),Vector3(.30,4.45,.38),stone)
		_box(tower,Vector3(x,11.63,END+.05),Vector3(.52,.25,.55),stone)
	_box(tower,Vector3(0,7.35,END+.03),Vector3(WIDTH,.22,.61),stone)
	_box(tower,Vector3(0,11.96,-7.9),Vector3(WIDTH+.4,.40,16.5),oak,true)
	_box(tower,Vector3(0,8.08,0),Vector3(WIDTH,7.30,.44),stone,true)
	for z in [-1.,-5.,-10.,-14.5]:
		_box(tower,Vector3(0,11.52,z),Vector3(WIDTH,.40,.34),oak)
	_light(tower,Vector3(1.9,9.3,-12.7),Color("#d8e4ff"),2.6,12)
	_light(tower,Vector3(-2.,5.0,-5.5),Color("#e4c6a7"),1.12,8.4)
	_stairs(WIDTH, END)
	_bell()
	var mark := PlaneMesh.new()
	mark.size = Vector2(2.25,2.25)
	var ash := ShaderMaterial.new()
	ash.shader = ASH_SHADER
	_mesh(tower,mark,Vector3(-.55,DECK+.015,-12.4),ash)
	_dust(tower,Vector3(0,DECK,-12.5),Vector2(6.8,6.2),5.2,78)
	_jar(tower,Vector3(1.78,.03,-.1),.90)


func _stairs(width: float, end: float) -> void:
	const START := -.36
	const COUNT := 32
	for i in COUNT:
		var top := DECK*(i+1.0)/COUNT
		var z := START-RUN*(i+.5)/COUNT
		_box(tower,Vector3(0,top-.105,z),Vector3(width-.32,.21,RUN/COUNT+.012),oak)
		_box(tower,Vector3(0,top-.033,z+.14),Vector3(width-.34,.048,.043),iron)
	var ramp := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for x in [-width*.5,width*.5]:
		points.append_array([Vector3(x,-.12,START+.32),Vector3(x,-.12,START-RUN),
			Vector3(x,DECK,START-RUN),Vector3(x,DECK,START-RUN+.20)])
	ramp.points = points
	_body(tower,ramp,Vector3.ZERO)
	var length := START-RUN-end
	var deck_depth := length/16.0
	for k in 16:
		_box(tower,Vector3(0,DECK-.09,START-RUN-(k+.5)*deck_depth),Vector3(width-.26,.18,deck_depth-.012),oak)
	var deck := BoxShape3D.new()
	deck.size = Vector3(width,.22,length)
	_body(tower,deck,Vector3(0,DECK-.11,end+length*.5))
	for side in [-1.,1.]:
		var x: float = side*(width*.5-.45)
		_rod(tower,Vector3(x,1.02,START),Vector3(x,DECK+1.02,START-RUN),.07,oak)
		for i in 5:
			var t := i*.25
			_rod(tower,Vector3(x,DECK*t,START-RUN*t),Vector3(x,DECK*t+1.02,START-RUN*t),.055,iron)


func _bell() -> void:
	var bell := Node3D.new()
	bell.position = Vector3(.25,8.48,-13.62)
	tower.add_child(bell)
	# Inside return and thick sound bow keep the bell hollow when seen from the stair.
	var profile := [Vector2(.045,1.51),Vector2(.34,1.43),Vector2(.48,1.2),Vector2(.56,.72),
		Vector2(.68,.33),Vector2(.87,.12),Vector2(.98,.055),Vector2(1.02,.11),
		Vector2(.99,.17),Vector2(.84,.26),Vector2(.69,.50),Vector2(.60,.94),
		Vector2(.53,1.34),Vector2(.44,1.56),Vector2(.29,1.68),Vector2(.04,1.72)]
	_mesh(bell,_turn(profile,bronze),Vector3.ZERO,bronze)
	for band in [Vector2(.17,.985),Vector2(.26,.847),Vector2(1.33,.537),Vector2(1.42,.507)]:
		_rim(bell,Vector3.UP*band.x,band.y,.022,bronze)
	_rod(bell,Vector3.UP*.01,Vector3.UP*1.47,.067,iron)
	_ball(bell,Vector3.UP*.09,.17,iron)
	for x in [-.22,.22]:
		var crown := _rim(bell,Vector3(x,1.75,0),.19,.052,bronze)
		crown.rotation.x = PI*.5
	_box(bell,Vector3(0,1.98,0),Vector3(2.74,.36,.41),oak)
	for x in [-1.29,1.29]:
		_box(bell,Vector3(x,.00,0),Vector3(.32,4.20,.41),oak,true)
		_box(bell,Vector3(x,-2.22,0),Vector3(.56,.52,.64),oak,true)
		_box(bell,Vector3(x,1.99,0),Vector3(.23,.41,.46),iron)
		var foot := Vector3(x,-2.36,.88)
		var joint := Vector3(x,-.67,.06)
		_box(bell,Vector3(x,-2.39,.46),Vector3(.45,.18,1.43),oak)
		var brace := _box(bell,(foot+joint)*.5,Vector3(.19,foot.distance_to(joint),.19),oak)
		brace.quaternion = Quaternion(Vector3.UP,(joint-foot).normalized())
		for h in [-1.87,1.60]:
			_box(bell,Vector3(x,h,0),Vector3(.35,.09,.44),iron)
			_ball(bell,Vector3(x,h,.225),.030,bronze)
	var wheel := _rim(bell,Vector3(-1.55,1.98,0),.69,.059,oak)
	wheel.rotation.z = PI*.5
	for j in 4:
		var v := Vector3(0,cos(PI*j/4),sin(PI*j/4))*.66
		var hub := Vector3(-1.55,1.98,0)
		_rod(bell,hub-v,hub+v,.033,oak)
	_rod(bell,Vector3(-1.55,1.98,.68),Vector3(-1.55,-1.36,.68),.028,cord)
	_rod(bell,Vector3(-1.55,-1.36,.68),Vector3(-1.55,-1.70,.68),.049,cord)
