extends Node3D
## Everybody who lives here. Nobody moves by themselves: this script moves the bones of those you see and nobody else. In each
## frame one pose at most is worked out anew, for whoever has waited longest for how near they are; the others show the next
## picture of a loop that was recorded while the game loaded. Whoever you do not see only decides where to go.
## It also keeps every road alive: whoever has the place "road" in the timetable is sent to where you are going to be,
## never while you look.

const MOVES := 60.0                      ## metres: farther away nobody takes a step
const STANDS := 40.0                     ## and whoever stays where they are does not move at all
const REPLAYS := 6                       ## bodies that show their next picture in one frame
const SHADOW := 40.0                     ## metres: farther away nobody throws a shadow
const APART := 24.0                      ## metres between two places to work along the road
const LONELY := 70.0                     ## and on the roads outside the village: somebody now and then, not a crowd
const LANE := 140.0                      ## metres from you: nearer than this the lane past the tea shop has its own people
const UNSEEN := 95.0                     ## farther than this somebody may change places

var road: PackedVector3Array = []        ## the village road: the valley road wherever homes are near
var spots: Array[Transform3D] = []       ## places beside this and every other road where somebody can work, facing the road
var need := {}                           ## and how many metres the next person must stand away from each
var _close: Array[Transform3D] = []      ## those near you
var villagers: Array[Person] = []
var all: Array[Puppet] = []
var birds: Array[Bird] = []
var awake: Array[Puppet] = []            ## in the picture and not too far, or always awake
var ahead := Vector3.ZERO                ## where you will be soon
var _hour := -1.0
var _now := 0.0
var _frame := 0
var _next := 0
var _shadows := true
var _turn := 0
var _news := 0                          ## something happened in the story: so many are asked soon what they make of it
var _was := Vector3.ZERO
var _way := Vector3.ZERO
var _to_look_after := 0                  ## villagers who may need a better place on the road

# the eye, in this frame
var _at := Vector3.ZERO
var _front := Vector3.FORWARD
var _right := Vector3.RIGHT
var _up := Vector3.UP
var _wide := 1.0
var _high := 1.0

func _ready() -> void:
	for one in get_children():
		if one is Person: villagers.append(one)
		if one is Puppet: all.append(one)
		elif one is Bird: birds.append(one)
		one.set_process(false)
	var written := Puppet.read_loops()
	for one in all: one.record(not written)
	add_to_group("quality")
	set_quality(Settings.level())
	_find_spots()
	var places := {}
	for marker: Node3D in $Places.get_children(): places[str(marker.name)] = marker.global_position
	Mind.know(places, road)
	for one in villagers: one._be_there()
	Story.talk_changed.connect(_talk)
	Game.lamp_lit.connect(_look_at_lamp)
	Game.flag_set.connect(func(_f: String, _v: Variant) -> void: _news = all.size())
	_fill_road.call_deferred(true)

## Fast: no shadows of people.
func set_quality(quality: int) -> void:
	_shadows = quality > 0
	for one in all: one.shade(_shadows and one.far < SHADOW)
	for bird in birds: bird.shade(_shadows)

func _find_spots() -> void:
	for line: Array in Ground.world.roads.values(): _beside(line, line == Ground.world.roads.valley)
func _beside(line: Array, valley: bool) -> void:
	var gone := APART
	var side := 1.0
	for i in range(1, line.size() - 1):
		var here := Vector3(line[i][0], line[i][1], line[i][2])
		var village: bool = valley and Ground.world.homes.any(func(h: Dictionary) -> bool: return Vector2(h.x - here.x, h.z - here.z).length() < 66.0)
		if village: road.append(here)
		gone += here.distance_to(Vector3(line[i - 1][0], line[i - 1][1], line[i - 1][2]))
		if gone < (APART if village else LONELY): continue
		var along := Vector3(line[i + 1][0] - line[i - 1][0], 0, line[i + 1][2] - line[i - 1][2]).normalized()
		for off: float in [5.0, -5.0, 6.5, -6.5, 3.6, -3.6, 2.7, -2.7] if village else [2.7, -2.7, 2.3]:          # outside the village at the edge of the road: trees and walls stand beside it
			var p := here + along.cross(Vector3.UP) * off * side
			p.y = Ways.height(p.x, p.z)
			if absf(p.y - here.y) > 1.4 or Ground.normal(p.x, p.z).y < 0.93 or Ground.water_depth(p.x, p.z) > 0.0: continue
			if Ground.world.homes.any(func(h: Dictionary) -> bool: return Vector2(h.x - p.x, h.z - p.z).length() < 7.5): continue
			spots.append(Transform3D(Basis(Vector3.UP, atan2(p.x - here.x, p.z - here.z)), p)); need[p] = 5.0 if village else LONELY * 0.6
			gone = 0.0; side = -side
			break

