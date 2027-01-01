class_name Guide extends Control
## Where to go and what to do: a golden star that flies ahead of you along the road and waits over the next thing, the same star on the small map,
## and in the beginning which key does what. A hint goes away for good once you have done it: held one of the keys in `do`,
## or been where it leads, however you got there: whoever takes you there sets the flag knows_<its id>. A thumb presses no key on its way through the tablet.

const CLOSE := 45.0                  ## metres: from here the star flies straight to the thing itself, unless deep water lies between
const LEAD := 14.0                   ## metres it keeps ahead of you, half as many again by bicycle
const HIGH := 2.3                    ## and above the road
const HERE := 9.0                    ## so near, your own mark has done its work
const ZOOM := 1.0                    ## points to a metre on the small map
const HOUSE := preload("res://art/ui/icons/house.svg")
const WHEELS := preload("res://art/ui/icons/bicycle.svg")
const PIN := preload("res://art/ui/icons/map_pin.svg")
const PAPER := Color(1.0, 0.985, 0.95)
const DARK := Color(0.227, 0.071, 0.157)
const GOLD := Color(1.0, 0.765, 0.361)

@export var ui: UI
@export var glow: Texture2D
@onready var small: Control = $"../Minimap"
@onready var pins: Control = small.get_node("Glass/Pins")

var thing: Interactable              ## the next thing to use, if the story knows one and it is there
var goal := Vector3.INF              ## it, or the place of today's goal, or the nearest wish. INF: nothing to find
var at := Vector3.INF                ## where the star is just now
var _to := Vector3.INF               ## where it leads you: to your own mark, if you set one, or to the goal
var _there := Vector3.INF            ## where it is flying
var _left := 0.0                     ## metres you still have to go
var _lead := Lead.new()
var _shown := PackedVector3Array()    ## the way that lies on the small map
var _edge := 0.0                     ## 1 while it waits at the edge of the glass
var _turn := 0.0                     ## where its arrow points then
var _news := false                   ## a step of the story is done: the star is glad
var _dust := []                      ## what falls from it: [place, speed, age]
var _hints: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/hints.json"))
var _hint := {}
var _done := 0.0
var _wait := 0.0
var _soon := 0.0
var _time := 0.0
var _home := UI.place("tara_ghar")

func _ready() -> void:
	$Star.draw.connect(_draw_star); $Dust.draw.connect(_draw_dust)
	pins.draw.connect(_draw_pins)
	Story.step_changed.connect(func(_step: Dictionary) -> void: _wait = 0.0; _news = true)

func _process(delta: float) -> void:
	if ui.player == null or not is_visible_in_tree(): return
	_time += delta; _wait -= delta; _soon -= delta
	if _wait <= 0.0: _wait = 0.5; look()
	if _soon <= 0.0: _soon = 0.2; _fly()
	_show_star(delta); pins.queue_redraw()
	$Hint.visible = ui.mode == "play" and not ui.get_node("Talk").visible          # somebody who calls out comes first
	if _hint and _hint.get("for", 0.0) > 0.0 and _hint.do.any(func(action: String) -> bool: return Input.is_action_pressed(action)):
		_done += delta
		if _done > _hint["for"]: _learnt()

func _input(event: InputEvent) -> void:
	if _hint and "for" not in _hint and is_visible_in_tree() and _hint.do.any(func(action: String) -> bool: return event.is_action_pressed(action)): _learnt()

## Twice a second: what is next, how far it is, and which key you may not know yet.
func look() -> void:
	var here := ui.player.global_position
	_arrive(here); thing = Story.find(here)
	if thing: goal = thing.global_position
	elif Story.step.at: goal = UI.place(Story.step.at)
	else: goal = ui.nearest_open()
	var far := Vector2(goal.x - here.x, goal.z - here.z).length()
	$"../Goal".text = Story.step.today
	var mark: Array = Game.flags.get("mark", [])
	if mark and Vector2(mark[0] - here.x, mark[1] - here.z).length() < HERE: Game.flags.erase("mark"); mark = []
	_to = Vector3(mark[0], Ways.height(mark[0], mark[1]), mark[1]) if mark else goal
	_hint = {}
	for hint: Dictionary in _hints:
		if Game.flags.get("knows_" + hint.id) or (hint.on == "bike") != (ui.player.bike != null) or far > hint.get("near", INF) or not Story.holds(hint.get("when", "!never")): continue
		_hint = hint; break
	$Hint.text = "" if Decor.held else _hint.get("touch" if Touch.on else "keys", "")

