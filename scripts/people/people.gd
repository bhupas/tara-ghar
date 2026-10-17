extends Node3D
## Everybody who lives here. Keeps the village road alive: whoever has the place "road" in the timetable is sent to where
## you are going to be, never while you look.

const APART := 24.0                      ## metres between two places to work along the road
const UNSEEN := 95.0                     ## farther than this somebody may change places

var road: PackedVector3Array = []        ## the village road: the valley road wherever homes are near
var spots: Array[Transform3D] = []       ## places beside it where somebody can work, facing the road
var villagers: Array[Person] = []
var _hour := -1.0
var _wait := 0.0
var _was := Vector3.ZERO
var _way := Vector3.ZERO
var ahead := Vector3.ZERO                ## where you will be soon

func _ready() -> void:
	for one in get_children(): if one is Person: villagers.append(one)
	_find_spots()
	Story.talk_changed.connect(_talk)
	_fill_road.call_deferred(true)

func _find_spots() -> void:
	var gone := APART
	var side := 1.0
	var line: Array = Ground.world.roads.valley
	for i in range(1, line.size() - 1):
		var here := Vector3(line[i][0], line[i][1], line[i][2])
		if not Ground.world.homes.any(func(h: Dictionary) -> bool: return Vector2(h.x - here.x, h.z - here.z).length() < 66.0): continue
		road.append(here)
		gone += here.distance_to(Vector3(line[i - 1][0], line[i - 1][1], line[i - 1][2]))
		if gone < APART: continue
		var along := Vector3(line[i + 1][0] - line[i - 1][0], 0, line[i + 1][2] - line[i - 1][2]).normalized()
		for off: float in [5.0, -5.0, 6.5, -6.5, 3.6, -3.6]:
			var p := here + along.cross(Vector3.UP) * off * side
			p.y = Ways.height(p.x, p.z)
			if absf(p.y - here.y) > 1.4 or Ground.normal(p.x, p.z).y < 0.93 or Ground.water_depth(p.x, p.z) > 0.0: continue
			if Ground.world.homes.any(func(h: Dictionary) -> bool: return Vector2(h.x - p.x, h.z - p.z).length() < 7.5): continue
			spots.append(Transform3D(Basis(Vector3.UP, atan2(p.x - here.x, p.z - here.z)), p))
			gone = 0.0; side = -side
			break

func _process(delta: float) -> void:
	if _hour >= 0.0 and absf(angle_difference(_hour / 24.0 * TAU, Game.hour / 24.0 * TAU)) > 0.05:      # slept, or loaded: more than ten minutes at once
		for one in villagers: one._be_there()
		_fill_road(true)
	_hour = Game.hour
	_wait -= delta
	if _wait < 0.0:
		_wait = 0.4
		_fill_road(false)

## Sends everybody who is "on the road" to the emptiest place near you that you cannot see being filled.
func _fill_road(at_once: bool) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null: return
	var here := player.global_position
	if here.distance_to(_was) > 0.5: _way = (here - _was).normalized() if here.distance_to(_was) < 20.0 else Vector3.ZERO; _was = here
	ahead = here + _way * 45.0
	for one in villagers:
		if one.place != "road" or one.borrowed or one.talking: continue
		if one.on_road and not at_once:
			var away := here.distance_to(one.global_position)
			if away < 34.0 or (away < UNSEEN and one.seen(one.global_position)): continue
		var best := -1
		var best_score := -1e9
		for i in spots.size():
			var far := here.distance_to(spots[i].origin)
			if far > 125.0 or (not at_once and far < 62.0 and one.seen(spots[i].origin)) or (not at_once and far < 45.0): continue
			var room := 70.0
			for other in villagers:
				if other != one and other.visible: room = minf(room, other.global_position.distance_to(spots[i].origin))
			var score := room - ahead.distance_to(spots[i].origin) * 0.6
			if room > 5.0 and score > best_score: best_score = score; best = i
		if best >= 0 and (at_once or not one.on_road or here.distance_to(one.global_position) > here.distance_to(spots[best].origin) + 12.0): one.work_at(spots[best])

## Whoever speaks in this talk turns to you.
func _talk(talk: Dictionary) -> void:
	var speaking: Array = talk.get("lines", []).map(func(l: Array) -> String: return "suntali" if l[0] == "market" else l[0])
	for one in villagers: one.talk(one.who in speaking)
