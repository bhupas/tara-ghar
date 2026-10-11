extends Interactable
## Turns the lamp beside it down and up again, once the story has lit it.

@export var lamp: Lamp

func _ready() -> void:
	used.connect(func() -> void:
		lamp.visible = not lamp.visible
		Sound.play("lamp_on" if lamp.visible else "lamp_off", global_position))

func _process(_delta: float) -> void:
	enabled = lamp.level > 0.0
	prompt = "Turn down" if lamp.visible else "Light"
