class_name Room extends Node3D
## A room that sleeps until its flag is set. Asleep: dust on everything, sheets, webs, boards and creepers (children of
## "Asleep"). Waking runs outwards from `heart`: dust lifts, sheets go, the children of "Awake" find their places.

const DUST := preload("res://art/models/house/dust.tres")

@export var flag := ""
@export var heart := Vector3.ZERO      ## where waking begins, for example the stove
@export var clean := Vector4.ZERO      ## a spot somebody keeps dusted: x, y, z, radius

var _dust: ShaderMaterial

func _ready() -> void:
	_dust = DUST.duplicate()
	_dust.set_shader_parameter("heart", to_global(heart))
	_dust.set_shader_parameter("clean", Vector4(to_global(Vector3(clean.x, clean.y, clean.z)).x, to_global(Vector3(clean.x, clean.y, clean.z)).y, to_global(Vector3(clean.x, clean.y, clean.z)).z, clean.w))
	Game.flag_set.connect(func(f: String, on: Variant) -> void: if f == flag and on: wake())
	Game.loaded.connect(_at_once)
	_at_once()

func _at_once() -> void:
	var awake := Game.has_flag(flag)
	_cover(not awake)
	$Asleep.visible = not awake
	$Awake.visible = awake

func _cover(on: bool) -> void:
	_dust.set_shader_parameter("cleared", 0.0)
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if not ($Awake.is_ancestor_of(mesh) or mesh.name in ["Glass", "Daylight"] or mesh.get_parent().is_in_group("no_dust")): mesh.material_overlay = _dust if on else null

func wake() -> void:
	$Awake.visible = true
	var tween := create_tween().set_parallel()
	tween.tween_method(func(r: float) -> void: _dust.set_shader_parameter("cleared", r), 0.0, 16.0, 4.5)
	for thing: Node3D in $Asleep.get_children():
		tween.tween_property(thing, "scale", Vector3(1.0, 0.01, 1.0), 1.4).set_delay(_far(thing)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	for thing: Node3D in $Awake.get_children():
		thing.scale = Vector3.ONE * 0.01
		tween.tween_property(thing, "scale", Vector3.ONE, 0.9).set_delay(_far(thing) + 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(_at_once)

func _far(thing: Node3D) -> float:
	return minf(thing.position.distance_to(heart) * 0.25, 3.0)
