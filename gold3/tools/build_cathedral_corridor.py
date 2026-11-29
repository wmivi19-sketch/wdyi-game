"""Build the editable Godot corridor from the existing HD-2D wall artwork.

Run with Python 3 from any directory. All generated scene nodes are ordinary
Godot nodes; the builder is not needed to open or run the project.
"""
from pathlib import Path
import math
import re

ROOT = Path(__file__).resolve().parents[1]
SCENES = ROOT / "scenes"
original = SCENES / "stained_gallery_original.tscn"
if not original.exists():
    original.write_bytes((SCENES / "02_corridor.tscn").read_bytes())
source = original.read_text(encoding="utf-8")

# Keep the hand-aligned textures, pivots and silhouette sizes of one original bay.
resource_text = source[source.index("[ext_resource"):source.index('[node name="StainedGlassCorridor"')]
bay = source[source.index('[node name="Bay01"'):source.index('[node name="Bay02"')]
bay = re.sub(r'^\[node name="Bay01"[^\n]+\]\nposition[^\n]+', '[node name="WallBay" type="Node3D"]', bay, count=1, flags=re.M)
bay = bay.replace('parent="Architecture/RearWall/Bay01/', 'parent="')
bay = bay.replace('parent="Architecture/RearWall/Bay01"', 'parent="."')
bay = bay.replace('Color(0.8, 0.77, 0.82, 1)', 'Color(0.67, 0.62, 0.58, 1)')
bay = bay.replace('Color(0.7, 0.69, 0.76, 1)', 'Color(0.56, 0.51, 0.48, 1)')
bay = bay.replace('Color(0.67, 0.65, 0.73, 1)', 'Color(0.53, 0.48, 0.44, 1)')
bay = bay.replace('Color(0.58, 0.57, 0.65, 1)', 'Color(0.49, 0.45, 0.42, 1)')
bay = bay.replace('shaded = false\n', 'shaded = false\nmodulate = Color(0.76, 0.69, 0.57, 1)\n')
for old, new, x in [("Pier01", "ClusteredPier", -2.5), ("UpperPier01", "UpperPier", -2.5)]:
    block = re.search(r'\[node name="' + old + r'"[^\n]+\]\n.*?(?=\n\[node|\Z)', source, re.S).group()
    block = re.sub(r'\[node[^\n]+\]', f'[node name="{new}" type="Sprite3D" parent="."]', block, count=1)
    block = re.sub(r'position = Vector3\([^,]+,', f'position = Vector3({x},', block, count=1)
    bay += "\n" + block
(SCENES / "corridor_wall_bay.tscn").write_text('[gd_scene load_steps=48 format=3]\n\n' + resource_text + bay, encoding="utf-8")

lines = []
def raw(text):
    lines.append(text.strip() + "\n")

def vec(*values):
    return "Vector3(" + ", ".join(f"{v:.6f}" for v in values) + ")"

def node(name, typ, parent=".", **props):
    raw(f'[node name="{name}" type="{typ}" parent="{parent}"]')
    for key, value in props.items():
        raw(f'{key} = {value}')

def box_resource(label, size, material):
    raw(f'[sub_resource type="BoxMesh" id="{label}"]\nsize = {vec(*size)}\nmaterial = SubResource("{material}")')

def mesh(name, resource, pos, parent="Architecture", **props):
    node(name, "MeshInstance3D", parent, position=vec(*pos), mesh=f'SubResource("{resource}")', **props)

def sprite(name, texture, pos, width, height, parent, tint="Color(0.8, 0.74, 0.65, 1)"):
    node(name, "Sprite3D", parent, position=vec(*pos), texture=f'ExtResource("{texture}")',
         pixel_size=str(height / 1536), scale=vec(width / (height * 2 / 3), 1, 1),
         shaded="false", double_sided="true", alpha_cut="1", alpha_scissor_threshold="0.12",
         texture_filter="3", cast_shadow="0", modulate=tint, layers="2")

