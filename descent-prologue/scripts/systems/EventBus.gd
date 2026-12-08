extends Node
## Publishers emit typed signals → connected HUD and gameplay listeners react.
signal player_damaged(amount: int)
signal enemy_defeated(enemy_type: String)
signal checkpoint_reached(checkpoint_id: String)
signal item_collected(item_id: String)
signal ability_unlocked(ability_name: String)
signal secret_discovered(title: String)
signal progress_restored
signal level_completed

