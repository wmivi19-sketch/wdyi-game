"""Rebuild the editable reference corridor using the project's existing artwork.

Run from the project root with Python 3. No source PNGs are changed.
"""
from pathlib import Path
from math import atan2, degrees, hypot
import shutil

ROOT = Path(__file__).resolve().parent.parent
scene_file = ROOT / "scenes/main.tscn"
example_file = ROOT / "scenes/template_example.tscn"
if not example_file.exists():
    shutil.copy2(scene_file, example_file)

textures = {p.stem[:3]: p for p in sorted((ROOT / "assets/elements").glob("*.png"))}
ext = []
for key, path in textures.items():
    ext.append(f'[ext_resource type="Texture2D" path="res://{path.relative_to(ROOT).as_posix()}" id="{key}"]')
ext += [
    '[ext_resource type="Texture2D" path="res://assets/ground/T01_floor_stone.png" id="floor"]',
    '[ext_resource type="Script" path="res://scripts/corridor_atmosphere.gd" id="atmosphere"]',
    '[ext_resource type="Script" path="res://scripts/corridor_camera.gd" id="camera"]',
    '[ext_resource type="Shader" path="res://shaders/corridor_floor.gdshader" id="floor_shader"]',
]
resources = []
nodes = []


def vec(v):
    return "Vector3(%s)" % ", ".join(f"{n:.6f}" for n in v)


def resource(kind, name, props):
    resources.append(f'[sub_resource type="{kind}" id="{name}"]\n{props}')


def node(name, kind, parent=".", **props):
    heading = f'[node name="{name}" type="{kind}"'
    if parent is not None:
        heading += f' parent="{parent}"'
    nodes.append(heading + "]\n" + "\n".join(f"{k} = {v}" for k, v in props.items()))


def group(name, parent=".", position=None):
    props = {"position": vec(position)} if position else {}
    node(name, "Node3D", parent, **props)


def sprite(name, key, parent, x, bottom, z, width=None, height=None,
           tint=(1, 1, 1), lit=True):
    # Bboxes measured from alpha > 30. Source canvases retain all transparent margins.
    bounds = {
        "A01": (1024, 1536, 77, 25, 947, 1477),
        "A02": (2172, 724, 78, 287, 2094, 492),
        "A03": (1024, 1536, 314, 22, 711, 1510),
        "A04": (1024, 1536, 280, 82, 747, 1454),
        "A05": (1983, 793, 92, 190, 1891, 603),
        "A06": (2172, 724, 57, 268, 2115, 495),
        "A07": (2172, 724, 25, 226, 2147, 528),
        "A08": (2172, 724, 74, 320, 2099, 476),
        "F01": (1024, 1536, 56, 73, 967, 1463),
        "F02": (1024, 1536, 210, 114, 814, 1486),
        "F03": (1024, 1536, 297, 7, 726, 1524),
        "F04": (2172, 724, 63, 269, 2109, 504),
    }
    cw, ch, left, top, right, foot = bounds[key]
    p = 0.005
    sx = width / (right - left) / p if width else 1.0
    sy = height / (foot - top) / p if height else sx
    if width is None:
        sx = sy
    center_x = x + (cw / 2 - (left + right) / 2) * p * sx
    center_y = bottom + (foot - ch / 2) * p * sy
    node(name, "Sprite3D", parent,
         position=vec((center_x, center_y, z)),
         scale=vec((sx, sy, 1)), texture=f'ExtResource("{key}")',
         pixel_size=str(p), shaded=str(lit).lower(), double_sided="true",
         alpha_cut="1", alpha_scissor_threshold="0.12", texture_filter="3",
         modulate="Color(%s, 1)" % ", ".join(map(str, tint)), cast_shadow="0", layers="2")


def box_mesh(name, size, material):
    resource("BoxMesh", name, f'size = {vec(size)}\nmaterial = SubResource("{material}")')


