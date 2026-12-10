extends Interactable
## Turns the lamp beside it down and up again, once the story has lit it. Before that it is not in the way.

@export var lamp: Lamp

func _ready() -> void:
	used.connect(func() -> void:
		lamp.visible = not lamp.visible
		Sound.play("lamp_on" if lamp.visible else "lamp_off", global_position)
		_look())
	Game.lamp_lit.connect(func(_lit: int) -> void: _look())
	Game.loaded.connect(_look)
	_look()

func _look() -> void:
	collision_layer = 4 if lamp.id in Game.lamps else 0
	prompt = "Turn down" if lamp.visible else "Light"
