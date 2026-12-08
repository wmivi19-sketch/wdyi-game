extends Node2D
## Build the level and apply progress before enabling overlapping triggers.
const Config = preload("res://scripts/utils/ConfigLoader.gd")
const Constants = preload("res://scripts/utils/Constants.gd")
const Pickup = preload("res://scenes/items/AbilityPickup.tscn")
const Enemy = preload("res://scenes/enemies/BasicEnemy.tscn")
const CHECKPOINT_SIZE := Vector2(32, 52)
const SIGN_SIZE := Vector2(235, 26)

var data: Dictionary
var progress: Dictionary
var checkpoint_id := ""
var _checkpoint_save_pending := false
var checkpoint_beacons: Dictionary[String, CanvasItem] = {}
var discovered: Array = []
var finished := false
@onready var player = $Player
@onready var hud = $HUD

func _enter_tree() -> void:
    progress = LevelManager.take_progress()
    var abilities: Variant = progress.get("abilities", [])
    AbilityManager.restore(abilities if abilities is Array else [])

func _ready() -> void:
    LevelManager.current_level = self
    data = _level_data()
    $Terrain.build(data)
    var limits: Array = data["camera_bounds"]
    player.camera.limit_left = int(limits[0])
    player.camera.limit_top = int(limits[1])
    player.camera.limit_right = int(limits[2])
    player.camera.limit_bottom = int(limits[3])
    var stored_id: Variant = progress.get("checkpoint", "")
    for checkpoint: Dictionary in data["checkpoints"]:
        if stored_id is String and stored_id == checkpoint["id"]:
            checkpoint_id = stored_id
        _add_checkpoint(checkpoint)
    var saved_discovery: Variant = progress.get("discovered", [])
    discovered = saved_discovery.duplicate() if saved_discovery is Array else []
    player.respawn(_saved_position(progress.get("position", [])))
    var stored_health: Variant = progress.get("health", player.health)
    if stored_health is float or stored_health is int:
        player.set_health(clampi(int(stored_health), 1, int(player.tuning["max_health"])))
    player.died.connect(_respawn_after_death)
    _populate()
    hud.bind(player)
    _update_checkpoint_beacons()
    EventBus.progress_restored.emit()

func _level_data() -> Dictionary:
    return Config.read(Constants.LEVEL)

func _exit_tree() -> void:
    if LevelManager.current_level == self:
        LevelManager.current_level = null

func _physics_process(_delta: float) -> void:
    if player.global_position.y > float(data["fall_y"]):
        player.die()

## Compose a snapshot over existing fields so later revisions can add data.
func save_progress() -> Error:
    if player.health <= 0:
        return ERR_UNAVAILABLE
    var result := SaveSystem.write(_snapshot())
    if result == OK:
        _checkpoint_save_pending = false
    return result

func _snapshot() -> Dictionary:
    progress.merge({
        "level": data["id"],
        "position": [player.global_position.x, player.global_position.y],
        "health": player.health,
        "abilities": AbilityManager.unlocked_abilities.keys(),
        "checkpoint": checkpoint_id,
        "discovered": discovered.duplicate()
    }, true)
    return progress.duplicate(true)

func save_slot() -> String:
    return "progress"

## Spawn actors and interactables from config after restoring unlocked IDs.
func _populate() -> void:
    for entry: Dictionary in data["enemies"]:
        var enemy := Enemy.instantiate()
        enemy.position = Config.point(entry["position"])
        enemy.patrol = Config.point(entry["patrol"])
        enemy.enemy_type = entry["type"]
        _style_enemy(enemy)
        $Entities.add_child(enemy)
    for entry: Dictionary in data["items"]:
        if AbilityManager.has_ability(entry["ability"]):
            continue
        var pickup := Pickup.instantiate()
        pickup.position = Config.point(entry["position"])
        pickup.item_id = entry["id"]
        pickup.ability_id = entry["ability"]
        $Entities.add_child(pickup)
        _style_pickup(pickup)
    for entry: Dictionary in data["hidden_regions"]:
        _add_secret(entry)
    for entry: Dictionary in data["signs"]:
        _sign(entry["text"], Config.point(entry["position"]), Color("#83a8b5"))
    if data.has("exit"):
        var exit: Dictionary = data["exit"]
        var portal := _trigger(Config.point(exit["position"]), Config.point(exit["size"]))
        _marker(portal, Vector2(35, 41), Color("#67e4d1"))
        portal.body_entered.connect(_complete)

func _style_enemy(_enemy: Node2D) -> void:
    pass

func _style_pickup(_pickup: Area2D) -> void:
    pass

