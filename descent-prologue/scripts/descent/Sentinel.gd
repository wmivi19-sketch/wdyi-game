extends Sprite2D
## Animate the guard in place while its physics controller owns the patrol.

var actor: CharacterBody2D
var elapsed := 0.0


func _process(delta: float) -> void:
    elapsed += delta
    if absf(actor.velocity.x) > 1.0:
        frame = int(elapsed * 8.0) % hframes
    else:
        frame = 0
