extends CanvasLayer
## Render player health, all registered ability icons and transient event feedback.
const NOTICE_DURATION := 3.5
const ACTIVE := Color("#d8f3f4")
const MUTED := Color("#526578")
const ABILITY_NAMES := {"double_jump": "二段跳", "dash": "冲刺", "wall_climb": "攀墙"}
const ABILITY_HINTS := {
    "double_jump": "在空中再按一次空格。",
    "dash": "按 K 冲刺。",
    "wall_climb": "朝墙移动，同时按 W 上攀或 S 下滑。",
}

@export var descent_labels := false
@onready var health_label: Label = $Layout/Top/Health
@onready var slots: HBoxContainer = $Layout/Top/Slots
@onready var notice: PanelContainer = $Layout/Notice
@onready var title_label: Label = $Layout/Notice/Copy/Title
@onready var detail_label: Label = $Layout/Notice/Copy/Detail
var remaining := 0.0

func _ready() -> void:
    set_process(false)
    EventBus.ability_unlocked.connect(_ability_unlocked)
    EventBus.checkpoint_reached.connect(func(id: String) -> void:
        if descent_labels:
            show_notice("已存档 · " + id, "复活时回到此处。")
        else:
            show_notice("Checkpoint · " + id.capitalize(), "Respawn beacon synchronized.")
    )
    EventBus.secret_discovered.connect(func(title: String) -> void:
        show_notice(title, "发现隐藏区域。" if descent_labels else "Hidden region discovered.")
    )
    EventBus.enemy_defeated.connect(func(_enemy_type: String) -> void:
        if remaining <= 0.0:
            show_notice("守卫已击败" if descent_labels else "Patrol cleared", "")
    )

func bind(player: Node) -> void:
    player.health_changed.connect(_health_changed)
    _health_changed(player.health, int(player.tuning["max_health"]))
    _refresh_slots()

func _health_changed(current: int, maximum: int) -> void:
    health_label.text = "%s  %s%s  %d/%d" % [
        "生命" if descent_labels else "VITALS", "◆".repeat(current), "◇".repeat(maximum - current), current, maximum
    ]

func _refresh_slots() -> void:
    for child in slots.get_children():
        slots.remove_child(child)
        child.queue_free()
    for id: String in AbilityManager.ability_components:
        var unlocked := AbilityManager.has_ability(id)
        if descent_labels and not unlocked:
            continue
        var meta := AbilityManager.metadata(id)
        var label := Label.new()
        var title: String = meta.get("title", id)
        var color := Color(meta.get("color", ACTIVE)) if unlocked else MUTED
        label.text = "%s  %s" % [meta.get("icon", "■"), ABILITY_NAMES.get(id, title) if descent_labels else title]
        label.add_theme_color_override("font_color", color)
        if descent_labels:
            label.add_theme_font_size_override("font_size", 12)
            label.add_theme_stylebox_override("normal", descent_badge(color))
        slots.add_child(label)

func ability_summary() -> String:
    var statuses := PackedStringArray()
    for id: String in AbilityManager.ability_components:
        var meta := AbilityManager.metadata(id)
        var name: String = ABILITY_NAMES.get(id, meta.get("title", id))
        var status := "已解锁" if AbilityManager.has_ability(id) else "未解锁"
        statuses.append("%s %s" % [name, status])
    return "  ·  ".join(statuses)

static func descent_badge(accent: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#151923ed")
    style.border_color = Color(accent, 0.72)
    style.border_width_bottom = 1
    style.content_margin_left = 8.0
    style.content_margin_right = 8.0
    style.content_margin_top = 3.0
    style.content_margin_bottom = 3.0
    return style

func _ability_unlocked(id: String) -> void:
    _refresh_slots()
    var meta := AbilityManager.metadata(id)
    if descent_labels:
        show_notice("已解锁 · " + ABILITY_NAMES.get(id, meta.get("title", id)),
            ABILITY_HINTS.get(id, meta.get("hint", "")))
    else:
        show_notice(meta.get("title", id) + " unlocked", meta.get("hint", ""))

func show_notice(heading: String, detail: String) -> void:
    title_label.text = heading
    detail_label.text = detail
    detail_label.visible = not detail.is_empty()
    remaining = NOTICE_DURATION
    notice.show()
    set_process(true)

func _process(delta: float) -> void:
    remaining -= delta
    if remaining <= 0.0:
        notice.hide()
        set_process(false)