## The first time you come to a place it tells you its name.
func _arrive(here: Vector3) -> void:
	var name_: Label = $"../Place"
	if ui.mode != "play" or ui.player.frozen or name_.modulate.a > 0.0: return
	for id: String in Ground.world.places:
		var p: Array = Ground.world.places[id]
		if Game.flags.get("been_" + id) is Array or Vector2(p[0] - here.x, p[2] - here.z).length() > 30.0: continue
		Game.flags["been_" + id] = [here.x, here.y, here.z]; var words: String = ui._map.names[id].get_slice(",", 0); name_.text = words[0].to_upper() + words.substr(1); Sound.play("star_chime", null, -14.0)
		var show := create_tween(); show.tween_property(name_, "modulate:a", 1.0, 0.8); show.tween_interval(2.6); show.tween_property(name_, "modulate:a", 0.0, 1.2); return

static func metres(far: float) -> String: return "%d m" % snappedi(far, 10)

func _learnt() -> void:
	Game.flags["knows_" + _hint.id] = true
	_hint = {}; _done = 0.0; _wait = 1.0; $Hint.text = ""

## Five times a second: where the star should be. Along the road while it is far; over the thing itself, or over the place, when you are near.
func _fly() -> void:
	if _lead.way != _shown: _shown = _lead.way.duplicate(); small.get_node("Glass/Sheet").lead(PackedVector2Array(Array(_shown).map(func(point: Vector3) -> Vector2: return Vector2(point.x, point.z))))
	if _to == Vector3.INF: _there = Vector3.INF; _lead.way.clear(); return
	var here := ui.player.global_position; var flat := Vector2(_to.x - here.x, _to.z - here.z).length()
	if flat < CLOSE * (1.0 if _lead.way else 1.2) and dry(here, _to):
		_lead.way.clear(); _left = flat
		_there = thing.centre() + Vector3.UP * (1.15 if thing.id.begins_with("talk_") else 0.4) if is_instance_valid(thing) and _to == goal else _to + Vector3.UP * HIGH
		return
	var next := _lead.to(here, _to, LEAD * (1.5 if ui.player.bike else 1.0)); _left = _lead.left
	_there = Vector3(next.x, Ways.height(next.x, next.z) + HIGH, next.z)

## Along the roads to a place, a few metres ahead of you.
class Lead:
	var way := PackedVector3Array()      ## empty: straight there
	var left := 0.0                      ## metres to the end of it
	var _from := Vector3.INF             ## where you were when it looked for that way
	var _piece := 0
	var _off := 0.0                      ## metres you are beside it

	func to(here: Vector3, goal_: Vector3, metres_: float) -> Vector3:
		if way.is_empty() or way[-1].distance_to(goal_) > HERE or _off > 25.0 and here.distance_to(_from) > 10.0: way = Ways.route(here, goal_); _from = here; _piece = 0
		var next := Guide.ahead(way, here, metres_, _piece); var first := Ways.first(here, way, next[1], metres_, next[0])
		_piece = next[1]; _off = 99.0 if first != Vector3.INF and first.distance_to(here) > 3.0 and next[2] > 3.0 else next[2]; left = next[2] + next[3]
		return next[0] if first == Vector3.INF else first

## [the point so many metres further along the way than you are, the piece of it you are on, how far beside it you are, metres from there to its end].
## Only the pieces around the one you were on are looked at, so a way that comes back past itself does not confuse it.
static func ahead(way: PackedVector3Array, from: Vector3, metres_: float, near := 0) -> Array:
	var piece := near; var foot := way[0]; var off := INF
	for i in range(maxi(near - 3, 0), mini(near + 12, way.size() - 1)):
		var on := Geometry3D.get_closest_point_to_segment(from, way[i], way[i + 1])
		if from.distance_to(on) < off: off = from.distance_to(on); foot = on; piece = i
	if off == INF: off = from.distance_to(foot)
	var point := foot; var on := foot; var rest := 0.0
	for i in range(piece + 1, way.size()):
		var step := on.distance_to(way[i])
		if rest < metres_ and step > 0.0: point = on.lerp(way[i], minf((metres_ - rest) / step, 1.0))
		rest += step; on = way[i]
	return [point, piece, off, rest]

static func dry(from: Vector3, to: Vector3) -> bool:
	for i in range(1, 15): var p := from.lerp(to, i / 15.0); if Ground.water_depth(p.x, p.z) > Player.DEEP: return false
	return true

