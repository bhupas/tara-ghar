class_name Moves extends Interactable
## A thing with two poses: a door, a shutter, a drawer, a tap, an eyelid. Use it to go back and forth.
## Give it a flag instead and it moves by itself, once, when the story sets that flag.

signal swung                          ## it starts to open, or has just closed

@export var turn := Vector3.ZERO       ## degrees from the first pose to the second
@export var shift := Vector3.ZERO      ## metres from the first pose to the second
@export var seconds := 0.9
@export var prompt_back := "Close"     ## the prompt in the second pose
@export var flag := ""
@export var falls := false             ## speeds up and bounces, like something heavy
@export var shows: Node3D              ## only there in the second pose, like running water
@export var sound := ""

var moved := false
var shut := true                       ## in the first pose and still
var _tween: Tween
@onready var _first := transform
@onready var _prompt := prompt

func _ready() -> void:
	used.connect(func() -> void: if flag == "": go(not moved))
	if flag != "":
		Game.flag_set.connect(func(f: String, on: Variant) -> void: if f == flag and bool(on) != moved: go(bool(on)))
		Game.loaded.connect(_at_once)
	_at_once()

## The saved pose, without animation.
func _at_once() -> void:
	if _tween: _tween.kill()
	moved = flag != "" and Game.has_flag(flag)
	_pose(1.0 if moved else 0.0)
	_settle()
	if is_inside_tree(): reset_physics_interpolation()

func go(to_second: bool) -> void:
	moved = to_second
	if sound != "": Sound.play(sound, global_position)
	if shows: shows.visible = moved
	_solid(false)                      # never pushes or traps anyone while it swings
	prompt = prompt_back if moved else _prompt
	shut = false; swung.emit()
	if _tween: _tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_method(_pose, 0.0 if moved else 1.0, 1.0 if moved else 0.0, seconds).set_trans(Tween.TRANS_BOUNCE if falls else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if falls else Tween.EASE_IN_OUT)
	_tween.tween_callback(_settle)

func _pose(t: float) -> void:
	transform = _first * Transform3D(Basis.from_euler(turn * t * PI / 180.0), Vector3.ZERO)
	position += shift * t

func _settle() -> void:
	shut = not moved; swung.emit()
	prompt = prompt_back if moved else _prompt
	if shows: shows.visible = moved
	_solid(not moved)

func _solid(on: bool) -> void:
	for shape: CollisionShape3D in find_children("*", "CollisionShape3D", true, false):
		if shape.get_parent() is StaticBody3D: shape.set_deferred("disabled", not on)
