@tool
extends Node3D
## HD-2D 元素：X 向右、Y 向上、Z 为厚度；1 单位按 1 米使用。

@export_group("快速设置")
@export var texture: Texture2D:
	set(value):
		if texture and texture.changed.is_connected(_texture_changed):
			texture.changed.disconnect(_texture_changed)
		texture = value
		if texture:
			texture.changed.connect(_texture_changed)
		_dirty = true
		_schedule()
@export_range(0.01, 100.0, 0.01, "or_greater") var size_scale: float = 1.0:
	set(value):
		size_scale = maxf(value, 0.01)
		_schedule()
@export_enum("左上", "上中", "右上", "左中", "居中", "右中", "左下", "下中", "右下") var pivot: int = 7:
	set(value):
		pivot = clampi(value, 0, 8)
		_schedule()
@export var flip_h: bool = false:
	set(value):
		flip_h = value
		_schedule()
@export var flip_v: bool = false:
	set(value):
		flip_v = value
		_schedule()
@export_group("尺寸与碰撞")
## 每米像素数；默认 400px = 1m。
@export_range(1.0, 4096.0, 1.0, "or_greater") var pixels_per_unit: float = 400.0:
	set(value):
		pixels_per_unit = maxf(value, 1.0)
		_schedule()
## 九宫格基于有效图像边界，去除透明留白，方便贴地摆放。
@export var trim_transparent_margin: bool = true:
	set(value):
		trim_transparent_margin = value
		_schedule()
@export_enum("有效区域包围盒", "透明轮廓挤出", "无碰撞") var collision_mode: int = 0:
	set(value):
		collision_mode = value
		if value == 1 and _polygons.is_empty():
			_dirty = true
		_schedule()
## PNG 无法提供真实物体厚度，此值由作者设置，随大小缩放同步变化。
@export_range(0.01, 10.0, 0.01) var collision_depth: float = 0.4:
	set(value):
		collision_depth = maxf(value, 0.01)
		_schedule()
@export_range(0.01, 0.99, 0.01) var alpha_threshold: float = 0.1:
	set(value):
		alpha_threshold = value
		_dirty = true
		_schedule()

## Saved bounds skip runtime alpha scans; art changes use live analysis.
@export_storage var baked_alpha_bounds: Rect2
@export_storage var baked_alpha_source: String
@export_storage var baked_alpha_modified: int = 0
@export_storage var baked_alpha_threshold: float = 0.1

static var alpha_scan_count: int = 0
var _queued: bool = false
var _dirty: bool = true
var _bounds: Rect2
var _polygons: Array[PackedVector2Array] = []

func _ready() -> void:
	_rebuild()

func _texture_changed() -> void:
	if texture and texture.has_meta(&"element_alpha_cache"):
		texture.remove_meta(&"element_alpha_cache")
	baked_alpha_bounds = Rect2()
	_dirty = true
	_schedule()

func _schedule() -> void:
	if is_inside_tree() and not _queued:
		_queued = true
		_rebuild.call_deferred()

func _read_alpha() -> void:
	_dirty = false
	_polygons = []
	_bounds = Rect2()
	if not texture:
		return
	var cache: Dictionary = texture.get_meta(&"element_alpha_cache", {})
	if collision_mode != 1 and baked_alpha_bounds.has_area() \
			and texture.resource_path == baked_alpha_source \
			and is_equal_approx(alpha_threshold, baked_alpha_threshold) \
			and (not OS.has_feature("editor") or FileAccess.get_modified_time(baked_alpha_source) == baked_alpha_modified):
		_bounds = baked_alpha_bounds
		return
	if cache.has(alpha_threshold):
		_bounds = cache[alpha_threshold][0]
		_polygons.assign(cache[alpha_threshold][1])
		return
	alpha_scan_count += 1
	var img := texture.get_image()
	if img == null or img.is_empty():
		return
	if img.is_compressed():
		img.decompress()
	var mask := BitMap.new()
	mask.create_from_image_alpha(img, alpha_threshold)
	_polygons = mask.opaque_to_polygons(Rect2i(Vector2i.ZERO, img.get_size()), 2.0)
	var first := true
	for polygon in _polygons:
		for point in polygon:
			if first:
				_bounds = Rect2(point, Vector2.ZERO)
				first = false
			else:
				_bounds = _bounds.expand(point)

	cache[alpha_threshold] = [_bounds, _polygons.duplicate()]
	texture.set_meta(&"element_alpha_cache", cache)

func _rebuild() -> void:
	_queued = false
	if not is_inside_tree():
		return
	var sprite := get_node_or_null("Visual") as Sprite3D
	var body := get_node_or_null("Body") as StaticBody3D
	if sprite == null or body == null:
		return
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	sprite.texture = texture
	sprite.visible = texture != null
	if _dirty:
		_read_alpha()
	if not texture:
		return
	var dimensions := texture.get_size()
	var region := _bounds if trim_transparent_margin and _bounds.has_area() else Rect2(Vector2.ZERO, dimensions)
	# 镜像围绕原始画布中心，再按镜像后的有效边界定位中心点。
	if flip_h:
		region.position.x = dimensions.x - region.end.x
	if flip_v:
		region.position.y = dimensions.y - region.end.y
	var ratio := Vector2(float(pivot % 3) * 0.5, floorf(float(pivot) / 3.0) * 0.5)
	var anchor := region.position + region.size * ratio
	var unit := size_scale / pixels_per_unit
	sprite.pixel_size = unit
	sprite.position = Vector3((dimensions.x * 0.5 - anchor.x) * unit, (anchor.y - dimensions.y * 0.5) * unit, 0)
	sprite.flip_h = flip_h
	sprite.flip_v = flip_v
	if collision_mode == 2 or not _bounds.has_area():
		return
	if collision_mode == 0:
		var box := BoxShape3D.new()
		box.size = Vector3(_bounds.size.x * unit, _bounds.size.y * unit, collision_depth * size_scale)
		var center := _bounds.get_center()
		center = _to_local_pixel(center, dimensions, anchor) * unit
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3(center.x, center.y, 0)
		body.add_child(shape)
	else:
		for polygon in _polygons:
			var converted := PackedVector2Array()
			for point in polygon:
				converted.append(_to_local_pixel(point, dimensions, anchor) * unit)
			var shape := CollisionPolygon3D.new()
			shape.polygon = converted
			shape.depth = collision_depth * size_scale
			body.add_child(shape)

func _to_local_pixel(point: Vector2, dimensions: Vector2, anchor: Vector2) -> Vector2:
	if flip_h:
		point.x = dimensions.x - point.x
	if flip_v:
		point.y = dimensions.y - point.y
	return Vector2(point.x - anchor.x, anchor.y - point.y)


