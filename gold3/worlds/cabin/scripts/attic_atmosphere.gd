extends Node3D
## 缓存节点并以场景配置为基准，避免每帧覆盖美术设置。
@export_range(0.0, 0.2, 0.005) var flicker_strength: float = 0.045
var elapsed: float = 0.0
var _base_energy: float = 1.0
var _base_alpha: float = 1.0
var _base_scale: Vector3
var _base_position: Vector3
var _fire_height: float = 0.0
@onready var _light: OmniLight3D = get_node_or_null("Lighting/FireGlow")
@onready var _fire: Sprite3D = get_node_or_null("Hearth/Fire")

func _ready() -> void:
	if _light == null or _fire == null:
		set_process(false)
		return
	_base_energy = _light.light_energy
	_base_alpha = _fire.modulate.a
	_base_scale = _fire.scale
	_base_position = _fire.position
	_fire_height = _fire.texture.get_height() * _fire.pixel_size * _base_scale.y

func _process(delta: float) -> void:
	elapsed += delta
	var wave := sin(elapsed * 6.7) + 0.55 * sin(elapsed * 13.1)
	_light.light_energy = _base_energy * (1.0 + flicker_strength * wave)
	_fire.modulate.a = clampf(_base_alpha * (0.96 + flicker_strength * sin(elapsed * 5.3)), 0.0, 1.0)
	var stretch := 1.0 + 0.022 * sin(elapsed * 8.1) + 0.012 * sin(elapsed * 13.7)
	_fire.scale = _base_scale * Vector3(1.0 + 0.018 * sin(elapsed * 6.1), stretch, 1.0)
	_fire.position = _base_position + Vector3(0, _fire_height * (stretch - 1.0) * 0.5, 0)
