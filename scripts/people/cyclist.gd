class_name Cyclist extends Person
## Rajan and his bicycle. He rides along the roads, leaves it where he gets off, and walks the last steps. In the race moments.gd
## says how fast he would like to go: ride(line), wish, ridden, and free_again() at the end.

const GRIP := Vector3(0.28, 0.18, 0.16)       ## the right one, on the handlebar
const PEDAL := Vector3(0.125, 0.29, 0.06)     ## the middle of its circle
const CRANK := 0.16
const ON_BAR := Vector3(62, 0, -8)      ## the turn of the hand on it
const TYRE := 0.342
const GEAR := 4.4            ## metres for one turn of the pedals
const EASY := 5.0            ## m/s, when nobody races him
const ASIDE := 0.62          ## he stands so far to the right of it

@export var bike: Node3D     ## a node of its own: it stays outside when he goes in
var wish := 0.0              ## m/s
var ridden := 0.0            ## metres along the line
var _line: PackedVector3Array = []      ## empty: he is on foot
var _far := PackedFloat32Array()        ## metres to each of its points
var _goal: Array = []        ## place and pose when he gets off
var _lean := 0.0
var _hold := Vector2.ZERO    ## how firmly each hand is on the bar
var _hop: Tween
static var _roads: Array = Ground.world.roads.arrival + Ground.world.roads.valley

## Along these points, from the first one, at the speed of `wish`. He is on his bicycle at once.
func ride(line: PackedVector3Array) -> void:
	borrowed = true; _goal = []; show()
	_mount(line)
	var way := line[1] - line[0]; rotation.y = atan2(-way.x, -way.z)
	_roll(0.0)

func free_again() -> void:
	if _line: _dismount()
	super()

func _mount(line: PackedVector3Array) -> void:
	_line = line; _far = PackedFloat32Array([0.0]); ridden = 0.0; wish = 0.0; speed = 0.0; walking = 0.0; steps = []; pose = "astride"
	for i in range(1, line.size()): _far.append(_far[i - 1] + line[i - 1].distance_to(line[i]))
	_solid(false)

func _dismount() -> void:
	_line = []; _goal = []; speed = 0.0; _lean = 0.0; pose = "stand"; rotation = Vector3(0, rotation.y, 0)
	bike.rotation = Vector3(bike.rotation.x, rotation.y, 0.16)      # on its stand
	_hop = create_tween(); _hop.tween_property(self, "global_position", global_position + global_basis.x * ASIDE, 0.5)
	_solid(true)

## While he rides nothing bumps into him, and nobody talks to him.
func _solid(on: bool) -> void:
	always = not on
	collision_layer = 2 if on else 0
	$Use/Shape.set_deferred("disabled", not on); bike.get_node("Stand/Shape").set_deferred("disabled", not on)

func _be_there() -> void:
	if borrowed: return
	if _line: _dismount()
	if _hop: _hop.kill()
	_goal = []
	super()
	bike.global_transform = _stand(place)

## Where the bicycle is while he is at this place: a marker, else the side of the road.
func _stand(where: String) -> Transform3D:
	var marker: Node3D = get_parent().get_node_or_null("Places/%s_bike" % ("rajan" if where == "rajan_porch" else where))
	if marker: return Transform3D(marker.global_basis * Basis(Vector3.BACK, 0.16), marker.global_position)
	var i := _nearest(Day.spot(where, get_parent()).origin); var here := _road(i); var along := (_road(mini(i + 1, _roads.size() - 1)) - _road(maxi(i - 1, 0))).normalized()
	here += along.cross(Vector3.UP) * 2.2
	return Transform3D(Basis(Vector3.UP, atan2(-along.x, -along.z)) * Basis(Vector3.BACK, 0.16), Vector3(here.x, Ways.height(here.x, here.z), here.z))

static func _road(i: int) -> Vector3: return Vector3(_roads[i][0], _roads[i][1], _roads[i][2])
static func _nearest(to: Vector3) -> int:
	var best := 0; var least := 1e9
	for i in _roads.size():
		var metres := Vector2(_roads[i][0] - to.x, _roads[i][2] - to.z).length_squared()
		if metres < least: least = metres; best = i
	return best

## Far away: first to the bicycle, then along the road. Without it he walks like everybody.
func _walk_to(where: Variant, then: String) -> void:
	_goal = []
	if not where is String or bike.global_position.distance_to(global_position) > 15.0 or Day.spot(where, get_parent()).origin.distance_to(global_position) < 30.0: return super(where, then)
	super(bike.global_position + bike.global_basis.x * ASIDE, "stand")
	place = where; _goal = [where, then]

func _arrive() -> void:
	if _goal.is_empty(): return super()
	var goal := _goal; var to := _stand(goal[0]).origin
	var line := PackedVector3Array([bike.global_position]); var a := _nearest(line[0]); var b := _nearest(to)
	for i in range(a, b, 1 if b > a else -1): line.append(_road(i))
	line.append(to)
	rotation.y = bike.rotation.y
	_mount(line); _goal = goal; _roll(0.0)

func _think(delta: float) -> void:
	if _line.is_empty(): return super(delta)
	var player := _player()
	if not borrowed and player and player.global_position.distance_to(global_position) > FAR:      # nobody sees it: be there, or near you
		while ridden < _far[-1] and player.global_position.distance_to(_along(ridden)) > FAR - 25.0: ridden += 5.0
	_ride(delta)
	_look_round(player)
	if _goal and ridden >= _far[-1]:
		var goal := _goal
		_dismount()
		place = ""; super._walk_to(goal[0], goal[1])

