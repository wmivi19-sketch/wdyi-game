extends Node
## Register data → unlock ID → notify listeners → player installs the component.
const Config = preload("res://scripts/utils/ConfigLoader.gd")
const Constants = preload("res://scripts/utils/Constants.gd")
const Component = preload("res://scripts/abilities/AbilityComponent.gd")

signal ability_unlocked(ability_name: String)
var ability_components: Dictionary = {}
var unlocked_abilities: Dictionary = {}

func _ready() -> void:
    for id: String in Config.read(Constants.ABILITIES):
        var data: Dictionary = Config.read(Constants.ABILITIES)[id]
        register_ability(id, data["component"], data)

## Register a component script and its parameters and HUD metadata.
func register_ability(id: String, path: String, data: Dictionary = {}) -> void:
    var script := load(path) as Script
    if script == null or not script.can_instantiate():
        push_error("Can't load ability %s from %s" % [id, path])
        return
    ability_components[id] = {"script": script, "data": data}

## Unlock a registered ID once and publish the change.
func unlock_ability(id: String) -> bool:
    if not ability_components.has(id) or has_ability(id):
        return false
    unlocked_abilities[id] = true
    ability_unlocked.emit(id)
    EventBus.ability_unlocked.emit(id)
    return true

func has_ability(id: String) -> bool:
    return unlocked_abilities.has(id)

## Replace the active set using known IDs from a save.
func restore(ids: Array) -> void:
    unlocked_abilities.clear()
    for id: Variant in ids:
        if id is String and ability_components.has(id):
            unlocked_abilities[id] = true

## Create a fresh player-owned runtime instance.
func create_component(id: String) -> Component:
    var entry: Dictionary = ability_components[id]
    var instance := entry["script"].new() as Component
    if instance != null:
        instance.params = entry["data"].get("params", {}).duplicate(true)
    else:
        push_error("Ability %s must extend AbilityComponent" % id)
    return instance

func metadata(id: String) -> Dictionary:
    return ability_components[id]["data"]