raw('''[gd_scene load_steps=30 format=3]

[ext_resource type="PackedScene" path="res://scenes/corridor_wall_bay.tscn" id="bay"]
[ext_resource type="Texture2D" path="res://assets/ground/T01_floor_stone.png" id="stone"]
[ext_resource type="Texture2D" path="res://assets/elements/D01_gothic_grand_door.png" id="door"]
[ext_resource type="Script" path="res://scripts/corridor_door.gd" id="door_script"]
[ext_resource type="Texture2D" path="res://assets/elements/A03_rear_wall_pier.png" id="pier"]
[ext_resource type="Texture2D" path="res://assets/elements/E03_stained_glass_projection.png" id="projection"]
[ext_resource type="Script" path="res://scripts/corridor_atmosphere.gd" id="atmosphere"]
[ext_resource type="Script" path="res://scripts/corridor_camera.gd" id="camera"]
[ext_resource type="Shader" path="res://shaders/cathedral_walkway.gdshader" id="floor_shader"]

[sub_resource type="Environment" id="Environment"]
background_mode = 1
background_color = Color(0.014, 0.017, 0.025, 1)
ambient_light_source = 3
ambient_light_color = Color(0.63, 0.65, 0.75, 1)
ambient_light_energy = 0.55
reflected_light_source = 2
tonemap_mode = 0
fog_enabled = true
fog_light_color = Color(0.16, 0.125, 0.085, 1)
fog_light_energy = 0.28
fog_density = 0.004

[sub_resource type="StandardMaterial3D" id="Masonry"]
albedo_color = Color(0.34, 0.30, 0.265, 1)
albedo_texture = ExtResource("stone")
uv1_scale = Vector3(3, 4, 1)
roughness = 0.88

[sub_resource type="StandardMaterial3D" id="VaultStone"]
albedo_color = Color(0.17, 0.155, 0.145, 1)
albedo_texture = ExtResource("stone")
uv1_scale = Vector3(3, 4, 1)
roughness = 0.94

[sub_resource type="StandardMaterial3D" id="CarvedStone"]
albedo_color = Color(0.48, 0.405, 0.31, 1)
albedo_texture = ExtResource("stone")
uv1_scale = Vector3(2, 0.5, 1)
roughness = 0.77

[sub_resource type="StandardMaterial3D" id="Inlay"]
albedo_color = Color(0.28, 0.22, 0.135, 1)
metallic = 0.35
roughness = 0.64

[sub_resource type="ShaderMaterial" id="FloorMaterial"]
shader = ExtResource("floor_shader")
shader_parameter/stone_texture = ExtResource("stone")
shader_parameter/projection_texture = ExtResource("projection")
shader_parameter/projection_energy = 0.9

[sub_resource type="PlaneMesh" id="Floor"]
size = Vector2(8.6, 25)
material = SubResource("FloorMaterial")

[sub_resource type="BoxShape3D" id="FloorCollision"]
size = Vector3(8.6, 0.4, 25)

[sub_resource type="BoxShape3D" id="SideCollision"]
size = Vector3(0.6, 11, 25)

[sub_resource type="BoxShape3D" id="EndCollision"]
size = Vector3(8.6, 11, 0.8)
''')
box_resource("EndWall", (8.6, 11.4, 0.8), "Masonry")
box_resource("Foundation", (8.6, 0.4, 25), "VaultStone")
box_resource("Skirting", (0.21, 0.27, 25), "CarvedStone")
box_resource("Cornice", (0.28, 0.26, 25), "CarvedStone")
box_resource("StepLower", (6.3, 0.12, 1.25), "CarvedStone")
box_resource("StepUpper", (5.9, 0.24, 0.85), "CarvedStone")
box_resource("InlayStrip", (0.045, 0.009, 23.6), "Inlay")
box_resource("EndPier", (0.48, 9.4, 0.62), "CarvedStone")

raw('[node name="CathedralDoorCorridor" type="Node3D"]')
node("WorldEnvironment", "WorldEnvironment", environment='SubResource("Environment")')
node("CoolFill", "DirectionalLight3D", rotation_degrees=vec(-56, -25, 0),
     light_color="Color(0.68, 0.74, 0.94, 1)", light_energy="0.32")
node("Sunlight", "DirectionalLight3D", rotation_degrees=vec(-34, -68, 0),
     light_color="Color(1, 0.73, 0.38, 1)", light_energy="0.48", shadow_enabled="true")
node("Ground", "StaticBody3D")
mesh("StoneWalkway", "Floor", (0, 0, -7.5), "Ground")
mesh("Foundation", "Foundation", (0, -0.21, -7.5), "Ground")
node("CollisionShape3D", "CollisionShape3D", "Ground", position=vec(0, -0.2, -7.5), shape='SubResource("FloorCollision")')
node("Architecture", "Node3D")
for side, x, angle in [("Left", -4.3, 90), ("Right", 4.3, -90)]:
    node(side + "Wall", "StaticBody3D", "Architecture")
    node("CollisionShape3D", "CollisionShape3D", f"Architecture/{side}Wall", position=vec(x + (-0.3 if x < 0 else 0.3), 5.4, -7.5), shape='SubResource("SideCollision")')
    for i, z in enumerate([2.5, -2.5, -7.5, -12.5, -17.5]):
        raw(f'[node name="Bay{i+1:02}" parent="Architecture/{side}Wall" instance=ExtResource("bay")]\nposition = {vec(x,0,z)}\nrotation_degrees = {vec(0,angle,0)}')
    mesh(side + "Skirting", "Skirting", (x + (0.12 if x < 0 else -0.12), 0.135, -7.5))
    mesh(side + "Cornice", "Cornice", (x, 8.5, -7.5))
    mesh(side + "FloorInlay", "InlayStrip", (-1.5 if x < 0 else 1.5, 0.008, -7.3))

