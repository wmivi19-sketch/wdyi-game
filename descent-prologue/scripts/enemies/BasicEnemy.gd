extends CharacterBody2D
## Patrol between level-defined limits and damage any overlapping player.
const Config = preload("res://scripts/utils/ConfigLoader.gd")
const Constants = preload("res://scripts/utils/Constants.gd")
var tuning: Dictionary
var patrol: Vector2
var enemy_type := "BasicEnemy"
var health: int
var direction := 1.0
var flash_left := 0.0

func _ready() -> void:
    tuning = Config.read(Constants.GAMEPLAY)["enemy"]
    health = tuning["max_health"]

func _physics_process(delta: float) -> void:
    if health <= 0:
        return
    if global_position.x >= patrol.y or is_on_wall() and direction > 0.0:
        direction = -1.0
    elif global_position.x <= patrol.x or is_on_wall() and direction < 0.0:
        direction = 1.0
    velocity.x = direction * float(tuning["speed"])
    velocity.y = minf(velocity.y + float(tuning["gravity"]) * delta, tuning["max_fall_speed"])
    move_and_slide()
    flash_left = maxf(flash_left - delta, 0.0)
    $Visual.modulate = Color("#ffe1bc") if flash_left > 0.0 else Color.WHITE
    $Visual.scale.x = direction
    for player in $Contact.get_overlapping_bodies():
        player.take_damage(int(tuning["contact_damage"]), global_position.x)

## Apply a hit once and broadcast defeat before freeing the entity.
func take_damage(amount: int) -> void:
    if health <= 0:
        return
    health -= amount
    flash_left = tuning["hit_flash"]
    if health <= 0:
        EventBus.enemy_defeated.emit(enemy_type)
        queue_free()

