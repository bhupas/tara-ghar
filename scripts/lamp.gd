@tool
class_name Lamp extends Node3D
## One of the 108. It lights itself when the story lights its number, and stays lit.

@export_range(0, 108) var id := 0      ## 0 is an ordinary light that is always on
@export var energy := 1.6
@export var reach := 8.0
@export var color := Color(1.0, 0.62, 0.28)
@export var flame := false        ## stands in an open lantern, where one sees the fire itself

const NEAR := 65.0       ## further away a lamp is only its glow

var level := 0.0
var lift := -1.0         ## metres its far glow hangs higher, so that no hill hides it from the star seat; -1: not worked out yet
var waiting := false
@onready var light: OmniLight3D = $Light
@onready var glow: MeshInstance3D = $Glow

func _ready() -> void:
	light.omni_range = reach
	light.light_color = color
	glow.set_instance_shader_parameter("color", color)
	set_process(false)
	if Engine.is_editor_hint(): return _show(1.0)
	if id == 0: return _show(1.0)
	_show(1.0 if id in Game.lamps else 0.0)
	Game.lamp_lit.connect(func(lit: int) -> void:
		if lit == id: create_tween().tween_method(_show, 0.0, 1.0, 2.5).set_ease(Tween.EASE_OUT))
	Game.loaded.connect(func() -> void: _show(1.0 if id in Game.lamps else 0.0))

## the flame moves a little
func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001 + position.x * 7.0
	light.light_energy = energy * level * (1.0 + 0.05 * sin(t * 9.0) * sin(t * 3.7) + 0.03 * sin(t * 1.3))

## Twice a second while lit: only near the camera does a lamp shine on things and flicker. The light itself fades out before NEAR.
func look() -> void:
	var camera := get_viewport().get_camera_3d()
	light.visible = level > 0.0 and (Engine.is_editor_hint() or camera != null and camera.global_position.distance_to(global_position) < NEAR)
	set_process(light.visible and not Engine.is_editor_hint())
	if level > 0.0 and not waiting and not Engine.is_editor_hint():
		waiting = true
		get_tree().create_timer(0.5).timeout.connect(_again)

func _again() -> void:
	waiting = false
	look()

func _show(amount: float) -> void:
	level = amount
	if amount > 0.0 and lift < 0.0 and is_inside_tree() and not Engine.is_editor_hint():
		lift = _over_the_hills()
		glow.set_instance_shader_parameter("lift", lift)
	light.light_energy = energy * amount
	glow.visible = amount > 0.0
	glow.set_instance_shader_parameter("level", amount)
	$Flame.visible = flame and amount > 0.0
	$Flame.set_instance_shader_parameter("level", amount)
	look()

func _over_the_hills() -> float:
	var eye: Array = Ground.world.star_seat
	var from := Vector3(eye[0], eye[1], eye[2])
	var to := global_position
	var need := 0.0
	for i in range(8, 197):
		var t := i / 200.0
		var p := from.lerp(to, t)
		need = maxf(need, (Ground.height(p.x, p.z) - p.y) / t + 0.5)
	return minf(need, 40.0)
