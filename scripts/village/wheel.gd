extends Node3D
## The mill wheel: stands still until its lamp is lit, then turns under the water.

@export var lamp := 64
var speed := 0.0

func _process(delta: float) -> void:
	speed = move_toward(speed, 0.9 if lamp in Game.lamps else 0.0, delta * 0.3)
	rotation.z -= speed * delta
