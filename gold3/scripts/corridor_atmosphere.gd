@tool
extends Node3D
## 彩窗走廊的装饰光效。内部节点在编辑器和运行时生成，不写回场景。
## window_positions 是各彩窗可见底边中点；candle_positions 是烛台中心。

const EFFECT_SHADER = preload("res://shaders/corridor_additive.gdshader")
const FLAME = preload("res://assets/elements/E01_candle_flame.png")
const GLOW = preload("res://assets/elements/E02_candle_glow.png")
const PROJECTION = preload("res://assets/elements/E03_stained_glass_projection.png")
const BEAM = preload("res://assets/elements/E04_window_light_beam.png")
const DUST = preload("res://assets/elements/E05_floating_dust.png")
const CANDELABRUM = preload("res://assets/elements/P01_wall_candelabrum.png")
const CANDLE = preload("res://assets/elements/P02_single_candle.png")

@export_group("窗光布局")
@export var window_positions: Array[Vector3] = []:
	set(value):
		window_positions = value
		_schedule_rebuild()
@export_range(0.5, 12.0, 0.05) var window_height := 4.7:
	set(value):
		window_height = maxf(value, 0.5)
		_schedule_rebuild()
@export_range(1.0, 20.0, 0.1) var floor_width := 4.8:
	set(value):
		floor_width = maxf(value, 1.0)
		_schedule_rebuild()
@export var light_direction := Vector2(0.7, 1.0):
	set(value):
		light_direction = value
		_schedule_rebuild()
@export_range(0.0, 4.0, 0.05) var projection_strength := 1.3:
	set(value):
		projection_strength = maxf(value, 0.0)
		_schedule_rebuild()
@export_range(0.0, 2.0, 0.01) var beam_strength := 0.16:
	set(value):
		beam_strength = maxf(value, 0.0)
		_schedule_rebuild()
@export_range(0.0, 2.0, 0.01) var dust_strength := 0.42:
	set(value):
		dust_strength = maxf(value, 0.0)
		_schedule_rebuild()

@export_group("烛台布局")
@export var candle_positions: Array[Vector3] = []:
	set(value):
		candle_positions = value
		_schedule_rebuild()
@export_range(0.2, 3.0, 0.05) var candle_scale := 1.0:
	set(value):
		candle_scale = maxf(value, 0.2)
		_schedule_rebuild()
@export_range(0.0, 5.0, 0.05) var candle_strength := 1.0:
	set(value):
		candle_strength = maxf(value, 0.0)
		_schedule_rebuild()

@export_tool_button("重建窗光与烛火") var rebuild_action: Callable = rebuild

var _update_pending := false
var _lights: Array[OmniLight3D] = []
var _time := 0.0


func _ready() -> void:
	rebuild()


func _schedule_rebuild() -> void:
	if not is_inside_tree() or _update_pending:
		return
	_update_pending = true
	rebuild.call_deferred()


func rebuild() -> void:
	_update_pending = false
	if not is_inside_tree():
		return
	_lights.clear()
	for child in get_children(true):
		if child.has_meta("corridor_atmosphere_generated"):
			remove_child(child)
			child.queue_free()
	for index in range(window_positions.size()):
		_build_window_effects(window_positions[index], index)
	for index in range(candle_positions.size()):
		_build_candelabrum(candle_positions[index], index)


func _generated(node: Node, label: String) -> void:
	node.name = label
	node.set_meta("corridor_atmosphere_generated", true)
	add_child(node, false, Node.INTERNAL_MODE_BACK)