func _process(delta: float) -> void:
	if _hour >= 0.0 and absf(angle_difference(_hour / 24.0 * TAU, Game.hour / 24.0 * TAU)) > 0.05:      # slept, or loaded: more than ten minutes at once
		for one in villagers: one._be_there()
		_fill_road(true)
	_hour = Game.hour
	_now += delta
	_frame += 1
	if _frame % 2: _look()
	else:
		for i in 4 if _news > 0 else 2: _turn = (_turn + 1) % all.size(); _decide(all[_turn]); _news -= 1
		_look_after_road()
	_move()
	_fly()

## Every other frame: who is in the picture? It takes half a second to ask everybody.
func _look() -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null: return
	_at = eye.global_position
	var turned := eye.global_basis
	_front = -turned.z; _right = turned.x; _up = turned.y
	_high = tan(deg_to_rad(eye.fov) * 0.5)
	var size := get_viewport().get_visible_rect().size
	_wide = _high * size.x / size.y
	for i in 5: _next = (_next + 1) % all.size(); _weigh(all[_next])

## Is this one in the picture, how near, and how soon must the bones move again?
func _weigh(one: Puppet) -> void:
	if not one.visible and not one.up: return
	var to := one.global_position - _at
	var metres := to.length()
	var front := to.dot(_front)
	one.far = metres * _high / 0.7                             # 0.7: the ordinary lens
	one.near = one.far < 12.0
	var in_picture := one.visible and (metres < 3.0 or (front > 0.0 and absf(to.dot(_right)) < front * _wide + 1.5 and absf(to.dot(_up)) < front * _high + 2.5))
	if in_picture and one.far < (Puppet.FAR if one is Kitler else MOVES if one.speed > 0.05 else STANDS):
		var still := one._still()
		one.worth = (1.0 if still else 2.5) / maxf(one.far, 4.0)
	else: one.worth = 0.0
	one.wait = 0.0 if one is Kitler or (one.speed > 0.05 and one.far < 25.0 * maxf(one.speed, 1.0)) else 0.03 if one.far < 25.0 else 0.045 if one.far < 40.0 else 0.08      # every frame, every 2nd, 3rd, 5th
	var up := one.worth > 0.0 or (one.visible and one.always) or (in_picture and one.speed > 0.05 and one.far < Puppet.FAR)
	if up != one.up:
		one.up = up
		if up: awake.append(one)
		else: awake.erase(one)
	one.shade(_shadows and metres < SHADOW)

func _decide(one: Puppet) -> void:
	var since := minf(_now - one.thought, 5.0 if one.speed > 0.05 else 1.5)
	while since > 0.5 and one.speed > 0.05: one._think(0.5); since -= 0.5          # behind your back their turn comes every few seconds: they still get as far as they would before your eyes
	one._think(since)
	one.thought = _now
	if not one.up and one.pose != one._posed: one.snap(one.pose, one.clock)      # nobody sees the change

func _move() -> void:
	var live: Puppet = null
	var most := 0.0
	var shown := 0
	var odd := _frame % 2 == 1
	for i in awake.size():
		var one := awake[(i + _frame / 2) % awake.size()]
		if one.always and one.walking > 0.0 and one.worth > 0.0 and one.far < Puppet.LIVE:          # goes with you: every picture, or the feet slide
			_decide(one); one._animate(minf(_now - one.posed, 0.5)); one.posed = _now; continue
		if one.wait > 0.0 and (one._loop == null) != odd: continue  # working out and showing pictures take turns, so no frame has to do both
		if one.wait == 0.0 or ((one.always or one.speed > 0.05) and _now - one.thought > 0.06): _decide(one)
		var since := _now - one.posed
		if since < one.wait: continue
		if one.worth == 0.0: continue
		if _now - one.thought > 0.1: _decide(one)
		if shown == REPLAYS and one._loop: continue                # in the next frame
		if one.replay(since): one.posed = _now; shown += 1
		elif since * one.worth > most: live = one; most = since * one.worth
	if live:
		live._animate(minf(_now - live.posed, 0.5))
		live.posed = _now

## Those in the air every frame, those that peck near you every 3rd; the others look up three times a second.
func _fly() -> void:
	for i in birds.size():
		var bird := birds[i]
		if not bird.flies and (_frame + i) % (3 if bird.busy else 18) != 0: continue
		bird.live(_now - bird.lived)
		bird.lived = _now