## Only player bodies can activate these checkpoint, region and exit shapes.
func _trigger(at: Vector2, size: Vector2) -> Area2D:
    var area := Area2D.new()
    area.position = at
    area.collision_layer = Constants.TRIGGER
    area.collision_mask = Constants.PLAYER
    var collision := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = size
    collision.shape = rect
    area.add_child(collision)
    $Entities.add_child(area)
    return area

func _add_checkpoint(entry: Dictionary) -> void:
    var at := Config.point(entry["position"])
    var area := _trigger(at, CHECKPOINT_SIZE)
    checkpoint_beacons[entry["id"]] = _checkpoint_beacon(area)
    _sign(_checkpoint_title(entry["id"]), at + Vector2(0, -70), Color("#6bc5ff"))
    area.body_entered.connect(_checkpoint_entered.bind(entry["id"]))

func _checkpoint_beacon(area: Area2D) -> CanvasItem:
    var beacon := _marker(area, Vector2(18, 27), Color("#6bc5ff"))
    beacon.position.y = -10
    return beacon

func _update_checkpoint_beacons() -> void:
    for id in checkpoint_beacons:
        checkpoint_beacons[id].modulate.a = 1.0 if id == checkpoint_id else 0.48

func _checkpoint_title(id: String) -> String:
    return id.to_upper() + "  /  SAVE"

## A reached checkpoint stays active while a failed save waits for another attempt.
func _checkpoint_entered(_body: Node2D, id: String) -> void:
    if player.health <= 0 or (checkpoint_id == id and not _checkpoint_save_pending):
        return
    checkpoint_id = id
    _checkpoint_save_pending = true
    _update_checkpoint_beacons()
    var result := save_progress()
    if result == OK:
        EventBus.checkpoint_reached.emit(id)
    elif hud.descent_labels:
        hud.show_notice("存档写入失败", "离开后重新进入存档点即可重试。")
    else:
        hud.show_notice("Checkpoint reached", "Save failed (%s)." % error_string(result))

func _add_secret(entry: Dictionary) -> void:
    var at := Config.point(entry["position"])
    var area := _trigger(at, Config.point(entry["size"]))
    var cache := _marker(area, Vector2(22, 12), Color("#ffd078"))
    var label := _sign(entry["title"], at + Vector2(0, -46), Color("#ffd078"))
    label.visible = entry["id"] in discovered
    cache.modulate.a = 1.0 if label.visible else 0.24
    area.body_entered.connect(func(_body: Node2D) -> void:
        if entry["id"] not in discovered:
            discovered.append(entry["id"])
            label.show()
            cache.modulate.a = 1.0
            EventBus.secret_discovered.emit(entry["title"])
    )

func _complete(_body: Node2D) -> void:
    if finished or player.health <= 0:
        return
    finished = true
    EventBus.level_completed.emit()

## Fall back to the last valid checkpoint when old or invalid saves lack a position.
func _saved_position(raw: Variant) -> Vector2:
    if raw is Array and raw.size() == 2:
        if (raw[0] is float or raw[0] is int) and (raw[1] is float or raw[1] is int):
            var at := Config.point(raw)
            var bounds: Array = data["camera_bounds"]
            if Rect2(bounds[0], bounds[1], bounds[2] - bounds[0], bounds[3] - bounds[1]).has_point(at):
                return at
    return _checkpoint_position()

func _checkpoint_position() -> Vector2:
    for entry: Dictionary in data["checkpoints"]:
        if entry["id"] == checkpoint_id:
            return Config.point(entry["position"])
    return Config.point(data["spawn"])

func _respawn_after_death() -> void:
    if hud.descent_labels:
        hud.show_notice("失去意识", "返回本区域的存档点或入口。")
    else:
        hud.show_notice("Signal lost", "Reconnecting at the last beacon.")
    await get_tree().create_timer(player.tuning["death_delay"], false).timeout
    player.respawn(_checkpoint_position())

## Draw geometric markers and centered navigation labels.
func _marker(parent: Node2D, size: Vector2, tint: Color) -> Polygon2D:
    var shape := Polygon2D.new()
    shape.polygon = PackedVector2Array([
        Vector2(0, -size.y), Vector2(size.x, 0), Vector2(0, size.y), Vector2(-size.x, 0)
    ])
    shape.color = tint
    parent.add_child(shape)
    return shape

func _sign(title: String, at: Vector2, tint: Color) -> Label:
    var label := Label.new()
    label.size = SIGN_SIZE
    label.position = at - SIGN_SIZE / 2.0
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_color_override("font_color", tint)
    label.add_theme_font_size_override("font_size", 12)
    label.text = title
    $Signs.add_child(label)
    return label

