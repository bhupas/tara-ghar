@tool
class_name Lamp extends Node3D
## One of the 108. It lights itself when the story lights its number, and stays lit.

@export_range(0, 108) var id := 0      ## 0 is an ordinary light that is always on
@export var energy := 1.6
@export var reach := 8.0
@export var color := Color(1.0, 0.62, 0.28)

var level := 0.0
@onready var light: OmniLight3D = $Light
@onready var glow: MeshInstance3D = $Glow

func _ready() -> void:
	light.omni_range = reach
	light.light_color = color
	glow.set_instance_shader_parameter("color", color)
	if Engine.is_editor_hint() or id == 0:
		return _show(1.0)
	_show(1.0 if id in Game.lamps else 0.0)
	Game.lamp_lit.connect(func(lit: int) -> void:
		if lit == id: create_tween().tween_method(_show, 0.0, 1.0, 2.5).set_ease(Tween.EASE_OUT))
	Game.loaded.connect(func() -> void: _show(1.0 if id in Game.lamps else 0.0))

func _process(_delta: float) -> void:
	if level > 0.0:
		var t := Time.get_ticks_msec() * 0.001 + position.x * 7.0
		light.light_energy = energy * level * (1.0 + 0.05 * sin(t * 9.0) * sin(t * 3.7) + 0.03 * sin(t * 1.3))

func _show(amount: float) -> void:
	level = amount
	light.visible = amount > 0.0
	light.light_energy = energy * amount
	glow.visible = amount > 0.0
	glow.set_instance_shader_parameter("level", amount)
