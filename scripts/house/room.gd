class_name Room extends Node3D
## A room that sleeps until its flag is set. Asleep: dust on everything, sheets, webs, boards and creepers (children of
## "Asleep"). Waking runs outwards from `heart`: dust lifts, sheets go, the children of "Awake" find their places.

const DUST := preload("res://art/models/house/dust.tres")

@export var flag := ""
@export var heart := Vector3.ZERO      ## where waking begins, for example the stove
@export var clean := Vector4.ZERO      ## a spot somebody keeps dusted: x, y, z, radius

@export_flags_3d_render var layer := 1 ## the lamps of other rooms do not reach this layer
@export var doors: Array[Moves] = []   ## the only ways in; while they are shut, the room is not drawn from the rest of the house
@export var box := AABB()              ## the space behind those doors

@export var inner := AABB()            ## the room itself
@export var windows: Array[AABB] = []  ## and doors to the open: each hole in the wall

const SEEN_FROM_OUTSIDE := ["Door", "FrontDoor", "BackDoor", "BalconyDoor", "TerraceDoor", "KitchenDoor"]          ## "CatDoor" is in the front door

var seen := true                       ## could you see into it from where you are?
var _dust: ShaderMaterial = DUST.duplicate()        # before _ready: the floor of the room is ready first and asks for it
var _waking: Tween

var _things: Array[GeometryInstance3D] = []
var _walls: Array[GeometryInstance3D] = []
var _painted: Array[GeometryInstance3D] = []        ## what takes the lime wash: the walls and the mud patches on them
var _lights: Array[Light3D] = []        ## the ones that throw shadows

func _ready() -> void:
	_lights.assign(find_children("*", "Light3D", true, false).filter(func(light: Light3D) -> bool: return light.shadow_enabled))
	add_to_group("quality")
	set_quality(Settings.values.quality)
	for seen: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		(_walls if seen.get_parent().name == "Walls" else _things).append(seen)
		if seen.get_parent().name == "Walls" or String(get_path_to(seen)).contains("_wall/Whole"): _painted.append(seen)
		if seen.name.contains("Door") or seen.name == "Arches": seen.layers = 1 << 14 + int(heart.y / 2.9)        # lit by the lamps of its own floor, from both sides
		if seen.layers == 1: seen.layers = layer
		elif seen.name == "Shade" or String(seen.name).trim_prefix("Cat") in SEEN_FROM_OUTSIDE: continue
		if seen.layers == 1 << 19: seen.set_instance_shader_parameter("indoors", 0.0)
		if seen.layers != 1 << 19 and seen.visibility_range_end > 0.0:       # through a window you see no further than this
			seen.visibility_range_end = 14.0
			seen.visibility_range_end_margin = 2.5
	_dust.set_shader_parameter("heart", to_global(heart))
	_dust.set_shader_parameter("clean", Vector4(to_global(Vector3(clean.x, clean.y, clean.z)).x, to_global(Vector3(clean.x, clean.y, clean.z)).y, to_global(Vector3(clean.x, clean.y, clean.z)).z, clean.w))
	Game.flag_set.connect(func(f: String, on: Variant) -> void: if f == flag and on: wake())
	Game.loaded.connect(_at_once)
	Game.flag_set.connect(func(f: String, _on: Variant) -> void: if f == "walls": _paint(1.6))
	_at_once()

## Fast has no shadows from fires and lamps.
func set_quality(quality: int) -> void:
	for light in _lights: light.shadow_enabled = quality > 0

## Called by the house when the camera or a door has moved. Walls of other floors stay: you may see them up the stairs.
func draw(eye: Vector3, indoors: bool) -> void:
	var open := not indoors or doors.is_empty() or box.has_point(eye) or doors.any(func(door: Moves) -> bool: return not door.shut)
	var near := not indoors or (eye.y - heart.y > -1.5 and eye.y - heart.y < 2.6)
	seen = near and open
	for wall in _walls: _draw(wall, open)
	for thing in _things: _draw(thing, near and (open or thing.name.contains("Door")))

func _draw(thing: GeometryInstance3D, on: bool) -> void:
	RenderingServer.instance_set_visible(thing.get_instance(), on and thing.is_visible_in_tree())

## How the room is now, without the show. Also when another story is loaded while it wakes.
func _at_once() -> void:
	if _waking: _waking.kill()
	for thing: Node3D in $Asleep.get_children() + $Awake.get_children(): thing.scale = Vector3.ONE
	var awake := Game.has_flag(flag)
	_cover(not awake); _paint(0.0)
	$Asleep.visible = not awake
	$Awake.visible = awake
	if has_node("Wake"): $Wake.process_mode = PROCESS_MODE_DISABLED if awake else PROCESS_MODE_INHERIT        # off: nobody can bump into it or use it any more

## Lime wash of your own choice: Game.flags.walls {name of the room: {"wall": colour, "band": colour}}, see decor.gd.
var _washed := {"wall": Color(0, 0, 0, 0), "band": Color(0, 0, 0, 0)}
func _paint(seconds: float) -> void:
	var mine: Dictionary = Game.flags.get("walls", {}).get(String(name), {})
	for part: String in _washed:
		var was: Color = _washed[part]; var now := Color(Home.data.limes[mine[part]].colour).srgb_to_linear() if part in mine else Color(0, 0, 0, 0)
		if was == now: continue
		if was.a == 0.0: was = Color(now, 0.0)
		_washed[part] = now; var show := func(k: float) -> void: for wall in _painted: wall.set_instance_shader_parameter(part + "_colour", was.lerp(now, k))
		if seconds: create_tween().tween_method(show, 0.0, 1.0, seconds)
		else: show.call(1.0)

func _cover(on: bool) -> void:
	_dust.set_shader_parameter("cleared", 0.0)
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if not (mesh.layers != layer or $Awake.is_ancestor_of(mesh) or mesh.name in ["Glass", "Daylight"] or mesh.get_parent().is_in_group("no_dust")): mesh.material_overlay = _dust if on else null

## What the broom has done so far (floor.gd): white where it is clean, laid over the floor by `place`.
func show_swept(clean: Texture2D, place: Transform3D, all: bool) -> void:
	_dust.set_shader_parameter("swept", clean); _dust.set_shader_parameter("to_floor", Projection(place.affine_inverse())); _dust.set_shader_parameter("blown", 1.0 if all else 0.0)

func blow_away() -> void: create_tween().tween_method(func(k: float) -> void: _dust.set_shader_parameter("blown", k), 0.0, 1.0, 1.6)

func wake() -> void:
	$Awake.visible = true
	_waking = create_tween().set_parallel()
	_waking.tween_method(func(r: float) -> void: _dust.set_shader_parameter("cleared", r), 0.0, 16.0, 4.5)
	for thing: Node3D in $Asleep.get_children():
		_waking.tween_property(thing, "scale", Vector3(1.0, 0.01, 1.0), 1.4).set_delay(_far(thing)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	for thing: Node3D in $Awake.get_children():
		thing.scale = Vector3.ONE * 0.01
		_waking.tween_property(thing, "scale", Vector3.ONE, 0.9).set_delay(_far(thing) + 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_waking.chain().tween_callback(_at_once)

func _far(thing: Node3D) -> float:
	return minf(thing.position.distance_to(heart) * 0.25, 3.0)
