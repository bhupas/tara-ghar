extends Node3D
## Here only while something is true: fire, smoke, steam, a gift, the warm glow of a window at night.
## Lights fade and flicker, particles start and stop, meshes get their level through the shader or grow.

@export var flag := ""
@export var lamp := 0                  ## or while this lamp is lit
@export var seconds := 1.8
@export var flicker := 0.12

var level := 0.0
var _energy := {}

func _ready() -> void:
	for light: Light3D in find_children("*", "Light3D", true, false): _energy[light] = light.light_energy
	Game.flag_set.connect(func(f: String, _v: Variant) -> void: if f == flag: _change())
	Game.lamp_lit.connect(func(id: int) -> void: if id == lamp: _change())
	Game.loaded.connect(func() -> void: _show(1.0 if _on() else 0.0))
	_show(1.0 if _on() else 0.0)

func _on() -> bool:
	return lamp in Game.lamps if lamp else Game.has_flag(flag)

func _change() -> void:
	create_tween().tween_method(_show, level, 1.0 if _on() else 0.0, seconds).set_ease(Tween.EASE_OUT)

func _show(to: float) -> void:
	level = to
	set_process(level > 0.0 and not _energy.is_empty())
	for light: Light3D in _energy:
		light.visible = level > 0.0
		light.light_energy = _energy[light] * level
	for part: GPUParticles3D in find_children("*", "GPUParticles3D", true, false): part.emitting = level > 0.5
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.visible = level > 0.0
		mesh.set_instance_shader_parameter("level", level)

func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001 + position.z
	for light: Light3D in _energy: light.light_energy = _energy[light] * level * (1.0 + flicker * (sin(t * 11.0) * sin(t * 5.3) + 0.5 * sin(t * 2.1)))
