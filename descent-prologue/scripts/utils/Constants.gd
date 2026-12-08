extends RefCounted
## Shared collision masks and configuration paths.
const GROUND := 1
const WALL := 2
const TRIGGER := 4
const PLAYER := 8
const ENEMY := 16
const TERRAIN := GROUND | WALL
const GAMEPLAY := "res://config/gameplay.json"
const ABILITIES := "res://config/abilities_config.json"
const LEVEL := "res://config/level1_config.json"