func _ride(delta: float) -> void:
	var long := _far[-1]; var want := EASY if _goal else wish
	var way := _along(ridden + 1.6) - _along(ridden - 0.4)
	var off := angle_difference(rotation.y, atan2(-way.x, -way.z)) if way.length() > 0.1 else 0.0
	speed = minf(move_toward(speed, want, delta * 2.4), sqrt(18.0 * maxf(long - ridden, 0.0)) + 0.2)      # brakes late
	if absf(off) > 0.8: speed = minf(speed, 0.5)                # turns it round first
	ridden = minf(ridden + speed * delta, long)
	if ridden >= long: speed = 0.0
	var turn := off * (1.0 - exp(-delta * 6.0)) if speed > 0.0 else 0.0
	rotation.y += turn
	_lean = lerpf(_lean, clampf(atan(turn / maxf(delta, 0.001) * speed / 9.8), -0.45, 0.45), 1.0 - exp(-delta * 5.0))
	if want > speed - 0.5 and speed > 0.0: stride += speed * delta / GEAR      # else he lets it run
	pose = "ride" if speed > 0.3 else "astride"
	_roll(speed * delta, turn / maxf(delta, 0.001))

## Him and the bicycle to where they are on the line, the wheels so far on.
func _roll(metres: float, turning := 0.0) -> void:
	var at := _along(ridden); var ahead := -Basis(Vector3.UP, rotation.y).z * 0.54
	var high := Ways.height(at.x + ahead.x, at.z + ahead.z); var low := Ways.height(at.x - ahead.x, at.z - ahead.z)
	global_position = Vector3(at.x, (high + low) / 2.0, at.z)
	rotation = Vector3(atan2(high - low, 1.08), rotation.y, _lean)
	bike.global_transform = global_transform * Transform3D(Basis(Vector3.BACK, 0.1 if pose == "astride" else 0.0), Vector3.ZERO)
	for wheel: String in ["BackWheel", "Handle/FrontWheel"]: bike.get_node(wheel).rotate_x(-metres / TYRE)
	bike.get_node("Pedals").rotation.x = -stride * TAU
	bike.get_node("Handle").rotation.y = clampf(turning * 0.5, -0.3, 0.3)

## The point so many metres along, with the corners rounded off.
func _along(metres: float) -> Vector3: return (_exact(metres - 1.4) + _exact(metres) + _exact(metres + 1.4)) / 3.0 if metres > 1.4 and metres < _far[-1] - 1.4 else _exact(metres)
func _exact(metres: float) -> Vector3:
	var i := clampi(_far.bsearch(metres), 1, _far.size() - 1)
	return _line[i - 1].lerp(_line[i], clampf((metres - _far[i - 1]) / maxf(_far[i] - _far[i - 1], 0.001), 0.0, 1.0))

## When you are behind him he wants to see how far.
func _look_round(player: Node3D) -> void:
	var you := to_local(player.global_position) if player else Vector3.ZERO
	look_at_point = player.global_position + Vector3.UP * 1.4 if pose == "ride" and you.z > 2.0 and you.z < 70.0 and fposmod(clock, 5.5) < 1.3 else null

# ---- the body

func _record_loops() -> void:
	super()
	walking = 0.0; speed = 0.0
	for title: String in ["ride", "astride"]:
		snap(title)
		_write_down(title, 0.0 if title == "ride" else 3.7)

func snap(title: String, at_clock := 0.0) -> void:
	_hold = _wanted(title)
	super(title, at_clock)

static func _wanted(title: String) -> Vector2: return Vector2.ONE if title in ["ride", "astride"] else Vector2.RIGHT if title == "beside" else Vector2.ZERO

## Feet on the pedals, hands on the bar. Beside it the left hand holds the near end.
func _motion(delta: float) -> void:
	super(delta)
	_hold = _hold.move_toward(_wanted(pose), delta * 3.0)
	var there := 1.0 - _easing * ease_speed / 9.0
	if _posed == "ride": for right in 2:
		var phase := stride * TAU + PI * (1 - right)
		var foot := Vector3(PEDAL.x * (1.0 if right else -1.0), PEDAL.y + CRANK * cos(phase) + 0.095, PEDAL.z - CRANK * sin(phase) + 0.1)
		add[FOOT_L + right] = (foot - legs[right].rest) * there; add[TOES][right] = (-10.0 + 12.0 * sin(phase)) * there
	if _hold == Vector2.ZERO: return
	var beside := _posed == "beside"
	var bar := Transform3D(Basis(Vector3.BACK, 0.16 if beside else 0.1 if _posed == "astride" else 0.0), Vector3(-ASIDE if beside else 0.0, 0, 0)) * (bike.get_node("Handle") as Node3D).transform
	for right in 2:
		if _hold[right] == 0.0: continue
		var side := Vector3(1 if right else -1, 1, 1); var here := _hand(right); var turn := _spin(ON_BAR * Vector3(1, side.x, side.x))
		var to := bar * (GRIP * (Vector3.ONE if beside else side)) - turn * (FIST * side) * _unit()
		_place_hand(right, Transform3D(Basis(here.basis.get_rotation_quaternion().slerp(turn.get_rotation_quaternion(), _hold[right])), here.origin.lerp(to, _hold[right])))