resource("Environment", "CathedralEnvironment", """background_mode = 1
background_color = Color(0.021, 0.026, 0.055, 1)
ambient_light_source = 3
ambient_light_color = Color(0.75, 0.68, 0.70, 1)
ambient_light_energy = 0.63
reflected_light_source = 2
tonemap_mode = 0
fog_enabled = true
fog_light_color = Color(0.15, 0.17, 0.26, 1)
fog_light_energy = 0.22
fog_density = 0.0015""")
resource("StandardMaterial3D", "Masonry", """albedo_color = Color(0.47, 0.43, 0.47, 1)
albedo_texture = ExtResource("floor")
uv1_scale = Vector3(2, 3, 1)
roughness = 0.85
texture_filter = 3""")
resource("StandardMaterial3D", "DarkMasonry", """albedo_color = Color(0.23, 0.24, 0.33, 1)
albedo_texture = ExtResource("floor")
uv1_scale = Vector3(2, 2, 1)
roughness = 0.72""")
resource("StandardMaterial3D", "CopingStone", """albedo_color = Color(0.35, 0.32, 0.36, 1)
albedo_texture = ExtResource("floor")
uv1_scale = Vector3(1, 0.3, 1)
roughness = 0.63""")
resource("StandardMaterial3D", "RoofSlate", """albedo_color = Color(0.19, 0.18, 0.23, 1)
albedo_texture = ExtResource("floor")
uv1_scale = Vector3(32, 7, 1)
roughness = 0.92""")
resource("ShaderMaterial", "IlluminatedFloor", """shader = ExtResource("floor_shader")
shader_parameter/stone_texture = ExtResource("floor")
shader_parameter/projection_texture = ExtResource("E03")
shader_parameter/projection_energy = 1.10""")
resource("PlaneMesh", "WalkwayMesh", 'size = Vector2(90, 5.7)\nmaterial = SubResource("IlluminatedFloor")')
resource("PlaneMesh", "RoofMesh", 'size = Vector2(140, 28)\nmaterial = SubResource("RoofSlate")')
resource("BoxShape3D", "WalkwayCollision", "size = Vector3(90, 0.4, 5.7)")
resource("BoxShape3D", "RearWallCollision", "size = Vector3(90, 9.2, 0.8)")
resource("BoxShape3D", "FrontWallCollision", "size = Vector3(90, 6.3, 0.7)")
box_mesh("RearWallMesh", (5.05, 9.2, 0.8), "Masonry")
box_mesh("FrontWallMesh", (5.05, 6.3, 0.7), "DarkMasonry")
box_mesh("CopingMesh", (1.0, 0.36, 0.95), "CopingStone")
box_mesh("RearCapMesh", (1.25, 0.36, 0.95), "CopingStone")
box_mesh("FloorEdgeMesh", (90, 0.4, 5.7), "DarkMasonry")

node("StainedGlassCorridor", "Node3D", None)
node("WorldEnvironment", "WorldEnvironment", environment='SubResource("CathedralEnvironment")')
node("MoonlitFill", "DirectionalLight3D", rotation_degrees=vec((-48, -25, 0)),
     light_color="Color(0.58, 0.67, 0.90, 1)", light_energy="0.30", shadow_enabled="true",
     directional_shadow_max_distance="70.0")
node("WarmRim", "DirectionalLight3D", rotation_degrees=vec((-28, 135, 0)),
     light_color="Color(1, 0.77, 0.47, 1)", light_energy="0.35")

node("Ground", "StaticBody3D")
node("StoneWalkway", "MeshInstance3D", "Ground", position=vec((20, 0, 2.85)), mesh='SubResource("WalkwayMesh")')
node("CollisionShape3D", "CollisionShape3D", "Ground", position=vec((20, -0.2, 2.85)), shape='SubResource("WalkwayCollision")')
node("Foundation", "MeshInstance3D", "Ground", position=vec((20, -0.22, 2.85)), mesh='SubResource("FloorEdgeMesh")')

group("Architecture")
node("SlateRoof", "MeshInstance3D", "Architecture", position=vec((10, 9.12, -14.4)), mesh='SubResource("RoofMesh")')
node("RearWall", "StaticBody3D", "Architecture")
node("CollisionShape3D", "CollisionShape3D", "Architecture/RearWall", position=vec((20, 4.5, -0.5)), shape='SubResource("RearWallCollision")')
node("FrontWall", "StaticBody3D", "Architecture")
node("CollisionShape3D", "CollisionShape3D", "Architecture/FrontWall", position=vec((20, -2.85, 5.7)), shape='SubResource("FrontWallCollision")')

