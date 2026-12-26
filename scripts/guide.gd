class_name Guide extends Control
## Where to go and what to do: a golden spark over the next thing, a red cross for it on the small map, the way left in metres,
## and in the beginning which key does what. A hint goes away for good once you have done it.

const SPARK := 45.0                  ## metres from which the spark is seen
const HERE := 9.0                    ## so near, your own mark has done its work

@export var ui: UI
@onready var small: Control = $"../Minimap"
@onready var zoom: float = small.material.get_shader_parameter("zoom")

var thing: Interactable              ## the next thing to use, if the story knows one and it is there
var goal := Vector3.INF              ## it, or the place of today's goal, or the nearest wish. INF: nothing to find
var _hints: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/hints.json"))
var _hint := {}
var _done := 0.0
var _wait := 0.0
var _time := 0.0

func _ready() -> void:
	$Spark.draw.connect(_draw_spark)
	small.get_node("Mark").draw.connect(func() -> void: draw_mark(small.get_node("Mark"), Vector2.ZERO))
	Story.step_changed.connect(func(_step: Dictionary) -> void: _wait = 0.0)

func _process(delta: float) -> void:
	if ui.player == null or not is_visible_in_tree(): return
	_time += delta; _wait -= delta
	if _wait <= 0.0: _wait = 0.5; look()
	_show_spark(delta)
	$Hint.visible = ui.mode == "play" and not ui.get_node("Talk").visible          # somebody who calls out comes first
	_put(small.get_node("Goal"), goal)
	var mark: Array = Game.flags.get("mark", [])
	_put(small.get_node("Mark"), Vector3(mark[0], 0.0, mark[1]) if mark else Vector3.INF)
	if _hint and _hint.get("for", 0.0) > 0.0 and _hint.do.any(func(action: String) -> bool: return Input.is_action_pressed(action)):
		_done += delta
		if _done > _hint["for"]: _learnt()

func _input(event: InputEvent) -> void:
	if _hint and "for" not in _hint and is_visible_in_tree() and _hint.do.any(func(action: String) -> bool: return event.is_action_pressed(action)): _learnt()

## Twice a second: what is next, how far it is, and which key you may not know yet.
func look() -> void:
	var here := ui.player.global_position
	thing = Story.find(here)
	if thing: goal = thing.global_position
	elif Story.step.at: goal = UI.place(Story.step.at)
	else: goal = ui.nearest_open()
	var far := Vector2(goal.x - here.x, goal.z - here.z).length()
	$"../Goal".text = Story.step.today + (("    " + metres(far)) if goal != Vector3.INF and far > 25.0 else "")
	var mark: Array = Game.flags.get("mark", [])
	if mark and Vector2(mark[0] - here.x, mark[1] - here.z).length() < HERE: Game.flags.erase("mark")
	_hint = {}
	for hint: Dictionary in _hints:
		if Game.flags.get("knows_" + hint.id) or (hint.on == "bike") != (ui.player.bike != null) or far > hint.get("near", INF) or not Story.holds(hint.get("when", "!never")): continue
		_hint = hint; break
	$Hint.text = "" if Decor.held else _hint.get("touch" if Touch.on else "keys", "")

static func metres(far: float) -> String: return "%d m" % snappedi(far, 10)

func _learnt() -> void:
	Game.flags["knows_" + _hint.id] = true
	_hint = {}; _done = 0.0; _wait = 1.0; $Hint.text = ""

## The spark floats over people's heads, and over the middle of everything else.
func _over(what: Interactable) -> Vector3:
	var middle := what.global_position
	for part in what.get_children(): if part is CollisionShape3D: middle = part.global_position
	return middle + Vector3.UP * (1.15 if what.id.begins_with("talk_") else 0.4)

func _show_spark(delta: float) -> void:
	var clear := 0.0
	if is_instance_valid(thing) and thing.is_inside_tree() and ui.mode == "play" and ui.player.aim != thing:
		var camera := ui.player.camera; var at := _over(thing); var far := camera.global_position.distance_to(at)
		if not camera.is_position_behind(at) and far < SPARK:
			clear = smoothstep(SPARK, SPARK * 0.7, far)
			$Spark.position = camera.unproject_position(at) + Vector2(0, sin(_time * 2.2) * 5.0)
			$Spark.scale = Vector2.ONE * lerpf(1.3, 0.7, far / SPARK) * (1.0 + 0.12 * sin(_time * 3.7))
	$Spark.modulate.a = move_toward($Spark.modulate.a, clear, delta * 3.0)

## On the small map, and at its edge if it is further away.
func _put(pin: Control, at: Vector3) -> void:
	pin.visible = at != Vector3.INF
	if not pin.visible: return
	var rig := ui.player.rig
	var way := (Vector2(at.x - rig.global_position.x, at.z - rig.global_position.z) / Ground.SIZE / zoom).rotated(rig.rotation.y)
	pin.position = small.size * (Vector2(0.5, 0.5) + way.limit_length(0.44)) - pin.size / 2.0

func _draw_spark() -> void:
	for ring in 6: $Spark.draw_circle(Vector2.ZERO, 5.0 + ring * 4.5, Color(1.0, 0.72, 0.25, 0.09), true, -1.0, true)
	var star := PackedVector2Array()
	for i in 8: star.append(Vector2.UP.rotated(i * TAU / 8.0) * (4.0 if i % 2 else 15.0 if i % 4 == 0 else 10.0))
	$Spark.draw_colored_polygon(star, Color(1.0, 0.93, 0.7))

## The mark you set yourself, on both maps.
static func draw_mark(on: Control, at: Vector2) -> void:
	on.draw_circle(at, 9.0, Color(0.98, 0.95, 0.86), true, -1.0, true); on.draw_circle(at, 6.0, Color(0.13, 0.36, 0.55), true, -1.0, true)
