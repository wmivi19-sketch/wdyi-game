extends Area2D
## A player overlap unlocks the configured ability and consumes this pickup.
var item_id: String
var ability_id: String

func _ready() -> void:
    $Visual.color = Color(AbilityManager.metadata(ability_id).get("color", "#ffffff"))
    body_entered.connect(_collect)

func _collect(_body: Node2D) -> void:
    if AbilityManager.unlock_ability(ability_id):
        EventBus.item_collected.emit(item_id)
    queue_free()