for i in range(18):
    x = -22.5 + i * 5.0
    name = f"Bay{i:02d}"
    group(name, "Architecture/RearWall", (x, 0, 0))
    p = f"Architecture/RearWall/{name}"
    node("StoneBacking", "MeshInstance3D", p, position=vec((0, 4.5, -0.5)), mesh='SubResource("RearWallMesh")', layers="2")
    sprite("Dado", "A05", p, 0, 0.10, -0.03, width=5.12, height=0.78, tint=(0.70, 0.69, 0.76))
    sprite("Plinth", "A06", p, 0, 0.00, 0.05, width=5.14, height=0.26, tint=(0.68, 0.67, 0.75))
    sprite("UpperFrieze", "A07", p, 0, 8.06, 0.03, width=5.12, height=0.59, tint=(0.67, 0.65, 0.73))
    sprite("CrownBand", "A08", p, 0, 8.62, 0.03, width=5.12, height=0.24, tint=(0.58, 0.57, 0.65))
    # The eight main windows use the eight independent glass artworks.
    key = f"W{min(max(i, 1), 8):02d}"
    group("Window", p)
    wp = p + "/Window"
    sprite("StoneSurround", "A01", wp, 0, 0.98, 0.16, height=6.83, tint=(0.80, 0.77, 0.82))
    # Match the recorded W01 -> A01 canvas transform instead of aligning PNG canvases.
    frame_p = 6.83 / 1452
    node("Glass", "Sprite3D", wp,
         position=vec((-frame_p * 0.72, 0.98 + (1477 - 282 - 0.815 * 768) * frame_p, 0.125)),
         texture=f'ExtResource("{key}")', pixel_size=str(frame_p * 0.815),
         shaded="false", double_sided="true", alpha_cut="1", alpha_scissor_threshold="0.12", texture_filter="3", cast_shadow="0")
    sprite("Sill", "A02", wp, 0, 0.76, 0.26, width=3.92, height=0.29, tint=(0.82, 0.80, 0.86))

for i in range(19):
    x = -25 + 5 * i
    p = "Architecture/RearWall"
    sprite(f"Pier{i:02d}", "A03", p, x, 0, 0.34, height=5.95, tint=(0.78, 0.75, 0.80))
    sprite(f"UpperPier{i:02d}", "A04", p, x, 5.86, -0.005, width=0.98, height=2.35, tint=(0.65, 0.62, 0.70))

for i in range(18):
    x = -22.5 + i * 5.0
    name = f"BlindArch{i:02d}"
    group(name, "Architecture/FrontWall", (x, 0, 0))
    p = f"Architecture/FrontWall/{name}"
    node("StoneBacking", "MeshInstance3D", p, position=vec((0, -2.85, 5.7)), mesh='SubResource("FrontWallMesh")')
    sprite("Recess", "F02", p, 0, -5.56, 6.075, width=2.81, height=5.36, tint=(0.41, 0.43, 0.53))
    sprite("BlindArch", "F01", p, 0, -5.65, 6.12, width=4.40, height=5.78, tint=(0.53, 0.52, 0.62))
    sprite("CopingFace", "F04", p, 0, 0.04, 6.19, width=5.14, height=0.45, tint=(0.56, 0.55, 0.63))

for i in range(19):
    sprite(f"Pier{i:02d}", "F03", "Architecture/FrontWall", -25 + 5 * i, -5.82, 6.22,
           height=6.02, tint=(0.50, 0.50, 0.60))

group("CopingBlocks", "Architecture/FrontWall")
for i in range(86):
    node(f"Block{i:02d}", "MeshInstance3D", "Architecture/FrontWall/CopingBlocks",
         position=vec((-22.5 + i, 0.46, 5.75)), mesh='SubResource("CopingMesh")')
group("RearCrownBlocks", "Architecture/RearWall")
for i in range(69):
    node(f"Block{i:02d}", "MeshInstance3D", "Architecture/RearWall/RearCrownBlocks",
         position=vec((-22.5 + i * 1.25, 8.91, -0.35)), mesh='SubResource("RearCapMesh")')

window_positions = [(x, 0.98, 0.25) for x in [-17.5, -12.5, -7.5, -2.5, 2.5, 7.5, 12.5, 17.5]]
candle_positions = [(-20 + i * 5, 3.12, 0.60) for i in range(9)]


def vector_array(points):
    return "Array[Vector3]([%s])" % ", ".join(vec(p) for p in points)


node("Atmosphere", "Node3D", script='ExtResource("atmosphere")',
     window_positions=vector_array(window_positions), candle_positions=vector_array(candle_positions),
     window_height="5.45", floor_width="5.5", projection_strength="0.0", beam_strength="0.11", dust_strength="0.24",
     candle_scale="1.15", candle_strength="1.0")

# A restrained perspective lets the near windows grow and the far bays recede.
eye = (-22, 22, 26)
target = (-2.0, 2.5, 2.0)
dx, dy, dz = (target[i] - eye[i] for i in range(3))
rotation = (degrees(atan2(dy, hypot(dx, dz))), degrees(atan2(-dx, -dz)), 0)
node("Camera3D", "Camera3D", position=vec(eye), rotation_degrees=vec(rotation),
     projection="0", fov="26.5", h_offset="-2.5", size="20.0", current="true", near="0.1", far="180.0", script='ExtResource("camera")')

header = f'[gd_scene load_steps={len(ext) + len(resources) + 1} format=3]'
scene_file.write_text("\n\n".join([header, "\n".join(ext), *resources, *nodes]) + "\n", encoding="utf-8")
print(f"Built {scene_file.name}: {len(nodes)} editable nodes, {len(resources)} resources")