func _material(texture: Texture2D, strength: float, alpha := 1.0, phase := 0.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = EFFECT_SHADER
	material.set_shader_parameter("effect_texture", texture)
	material.set_shader_parameter("strength", strength)
	material.set_shader_parameter("tint", Color(1.0, 1.0, 1.0, alpha))
	material.set_shader_parameter("phase", phase)
	return material


func _quad(top: Vector3, bottom: Vector3, width: float, material: Material, label: String) -> MeshInstance3D:
	var half := Vector3(width * 0.5, 0.0, 0.0)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([top - half, top + half, bottom - half, bottom + half])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 1, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_generated(node, label)
	return node


func _build_window_effects(window: Vector3, index: int) -> void:
	var phase := float(index) * 1.83
	var front_offset := floor_width * 0.89
	var shift := light_direction.x * floor_width * 0.24
	var back := Vector3(window.x, 0.022, window.z + 0.08)
	var front := Vector3(window.x + shift, 0.022, window.z + front_offset)
	if projection_strength > 0.0:
		var projection := _material(PROJECTION, projection_strength)
		projection.render_priority = 1
		_quad(back, front, 3.25, projection, "WindowProjection%02d" % index)
	if beam_strength > 0.0:
		var beam := _material(BEAM, beam_strength, 0.9, phase)
		beam.render_priority = 3
		beam.set_shader_parameter("flicker", 0.025)
		var apex := window + Vector3(0.0, window_height * 0.94, 0.09)
		_quad(apex, front + Vector3(0, 0.12, 0), 3.5, beam, "WindowBeam%02d" % index)
	if dust_strength > 0.0:
		var dust := _material(DUST, dust_strength, 0.72, phase)
		dust.render_priority = 4
		dust.set_shader_parameter("dust_drift", 1.0)
		dust.set_shader_parameter("flicker", 0.2)
		var center := window + Vector3(shift * 0.4, window_height * 0.45, 0.9)
		_quad(center + Vector3(0, 1.6, 0), center - Vector3(0, 1.6, 0), 3.4, dust, "WindowDust%02d" % index)


func _sprite(texture: Texture2D, point: Vector3, pixel_size: float, parent_node: Node3D, label: String) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = label
	sprite.texture = texture
	sprite.pixel_size = pixel_size
	sprite.position = point
	sprite.shaded = false
	sprite.double_sided = true
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.1
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent_node.add_child(sprite)
	return sprite


func _effect_sprite(texture: Texture2D, point: Vector3, size: Vector2, strength: float, phase: float, parent_node: Node3D, label: String) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = quad
	node.position = point
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := _material(texture, strength, 1.0, phase)
	material.render_priority = 5
	node.material_override = material
	parent_node.add_child(node)
	return node


func _build_candelabrum(point: Vector3, index: int) -> void:
	var assembly := Node3D.new()
	assembly.position = point
	assembly.scale = Vector3.ONE * candle_scale
	_generated(assembly, "Candelabrum%02d" % index)
	_sprite(CANDELABRUM, Vector3.ZERO, 0.0007, assembly, "Bracket")
	# P01的三个烛托：中间略高，左右等高。P02可见烛身约1392px高。
	var feet := [Vector3(-0.294, 0.18, 0.035), Vector3(0.0, 0.36, 0.035), Vector3(0.294, 0.18, 0.035)]
	for candle_index in range(3):
		var foot: Vector3 = feet[candle_index]
		_sprite(CANDLE, foot + Vector3(0, 0.16, 0), 0.00023, assembly, "Candle%d" % candle_index)
		var flame_point := foot + Vector3(0, 0.37, 0.015)
		var phase := float(index * 3 + candle_index) * 1.19
		var glow := _effect_sprite(GLOW, flame_point, Vector2.ONE * 0.85, candle_strength * 0.35, phase, assembly, "Glow%d" % candle_index)
		glow.material_override.set_shader_parameter("flicker", 0.14)
		var flame := _effect_sprite(FLAME, flame_point + Vector3(0, 0, 0.01), Vector2(0.21, 0.30), candle_strength * 1.5, phase, assembly, "Flame%d" % candle_index)
		flame.material_override.set_shader_parameter("sway", 1.0)
		flame.material_override.set_shader_parameter("flicker", 0.16)
	var light := OmniLight3D.new()
	light.name = "WarmLight"
	light.position = Vector3(0, 0.47, 0.36)
	light.light_color = Color(1.0, 0.49, 0.14)
	light.light_energy = candle_strength * 1.2
	# Rear masonry and decorative sprites use render layer 2. Exclude the walkway
	# to keep the baked glass projection readable with Compatibility's light limit.
	light.light_cull_mask = 2
	light.omni_range = 3.5
	light.omni_attenuation = 1.2
	light.shadow_enabled = false
	assembly.add_child(light)
	_lights.append(light)


func _process(delta: float) -> void:
	_time += delta
	for index in range(_lights.size()):
		var light := _lights[index]
		if not is_instance_valid(light):
			continue
		var pulse := 1.0 + 0.035 * sin(_time * 7.1 + index * 1.7) + 0.018 * sin(_time * 13.7 + index)
		light.light_energy = candle_strength * 1.2 * pulse
