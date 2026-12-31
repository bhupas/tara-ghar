class_name Flying
## A wing over the valley, without pictures: run, hang under it, turn, land. scripts/village/paraglider.gd shows it.
## Nobody can get hurt: hills, woods and roofs lift you and turn you round, as wind does, and low down it carries you to good ground and sets you on it.

const CALM := 9.0                       ## metres a second; braking and hurrying change it
const SLOW := 6.5
const FAST := 13.0
const RUN := 5.6                        ## and so fast you run
const TURN := 0.42                      ## radians a second at most: circles 40 m wide
const TOP := 320.0                      ## metres above the sea: no wind carries you higher
const EDGE := 930.0                     ## metres from the middle of the valley

var at := Vector3.ZERO                  ## your feet
var yaw := 0.0                          ## where you fly to, as the player's
var speed := 0.0
var bank := 0.0                         ## -1 left, 1 right
var rise := 0.0                         ## metres a second up
var flying := false
var sun := 1.0                          ## 0 at night and in rain: then no warm air goes up
var warm := PackedVector2Array()        ## where it goes up: x, z
var tops := func(_x: float, _z: float) -> float: return 0.0          ## how high trees, roofs and big stones reach there
var goal: Variant                       ## where you will stand, once you are low
var _aim := 0.0                         ## the turn the wind makes you take
var _must := 0.0                        ## and how much of it
var _lift := -99.0                      ## you rise at least this fast, to stay above what comes
var _think := 0.0
var _fresh := 0.0                       ## seconds since you left the ground
var _seen := Vector3.ZERO               ## where you were a moment ago
var _still := 0                         ## and for so many moments you have not moved

func start(from: Vector3, facing: float) -> void: at = from; yaw = facing

func fly(from: Vector3, facing: float) -> void: start(from, facing); flying = true; speed = CALM; _fresh = 9.0

func way() -> Vector3: return Vector3(-sin(yaw), 0.0, -cos(yaw))

## Good ground: dry, open and not steep.
func lands(x: float, z: float) -> bool:
	if absf(x) > EDGE or absf(z) > EDGE or Ground.normal(x, z).y < 0.8 or Ground.kind(x, z).b > 0.5 or tops.call(x, z) > Ground.height(x, z) + 1.0: return false
	for by: Vector2 in [Vector2.ZERO, Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]: if Ground.water_depth(x + by.x, z + by.y) > 0.0: return false
	return true

## What happened: "", "up" (you left the ground) or "down" (you stand on it again). turn: 1 right. push: 1 faster, -1 brake.
func step(delta: float, turn: float, push: float) -> String:
	if not flying: return _run(delta, turn, push)
	if goal: return _come_down(delta)
	_fresh += delta; _think -= delta
	var low := at.y - Ground.height(at.x, at.z)
	if _think <= 0.0: _think = 0.2; _look(low)
	bank = lerpf(bank, lerpf(turn, _aim, _must), 1.0 - exp(-1.8 * delta)); yaw = wrapf(yaw - bank * TURN * delta, -PI, PI)
	speed = lerpf(speed, lerpf(CALM, FAST, push) if push > 0.0 else lerpf(CALM, SLOW, -push), 1.0 - exp(-0.9 * delta))
	var up := _air(low) * minf(1.0 + push, 1.0) - (lerpf(1.1, 2.4, push) if push > 0.0 else lerpf(1.1, lerpf(0.9, 2.6, smoothstep(6.0, 25.0, low)), -push))          # who brakes lets the wind out of the cloth, and near the ground holds it again
	rise = lerpf(rise, maxf(up, _lift), 1.0 - exp(-(3.0 if _lift > up else 1.5) * delta))
	at += _along(way() * speed) * delta + Vector3.UP * rise * delta; at.y = maxf(at.y, Ground.height(at.x, at.z) + 0.05)
	return ""

func _run(delta: float, turn: float, push: float) -> String:
	yaw = wrapf(yaw - turn * 0.9 * delta, -PI, PI); speed = move_toward(speed, RUN * maxf(push, 0.0), delta * (3.0 if push > 0.0 else 7.0))
	at += way() * speed * delta; at.y = Ground.height(at.x, at.z)
	var ahead := at + way() * 6.0
	if speed < RUN - 0.4 or at.y - Ground.height(ahead.x, ahead.z) < 1.0: return ""
	flying = true; rise = 1.0; _fresh = 0.0; return "up"

