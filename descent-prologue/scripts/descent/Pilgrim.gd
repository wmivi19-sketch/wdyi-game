extends Sprite2D
## Animation follows the existing controller's motion states and collision body.
const Player = preload("res://scripts/player/PlayerController.gd")
const State = preload("res://scripts/player/PlayerState.gd").Value
const SHADOW_REACH := 36.0

var actor: Player
var dust_tint: Color
var _shadow: Sprite2D
var _dust: CPUParticles2D
var _feet_y: float
var _elapsed := 0.0
var _fall_speed := 0.0
var _compression := 0.0


func _ready() -> void:
    _feet_y = actor.body_half_height()
    position.y = -1.0
    var falloff := Gradient.new()
    falloff.offsets = PackedFloat32Array([0.0, 0.36, 1.0])
    falloff.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.58), Color(1, 1, 1, 0)])
    var shadow_texture := GradientTexture2D.new()
    shadow_texture.width = 48
    shadow_texture.height = 48
    shadow_texture.fill = GradientTexture2D.FILL_RADIAL
    shadow_texture.fill_from = Vector2(0.5, 0.5)
    shadow_texture.fill_to = Vector2(1.0, 0.5)
    shadow_texture.gradient = falloff
    _shadow = Sprite2D.new()
    _shadow.name = "FootShadow"
    _shadow.texture = shadow_texture
    _shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    _shadow.z_index = -2
    _shadow.hide()
    actor.add_child(_shadow)
    _dust = _make_landing_dust()
    actor.add_child(_dust)


func _physics_process(delta: float) -> void:
    if actor.state == State.DEATH:
        _fall_speed = 0.0
        _shadow.hide()
        return

    var feet := actor.global_position + Vector2(0.0, _feet_y)
    var grounded := actor.is_grounded()
    _place_shadow(feet, grounded)
    _compression = move_toward(_compression, 0.0, delta * 0.9)
    if grounded:
        if _fall_speed > 135.0:
            var impact := smoothstep(135.0, 390.0, _fall_speed)
            _compression = lerpf(0.045, 0.115, impact)
            _dust.global_position = (feet + Vector2(2.0 * actor.facing, -1.0)).round()
            _dust.amount = roundi(lerpf(3.0, 7.0, impact))
            _dust.restart()
        _fall_speed = 0.0
    else:
        _fall_speed = maxf(actor.velocity.y, 0.0)


func _place_shadow(feet: Vector2, grounded: bool) -> void:
    var x := feet.x + 2.0 * actor.facing
    var projected_stair := grounded and actor.ground_motion.is_valid()
    var floor_y := feet.y if projected_stair else _floor_below(Vector2(x, feet.y), SHADOW_REACH)
    if grounded and absf(floor_y - feet.y) > 3.0:
        # The facing offset can put the shadow past the edge while a boot is on it.
        x = feet.x
        floor_y = _floor_below(feet, 3.0)
    _shadow.visible = floor_y != INF
    if not _shadow.visible:
        return

    var distance := clampf((floor_y - feet.y) / SHADOW_REACH, 0.0, 1.0)
    var radius := lerpf(13.0, 18.0, distance)
    var left := radius if projected_stair else _shadow_radius(Vector2(x, floor_y), -radius)
    var right := radius if projected_stair else _shadow_radius(Vector2(x, floor_y), radius)
    _shadow.global_position = Vector2(x + (right - left) * 0.5, floor_y + 0.75)
    _shadow.global_scale = Vector2((left + right) / 48.0, lerpf(6.0, 10.0, distance) / 48.0)
    _shadow.self_modulate = Color(0.036, 0.043, 0.064, 0.74 * pow(1.0 - distance, 1.6))


func _shadow_radius(center: Vector2, radius: float) -> float:
    # Keep the shadow on this tread when the adjacent floor is at another height.
    for fraction: float in [1.0, 0.72, 0.46, 0.23]:
        var floor_y := _floor_below(center + Vector2(radius * fraction, 0), 4.0)
        if absf(floor_y - center.y) < 3.0:
            return absf(radius) * fraction
    return 0.0


func _floor_below(at: Vector2, reach: float) -> float:
    var query := PhysicsRayQueryParameters2D.create(at - Vector2(0, 5),
        at + Vector2(0, reach), actor.collision_mask)
    var hit := actor.get_world_2d().direct_space_state.intersect_ray(query)
    if hit.is_empty() or hit["normal"].y > -0.65:
        return INF
    return hit["position"].y


func _make_landing_dust() -> CPUParticles2D:
    var dust := CPUParticles2D.new()
    dust.name = "LandingDust"
    dust.z_index = -1
    dust.emitting = false
    dust.one_shot = true
    dust.explosiveness = 1.0
    dust.lifetime = 0.28
    dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
    dust.emission_rect_extents = Vector2(6.0, 0.5)
    dust.direction = Vector2.UP
    dust.spread = 76.0
    dust.gravity = Vector2(0.0, 42.0)
    dust.initial_velocity_min = 13.0
    dust.initial_velocity_max = 33.0
    dust.scale_amount_min = 1.0
    dust.scale_amount_max = 1.7
    var fade := Gradient.new()
    fade.colors = PackedColorArray([dust_tint, Color(dust_tint, 0.0)])
    dust.color_ramp = fade
    return dust


func _process(delta: float) -> void:
    _elapsed += delta
    scale = Vector2(1.0 + _compression * 0.35, 1.0 - _compression)
    position.y = _feet_y - (_feet_y + 1.0) * scale.y
    match actor.state:
        State.RUN:
            frame = int(_elapsed * 11.0) % hframes
        State.JUMP:
            frame = 2
        _:
            frame = 0