# A real extruded pointed vault and six transverse stone ribs close the ceiling.
def curve():
    pts = []
    for sign, ts in [(-1, range(17)), (1, range(16, -1, -1))]:
        for k in ts:
            t = k / 16
            xx = sign * 4.3 * (1-t*t)
            yy = (1-t)**2 * 8.45 + 2*(1-t)*t*9.8 + t*t*10.95
            pts.append((xx, yy))
    return list(dict.fromkeys(pts))

def polygon(points):
    return "PackedVector2Array(" + ", ".join(f"{x:.6f}, {y:.6f}" for x,y in points) + ")"

arch = curve()
roof = arch + [(4.3, 11.8), (-4.3, 11.8)]
node("PointedVault", "CSGPolygon3D", "Architecture", position=vec(0, 0, 5), polygon=polygon(roof), depth="25.0", material='SubResource("VaultStone")')
band = [(x, y-0.08) for x,y in arch] + [(x, y-0.30) for x,y in reversed(arch)]
node("VaultRibs", "Node3D", "Architecture")
for i, z in enumerate([4.8, 0, -5, -10, -15, -19.9]):
    node(f"PointedRib{i+1:02}", "CSGPolygon3D", "Architecture/VaultRibs", position=vec(0, 0, z), polygon=polygon(band), depth="0.24", material='SubResource("CarvedStone")')

node("EndWall", "StaticBody3D", "Architecture")
mesh("StoneBacking", "EndWall", (0, 5.6, -20.25), "Architecture/EndWall", layers="2")
node("CollisionShape3D", "CollisionShape3D", "Architecture/EndWall", position=vec(0, 5.5, -20.25), shape='SubResource("EndCollision")')
node("GreatDoor", "Node3D", "Architecture", position=vec(0, 0, -19.72), script='ExtResource("door_script")')
sprite("CarvedPortalAndDoubleDoor", "door", (0, 4.56, 0), 5.8, 8.7, "Architecture/GreatDoor", "Color(0.91, 0.83, 0.70, 1)")
mesh("LowerThreshold", "StepLower", (0, 0.06, 0.57), "Architecture/GreatDoor")
mesh("UpperThreshold", "StepUpper", (0, 0.12, 0.28), "Architecture/GreatDoor")
for side, x in [("Left", -3.9), ("Right", 3.9)]:
    mesh(side + "EndButtress", "EndPier", (x, 4.7, -19.7), layers="2")
    sprite(side + "EndCarving", "pier", (x, 3.7, -19.34), 1.15, 7.5, "Architecture")

for side, x, angle in [("Left", -4.3, 90), ("Right", 4.3, -90)]:
    # Effects are authored in each wall's local coordinates, so light sheets
    # and candelabra turn into the corridor together with the architecture.
    local_sign = -1 if side == "Left" else 1
    node(side + "WindowLight", "Node3D", position=vec(x,0,0), rotation_degrees=vec(0,angle,0), script='ExtResource("atmosphere")',
         window_positions='Array[Vector3]([' + ", ".join(vec(v*local_sign,0.98,0.25) for v in [-17.5,-12.5,-7.5,-2.5,2.5]) + '])',
         candle_positions='Array[Vector3]([' + ", ".join(vec(v*local_sign,2.75,0.60) for v in [-15,-10,-5,0]) + '])',
         window_height="5.45", floor_width="7.2", projection_strength="0.0", beam_strength="0.07" if side=="Left" else "0.025",
         dust_strength="0.12", candle_scale="1.1", candle_strength="1.05")
node("DoorCandlelight", "Node3D", script='ExtResource("atmosphere")',
     candle_positions='Array[Vector3]([' + vec(-3.25,2.7,-19.1) + ', ' + vec(3.25,2.7,-19.1) + '])',
     candle_scale="1.55", candle_strength="1.5")
node("DoorWarmWash", "OmniLight3D", position=vec(0,5,-16.6), light_color="Color(1, 0.68, 0.33, 1)",
     light_energy="1.1", omni_range="7.5", omni_attenuation="1.5", light_cull_mask="2")
node("Camera3D", "Camera3D", position=vec(0,1.9,2.8), fov="72.0", current="true", near="0.08", far="100.0", script='ExtResource("camera")', corridor_walk="true", pan_speed="3.5")

scene = "\n".join(lines)
scene = re.sub(r'load_steps=\d+', f'load_steps={scene.count("[ext_resource")+scene.count("[sub_resource")+1}', scene, count=1)
(SCENES / "02_corridor.tscn").write_text(scene, encoding="utf-8")
print("Built cathedral corridor, wall bay and preserved original gallery.")