func _show_star(delta: float) -> void:
	var clear := 0.0; var words := ""; var camera := ui.player.camera; var straight := _lead.way.is_empty(); var its := is_instance_valid(thing) and straight and _to == goal
	if _there != Vector3.INF and ui.mode == "play" and not Decor.held and not (its and ui.player.aim == thing) and (its or _left > 6.0):
		at = _there if at == Vector3.INF or at.distance_to(_there) > 60.0 else at.lerp(_there, 1.0 - exp(-3.0 * delta))
		clear = 1.0; var side := camera.global_transform.affine_inverse() * at; var spot := Vector2.ZERO; var out := true
		if side.z > -0.5: spot = Vector2(INF * signf(side.x), size.y * 0.5)
		else: spot = camera.unproject_position(at) - global_position + Vector2(0.0, sin(_time * 2.2) * 5.0)
		if spot.x < 110.0 or spot.x > size.x - 110.0: _turn = PI if spot.x < 110.0 else 0.0; spot = Vector2(clampf(spot.x, 110.0, size.x - 110.0), clampf(spot.y, size.y * 0.41, size.y * 0.55))          # between the small map and the thumbs
		elif spot.y < 190.0: _turn = -PI / 2.0; spot.y = 190.0
		elif spot.y > size.y - 300.0: _turn = PI / 2.0; spot.y = size.y - 300.0
		else: out = false
		_edge = 1.0 if out else move_toward(_edge, 0.0, delta * 3.0)          # it slides along the edge, but stays on its place in the valley while you see that
		$Star.position = spot.lerp($Star.position, _edge * exp(-14.0 * delta)) if $Star.modulate.a > 0.05 else spot
		$Star.scale = Vector2.ONE * (1.0 if out else lerpf(1.25, 0.85, clampf(-side.z / CLOSE, 0.0, 1.0))) * (1.0 + 0.1 * sin(_time * 3.7)); $Star.rotation = 0.07 * sin(_time * 1.3)
		$Star.self_modulate = Color(0.72, 0.9, 1.0) if _to != goal else Color.WHITE; $Star.queue_redraw()
		if ui.player.aim == null and not ui.get_node("Talk").visible: words = Story.prompt(thing) if its and _left < HERE else metres(maxf(_left, 10.0))
		if _news and $Star.modulate.a > 0.5: _news = false; Sound.play("star_chime", null, -10.0); for i in 16: _dust.append([at, Vector3.UP.rotated(camera.global_basis.z, i * TAU / 16.0) * randf_range(0.8, 1.6), 0.0])
		if fmod(_time, 0.16) < delta and not out: _dust.append([at, Vector3(randf_range(-0.3, 0.3), randf_range(-0.1, 0.3), randf_range(-0.3, 0.3)), 0.0])
	$Star.modulate.a = move_toward($Star.modulate.a, clear, delta * 3.0)
	$Words.text = words; $Words.modulate.a = $Star.modulate.a * 0.9; $Words.position = Vector2(clampf($Star.position.x - $Words.size.x / 2.0, 30.0 - $Words.size.x / 2.0 + 60.0, size.x - $Words.size.x / 2.0 - 90.0), $Star.position.y + 42.0)
	for one: Array in _dust: one[2] += delta; one[1] += Vector3.DOWN * 0.9 * delta; one[0] += one[1] * delta
	if _dust: _dust = _dust.filter(func(one: Array) -> bool: return one[2] < 1.2); $Dust.queue_redraw()

## A finger on the star?
func touches(glass: Vector2) -> bool: return $Star.modulate.a > 0.5 and glass.distance_to($Star.global_position) < 90.0

## Turns your head to the star.
func face() -> void: ui.player.face(at)

## The small map: the same signs as on the large one. What is further away waits at the edge.
func _draw_pins() -> void:
	var all := around()
	if "home" in all: draw_sign(pins, all.home, 17.0, HOUSE, GOLD, DARK)
	if "bike" in all: draw_sign(pins, all.bike, 17.0, WHEELS, GOLD, DARK)
	if "mark" in all: draw_sign(pins, all.mark, 15.0, PIN, Color(0.85, 0.28, 0.23), Color.WHITE)
	if "goal" in all: pins.draw_circle(all.goal, 20.0, DARK, true, -1.0, true); shape(pins, all.goal, 21.0)
	draw_you(pins, pins.size / 2.0, 0.0, 0.72)