## The last metres: the wind has you, slower and slower, over whatever is in the way, until you stand.
func _come_down(delta: float) -> String:
	var to := Vector3(goal.x - at.x, 0.0, goal.z - at.z); var far := to.length(); var go := to / maxf(far, 0.01)
	speed = lerpf(speed, clampf(far * 0.45, 0.8, SLOW), 1.0 - exp(-1.5 * delta)); bank = lerpf(bank, 0.0, 1.0 - exp(-1.8 * delta))
	if far > 3.0: yaw = rotate_toward(yaw, atan2(-to.x, -to.z), delta * 0.9)
	var over := at.y - maxf(_high(at), maxf(_high(at + go * minf(far, 6.0)), _high(at + go * minf(far, 14.0))))
	rise = lerpf(rise, clampf((clampf(far * 0.3 - 1.0, 0.0, 9.0) - over) * 0.7, -1.4, 3.5) if far > 2.0 else -0.7, 1.0 - exp(-2.0 * delta))
	at += (way() * speed).lerp(go * speed, clampf(1.2 - far * 0.02, 0.4, 1.0)).limit_length(far / maxf(delta, 0.001)) * delta + Vector3.UP * rise * delta
	var ground := Ground.height(at.x, at.z)
	if at.y > ground + 0.03: return ""
	at.y = ground
	if far > 2.0 and not lands(at.x, at.z): return ""
	flying = false; goal = null; return "down"

## How fast the air goes up here: along every slope, and in the warm columns over the fields.
func _air(low: float) -> float:
	var fall := Vector2(Ground.height(at.x + 15, at.z) - Ground.height(at.x - 15, at.z), Ground.height(at.x, at.z + 15) - Ground.height(at.x, at.z - 15)).length() / 30.0
	var up := 1.9 * smoothstep(0.12, 0.42, fall) * smoothstep(75.0, 25.0, low) * (0.7 + 0.3 * sun) * (1.0 - _must)
	for one: Vector2 in warm: up += 3.4 * sun * smoothstep(65.0, 25.0, one.distance_to(Vector2(at.x, at.z))) * smoothstep(5.0, 40.0, low)
	return up * smoothstep(TOP, TOP - 50.0, at.y)

func _high(p: Vector3) -> float: return 999.0 if absf(p.x) > EDGE or absf(p.z) > EDGE else maxf(Ground.height(p.x, p.z), tops.call(p.x, p.z))

## Close to rock and woods the wind lets you slide along them, never in.
func _along(go: Vector3) -> Vector3:
	var next := at + go * 0.5; var near := smoothstep(5.0, 1.5, at.y + rise * 0.5 - _high(next))
	if near == 0.0: return go
	var n := Ground.normal(next.x, next.z); var out := Vector3(n.x, 0.0, n.z).normalized() if absf(next.x) < EDGE and absf(next.z) < EDGE else Vector3(-next.x, 0.0, -next.z).normalized()
	return go + out * maxf(-go.dot(out), 0.0) * near

## Five times a second: is it time to come down, and what is in the way?
func _look(low: float) -> void:
	var ahead := way(); _lift = -99.0; _still = _still + 1 if at.distance_to(_seen) < 0.3 else 0; _seen = at
	if _still > 15: _still = 0; goal = nearest(at); return          # held up over a wood on a hillside, where nothing else would ever bring you down
	if _fresh > 3.0 and rise < 0.2 and low < 14.0:
		var spot := at + ahead * (low * 2.0 + 8.0); var good := lands(spot.x, spot.z)
		if low < 6.0 or not good: goal = Ground.on(spot.x, spot.z) if good else nearest(at); return
	for d: float in [0.0, 8.0, 16.0, 28.0, 42.0]:
		var high := _high(at + ahead * d) + 3.0 - at.y
		if high > 0.0: _lift = maxf(_lift, minf(high / maxf(d / maxf(speed, 3.0), 1.0), 6.0))
	_must = 0.0
	for wall: Array in [[40.0, 1.0], [80.0, 0.8], [130.0, 0.5]]:
		if _high(at + ahead * wall[0]) > at.y + 2.0: _must = wall[1]; break
	if _must == 0.0: _aim = 0.0
	elif _aim == 0.0: _aim = 1.0 if _free(-0.9) > _free(0.9) else -1.0          # and it keeps to that side until the way is free

## How far you could fly to that side.
func _free(side: float) -> float:
	for d in range(30, 240, 30): if _high(at + way().rotated(Vector3.UP, side) * d) > at.y: return d
	return 240.0

func nearest(from: Vector3) -> Vector3:
	var far := 6.0
	while far < 700.0:
		for i in 12: var p := from + Vector3(far, 0, 0).rotated(Vector3.UP, i * TAU / 12.0 + far); if lands(p.x, p.z): return Ground.on(p.x, p.z)
		far *= 1.25
	return Ground.on(from.x, from.z)
