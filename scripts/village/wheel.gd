extends Node3D
## The mill wheel: stands still until its lamp is lit, then turns under the water. It only moves while you see it.

@export var lamp := 64
var speed := 0.0

func _ready() -> void:
	var seen := VisibleOnScreenNotifier3D.new(); seen.aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4)); add_child(seen)
	var look := func(_lit := 0) -> void: set_process(lamp in Game.lamps and seen.is_on_screen())
	seen.screen_entered.connect(look); seen.screen_exited.connect(look); Game.lamp_lit.connect(look); Game.loaded.connect(look)
	look.call()

func _process(delta: float) -> void:
	speed = move_toward(speed, 0.9, delta * 0.3)
	rotation.z -= speed * delta