## Every 5 metres you ride, one villager after the other: is there a better place for them on the road?
func _look_after_road() -> void:
	var you := all[0]._player()
	if you == null: return
	var here := you.global_position
	if here.distance_to(_was) > UNSEEN: return _fill_road(true)      # you were taken somewhere else
	if here.distance_to(_was) > 5.0:
		_way = (here - _was).normalized() if here.distance_to(_was) < 20.0 else Vector3.ZERO
		_was = here
		ahead = here + _way * 45.0
		_to_look_after = villagers.size(); _look_round(here)
	while _to_look_after > 0:
		_to_look_after -= 1
		if _find_work(villagers[_to_look_after], here, false): return

func _fill_road(at_once: bool) -> void:
	var you := all[0]._player()
	if you == null: return
	_was = you.global_position; _way = Vector3.ZERO; ahead = _was; _look_round(_was)
	for one in villagers: _find_work(one, _was, at_once)

func _look_round(here: Vector3) -> void: _close = spots.filter(func(s: Transform3D) -> bool: return here.distance_to(s.origin) < 130.0)

## Sends somebody who is "on the road" to the emptiest place near you that you cannot see being filled. False: nothing to do here.
func _find_work(one: Person, here: Vector3, at_once: bool) -> bool:
	if one.place != "road" or one.borrowed or one.talking: return false
	var away := here.distance_to(one.global_position)
	if one.on_road and not at_once and (away < 34.0 or (away < UNSEEN and one.seen(one.global_position))): return away >= 34.0
	var best := -1
	var best_score := -1e9
	for i in _close.size():
		var spot := _close[i].origin
		var far := here.distance_to(spot)
		if far > 125.0 or (not at_once and far < 45.0): continue
		var pull := ahead.distance_to(spot) * 0.6
		if 70.0 - pull <= best_score: continue                 # even an empty road would not make it the best
		var room := room_at(spot, one)
		if room > need[spot] and room - pull > best_score and (at_once or far > 62.0 or not one.seen(spot)): best_score = room - pull; best = i
	if best >= 0 and (at_once or not one.on_road or away > here.distance_to(_close[best].origin) + 12.0): one.work_at(_close[best])
	return true

## How far the next person stands from this place.
func room_at(spot: Vector3, one: Person) -> float:
	var room := 70.0
	for other in villagers:
		if other != one and other.visible: room = minf(room, other.global_position.distance_to(spot))
	return room

## Then whoever walks the lane past the tea shop walks the road where you are.
func lane_is_far() -> bool:
	var you := all[0]._player()
	return you != null and you.global_position.distance_to(Mind.at.lane) > LANE

## A handful of powder goes up from this hand. Whoever stands in front gets some of it, unless you may still be the first.
func puff(from: Person) -> void:
	var cloud: CPUParticles3D = [$Powder1, $Powder2][_puffs % 2]; _puffs += 1
	var tone: Color = Person.COLOURS.pick_random()
	cloud.global_transform = from.global_transform * Transform3D(Basis(), Vector3(0.1, 1.75, -0.5) * from._size); cloud.color = tone; cloud.restart()
	for other in villagers:
		var way := other.global_position - from.global_position
		if other != from and other.visible and other.place.begins_with("holi_") and way.length() < 3.2 and way.dot(-from.global_basis.z) > 0.0 and not other.clean(): other.splash(tone)
var _puffs := 0

## Whoever speaks in this talk turns to you.
func _talk(talk: Dictionary) -> void:
	var speaking: Array = talk.get("lines", []).map(func(l: Array) -> String: return "suntali" if l[0] == "market" else l[0])
	for one in villagers: one.talk(one.who in speaking)

## Up to four who are outside and awake within 60 metres come and look at a lamp you have just lit.
func _look_at_lamp(id: int) -> void:
	for row: Array in JSON.parse_string(FileAccess.get_file_as_string("res://data/lamps.json")):
		if int(row[0]) != id: continue
		var lamp := Vector3(row[1], row[2], row[3])
		var free := villagers.filter(func(one: Person) -> bool: return one._has_day and one.visible and not one.borrowed and not one.talking and one.global_position.distance_to(lamp) < 60.0 and Day.story(one.who).is_empty() and Mind.doing(one.who) != "sleep" and not one.place in ["stall_sell", "stall_seeds", "stall_animals"])
		free.sort_custom(func(a: Person, b: Person) -> bool: return a.global_position.distance_to(lamp) < b.global_position.distance_to(lamp))
		for i in mini(free.size(), 4): free[i].come_and_look(lamp, [0, 1, -1, 2][i])