## Where on the small map the goal, your bicycle, your house and your mark are. What is further away waits at its edge.
func around() -> Dictionary:
	var rig := ui.player.rig; var from := Vector2(rig.global_position.x, rig.global_position.z); var middle := pins.size / 2.0; var turn := rig.rotation.y; var edge := middle - Vector2.ONE * 26.0; var all := {}
	var spot := func(there: Vector3) -> Vector2:
		var way := ((Vector2(there.x, there.z) - from) * ZOOM).rotated(turn); return middle + way * minf(1.0, minf(edge.x / maxf(absf(way.x), 0.1), edge.y / maxf(absf(way.y), 0.1)))
	var bike := Bike.me.global_position if is_instance_valid(Bike.me) and ui.player.bike == null else Vector3.INF; if goal != Vector3.INF: all.goal = spot.call(goal)
	if bike != Vector3.INF:
		all.bike = apart(spot.call(bike), middle, 36.0); if "goal" in all: all.bike = apart(all.bike, all.goal, 36.0)
	if not [bike, goal, ui.player.global_position].any(func(there: Vector3) -> bool: return there.distance_to(_home) < 40.0):
		all.home = spot.call(_home); for other: String in ["goal", "bike"]: if other in all: all.home = apart(all.home, all[other], 38.0)
	var mark: Array = Game.flags.get("mark", []); if mark: all.mark = spot.call(Vector3(mark[0], 0.0, mark[1]))
	return all

## A round sign with a picture in it, on both maps.
static func draw_sign(on: Control, at: Vector2, wide: float, picture: Texture2D, ink: Color, drawn: Color) -> void:
	on.draw_circle(at + Vector2(2.0, 3.0), wide + 3.0, Color(DARK, 0.3), true, -1.0, true); on.draw_circle(at, wide + 2.5, DARK, true, -1.0, true); on.draw_circle(at, wide - 1.0, ink, true, -1.0, true)
	if picture: on.draw_texture_rect(picture, Rect2(at - Vector2.ONE * wide * 0.62, Vector2.ONE * wide * 1.24), false, drawn)

## You, and where you look.
static func draw_you(on: Control, at: Vector2, turn: float, large := 1.0) -> void:
	on.draw_colored_polygon(PackedVector2Array([Vector2(0, -46), Vector2(20, -12), Vector2(-20, -12)].map(func(corner: Vector2) -> Vector2: return at + corner.rotated(turn) * large)), Color(0.10, 0.45, 0.56))
	on.draw_circle(at, 19.0 * large, Color.WHITE, true, -1.0, true); on.draw_circle(at, 13.5 * large, Color(0.10, 0.50, 0.62), true, -1.0, true)

func _draw_star() -> void:
	var star := $Star; star.draw_texture_rect(glow, Rect2(-88, -88, 176, 176), false)
	shape(star, Vector2.ZERO, 42.0, 0.5 + 0.5 * sin(_time * 5.3))
	if _edge == 1.0: star.draw_set_transform(Vector2.ZERO, _turn - star.rotation); star.draw_polyline([Vector2(48, -14), Vector2(62, 0), Vector2(48, 14)], Color(1.0, 0.9, 0.62), 5.0, true)

## A star with four long rays and four short ones between them, which twinkle.
static func shape(on: CanvasItem, where: Vector2, long: float, twinkle := 0.5) -> void:
	for ink: Array in [[1.0, Color(0.86, 0.47, 0.12, 0.85)], [0.8, Color(1.0, 0.95, 0.76)]]:
		var star := PackedVector2Array()
		for i in 16: star.append(where + Vector2.UP.rotated(i * TAU / 16.0) * long * (0.17 * (2.0 - ink[0]) if i % 2 else 1.0 * ink[0] if i % 8 == 0 else 0.74 * ink[0] if i % 4 == 0 else (0.34 + 0.12 * twinkle) * ink[0]))
		on.draw_colored_polygon(star, ink[1])

func _draw_dust() -> void:
	var camera := ui.player.camera
	for one: Array in _dust: if not camera.is_position_behind(one[0]): $Dust.draw_circle(camera.unproject_position(one[0]) - global_position, 4.5 * (1.2 - one[2]), Color(1.0, 0.86, 0.5, 0.8 * (1.2 - one[2])), true, -1.0, true)

## Never one pin on another: this one moves aside.
static func apart(at: Vector2, other: Vector2, room: float) -> Vector2:
	var off := at - other
	return at if off.length() > room else other + (off.normalized() if off.length() > 1.0 else Vector2.RIGHT) * room
