@tool
extends MeshInstance3D

# Sweep the same stepped stone moulding along the lancet edges and rose rim.
const BAYS := 16
const ROSE_EDGE := 1.07
# Cross-section in unit-dome coordinates: lateral offset, inward relief.
const PROFILE := [
	Vector2(-0.022, -0.003), Vector2(-0.022, 0.012),
	Vector2(-0.015, 0.017), Vector2(-0.012, 0.014),
	Vector2(-0.007, 0.036), Vector2(0.0, 0.052),
	Vector2(0.007, 0.036), Vector2(0.012, 0.014),
	Vector2(0.015, 0.017), Vector2(0.022, 0.012), Vector2(0.022, -0.003)
]


func _ready() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bay in BAYS:
		var angle := TAU * (bay + 0.5) / BAYS
		_add_moulding(surface, angle, false)
	_add_moulding(surface, 0.0, true)
	surface.generate_normals()
	surface.index()
	mesh = surface.commit()


func _add_moulding(surface: SurfaceTool, angle: float, ring: bool) -> void:
	var steps := 128 if ring else 32
	var previous := PackedVector3Array()
	for step in range(steps + 1):
		var t := float(step) / steps
		var row := PackedVector3Array()
		for section: Vector2 in PROFILE:
			var latitude := ROSE_EDGE + section.x if ring else t * ROSE_EDGE
			var azimuth := TAU * t if ring else angle + section.x / cos(latitude)
			var relief := 0.012 + 1.18 * section.y if ring else section.y
			row.append(_shell_point(azimuth, latitude, relief))
		if step > 0:
			for k in range(row.size() - 1):
				# Reverse ring winding because its path runs across the ribs.
				var a := k + 1 if ring else k
				var b := k if ring else k + 1
				for point: Vector3 in [previous[a], row[a], row[b], previous[a], row[b], previous[b]]:
					surface.add_vertex(point)
		previous = row


func _shell_point(angle: float, latitude: float, relief: float) -> Vector3:
	var axis := Vector2(cos(angle), sin(angle))
	var corner := 1.0 / maxf(absf(axis.x), absf(axis.y))
	var height := sin(latitude)
	var span := cos(latitude) * lerpf(corner, 1.0, smoothstep(0.0, 0.80, height))
	return Vector3(axis.x * span, height, axis.y * span) * (1.0 - relief)
