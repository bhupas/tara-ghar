class_name Kanchha extends Person
## The house robot. Old, dented, very proud, and does not miss the cat at all. He says it all with lids and a tilted head.
## When he has something to say at home he comes to you, and then he goes with you through the house for a while: along your own way, so stairs and doors are no trouble.

const STAYS := 25.0          ## seconds he goes with you after his last word
const NEAR := 1.9            ## metres he keeps from you
const AHEAD := 0.45          ## metres he looks along your way: he cuts its corners a little and does not turn at every point of it
const HOME := 45.0           ## metres round the house: from here he comes
const HOSTS := ["eve_kanchha", "open_kanchha", "sixth_kanchha", "kanchha_guests"]          ## with guests in the house he stays with them

var _left := 0.0             ## seconds he still goes with you
var _asks := 0.0             ## seconds until he looks again whether there is a straight way to you
var _straight := false
var _rests := true           ## near enough: he stands until you are half a metre farther
var _turns := false
var _strayed := false        ## he stands somewhere in the house and goes back to his work when nobody looks

const HIS := {
	"stand": {"hands": Vector3(0.275, 0.41, -0.05), "turns": Vector3(12, 0, -8), "eyes": Vector3(46, 40, 0)},
	"nap": {"hips": Vector3(-3, 0, 0), "chest": Vector3(-7, 0, 0), "head": Vector3(-30, 0, 5), "hands": Vector3(0.25, 0.39, -0.05), "eyes": Vector3(0, 0, -3)},
	"proud": {"hips": Vector3(5, 0, 0), "chest": Vector3(4, 0, 0), "head": Vector3(9, 0, 0), "hands": Vector3(0.235, 0.5, -0.1), "turns": Vector3(20, 60, 30), "elbows": Vector3(1.6, 0, 0), "eyes": Vector3(30, 26, 0)},
	"sad": {"hips": Vector3(-4, 0, 0), "chest": Vector3(-5, 0, 0), "head": Vector3(-24, 0, 8), "hands": Vector3(0.22, 0.4, -0.09), "eyes": Vector3(22, 44, -17)},
	"happy": {"head": Vector3(6, 0, -7), "hands": Vector3(0.31, 0.6, -0.14), "turns": Vector3(60, 0, 20), "eyes": Vector3(50, 6, 0)},
	"doubt": {"chest": Vector3(-3, 0, 0), "head": Vector3(-7, 14, 12), "hands": Vector3(0.235, 0.5, -0.1), "turns": Vector3(20, 60, 30), "elbows": Vector3(1.6, 0, 0), "eyes": Vector3(16, 20, 9)},
	"dust": {"hips": Vector3(-6, 0, 0), "chest": Vector3(-7, 0, 0), "head": Vector3(-24, 0, 7), "hand_l": Vector3(-0.235, 0.49, -0.09), "turn_l": Vector3(20, -60, -30), "hand_r": Vector3(0.15, 0.55, -0.27), "turn_r": Vector3(34, 0, -10), "eyes": Vector3(36, 30, 4)},
	"wave": {"hand_l": Vector3(-0.275, 0.41, -0.05), "hand_r": Vector3(0.34, 0.92, -0.08), "turn_r": Vector3(176, 0, 0), "head": Vector3(4, 0, -9), "eyes": Vector3(50, 12, 0)},
	"namaste": {"hips": Vector3(-7, 0, 0), "chest": Vector3(-7, 0, 0), "head": Vector3(-16, 0, 0), "hands": Vector3(0.035, 0.63, -0.265), "turns": Vector3(150, 0, 0), "elbows": Vector3(1.2, 0, -0.8), "eyes": Vector3(8, 8, 0)},
	"give": {"hips": Vector3(-3, 0, 0), "chest": Vector3(-6, 0, 0), "head": Vector3(-6, 0, 6), "hands": Vector3(0.1, 0.57, -0.28), "turns": Vector3(95, 0, 0), "eyes": Vector3(50, 24, -5)},
}

func _poses() -> Dictionary: return HIS
func _unit() -> float: return 1.0

## One of his lines is shown. If he does not stand before you he comes, from where you do not look, and your head turns to him.
func speaks(whose: String) -> void:
	var you := _player() as Player
	if whose != who or you == null or you.bike or Moments._busy or not visible or UI.place("tara_ghar").distance_to(you.global_position) > HOME: return
	Sound.play("robot_beep", global_position)
	var asleep := pose == "nap"; var foot := you.global_position; var to := global_position
	if asleep: pose = "stand"
	if not comes and (global_position.distance_to(foot) > 3.2 or not _clear(you.camera.global_position, to + Vector3.UP * 0.85)):
		to = _before_you(you)
		if to == Vector3.INF or (seen(global_position) and not _free(global_position, to)): to = global_position          # no room there, or something between you: you see him from here
		else:
			if not _free(global_position, to): _appear(_behind_you(you, to), to)
			steps = PackedVector3Array([to]); _then = "stand"; _face = null; place = "" if place not in HOSTS else place; comes = true; _strayed = true
	elif comes and steps: to = steps[0]
	_left = 0.1 if place in HOSTS or asleep else STAYS
	borrowed = true; always = true; $Body.disabled = true; get_parent()._weigh(self)
	if comes or _clear(you.camera.global_position, to + Vector3.UP * 0.85): you.face(to + Vector3.UP * 0.6)

## At a hidden place; if there is none he grows into the picture like everybody else.
func _appear(at: Vector3, to: Vector3) -> void:
	global_position = at if at != Vector3.INF else to; speed = 0.0
	var way := to - global_position; if way: rotation.y = atan2(-way.x, -way.z)
	if at == Vector3.INF: visible = false; _grow(true)

func _before_you(you: Player) -> Vector3:
	for far_: float in [1.9, 1.5]:
		for side: float in [0.35, -0.35, 0.0, 0.8, -0.8, 1.3, -1.3, 1.9, -1.9, 2.5, -2.5, PI]:
			var at := _floor(you.global_position + Vector3.FORWARD.rotated(Vector3.UP, you.rig.global_rotation.y + side) * far_)
			if at != Vector3.INF and _fits(at) and _clear(you.camera.global_position, at + Vector3.UP * 0.85): return at
	return Vector3.INF

func _behind_you(you: Player, to: Vector3) -> Vector3:
	for far_: float in [3.2, 2.4, 4.2, 1.6]:
		for side: float in [2.1, -2.1, 1.7, -1.7, 2.6, -2.6, PI]:
			var at := _floor(you.global_position + Vector3.FORWARD.rotated(Vector3.UP, you.rig.global_rotation.y + side) * far_)
			if at != Vector3.INF and _fits(at) and Geometry3D.get_closest_point_to_segment(you.global_position, at, to).distance_to(you.global_position) > 0.6 and _free(at, to): return at
	return Vector3.INF

# ---- what is in the way

func _clear(from: Vector3, to: Vector3) -> bool: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()

## The floor under a point beside you, no more than a step higher or lower.
func _floor(at: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 0.5, 1))
	return hit.position if hit and absf(hit.position.y - at.y) < 0.3 else Vector3.INF

func _body_at(at: Vector3) -> PhysicsShapeQueryParameters3D:
	var ask := PhysicsShapeQueryParameters3D.new(); ask.shape = CapsuleShape3D.new(); ask.shape.radius = 0.22; ask.shape.height = 0.9; ask.collision_mask = 3; ask.exclude = [get_rid()]; ask.transform.origin = at + Vector3.UP * 0.62
	return ask

func _fits(at: Vector3) -> bool: return get_world_3d().direct_space_state.intersect_shape(_body_at(at), 1).is_empty()

## Straight there, on one floor?
func _free(from: Vector3, to: Vector3) -> bool:
	if absf(from.y - to.y) > 0.3 or from.distance_to(to) > 7.0 or not _fits(from) or not _fits(to): return false
	var ask := _body_at(from); ask.motion = to - from
	if get_world_3d().direct_space_state.cast_motion(ask)[0] < 1.0: return false
	for i in range(1, int(from.distance_to(to) * 2.0)): if _floor(from.move_toward(to, i * 0.5)) == Vector3.INF: return false          # no hole of a staircase between
	return true

# ---- with you through the house

## Short legs: he takes bigger steps for them than people do, or his feet would whirl.
func _cycle() -> float: return super() * lerpf(1.1, 1.4, _running())

func _think(delta: float) -> void:
	var was := global_position; var faced := rotation.y
	if _left > 0.0 and not talking: _go_along(delta)
	var aside := was.distance_to(global_position)
	super(delta)
	var shuffles := aside + absf(angle_difference(faced, rotation.y)) * 0.15 - speed * delta          # out of your way, or turning where he stands: his feet move too
	if _left > 0.0 and shuffles > 0.1 * delta: walking = move_toward(walking, 1.0, delta * 10.0); stride += shuffles / _cycle()

## Along your way, softly: faster the farther you are, and he only stops when he is there.
func _walk(delta: float, player: Node3D, away: float) -> void:
	if _left <= 0.0: return super(delta, player, away)
	while steps.size() > 1 and _flat(steps[0] - global_position) < 0.25: steps.remove_at(0)
	var goal := steps[0]; var left := _flat(goal - global_position)          # a point a little ahead, and how far it is in all
	for i in range(1, steps.size()):
		var piece := _flat(steps[i] - steps[i - 1])
		if left < AHEAD: goal = steps[i - 1].lerp(steps[i], minf((AHEAD - left) / maxf(piece, 0.01), 1.0))
		left += piece
	if comes and left < 0.06: return _arrive()
	if not comes: _rests = talking or left < NEAR + (0.6 if _rests else 0.15)
	var to := (player.global_position if _rests and not comes else goal) - global_position
	var turn := angle_difference(rotation.y, atan2(-to.x, -to.z))
	_turns = absf(turn) > (0.1 if _turns or speed > 0.0 else 0.8)          # standing, his head follows you first
	if _turns: rotation.y = rotate_toward(rotation.y, rotation.y + turn, minf(absf(turn) * 5.0, 3.5) * delta)
	var want := clampf(left * 2.5, 0.25, 2.0) if comes else 0.0 if _rests else minf((left - NEAR) * 1.8, 3.3)
	want *= maxf(cos(turn), 0.0)
	speed = maxf(speed + clampf((want - speed) * 5.0, -5.0, 3.0) * delta, 0.0)
	if want == 0.0 and speed < 0.05: speed = 0.0
	pose = "stand"; to = goal - global_position
	global_position += to * minf(speed * delta / maxf(_flat(to), 0.01), 1.0)

static func _flat(way: Vector3) -> float: return Vector2(way.x, way.z).length()

func _go_along(delta: float) -> void:
	var you := _player() as Player; var here := you.global_position; comes = false; _left -= delta
	if _left <= 0.0 or you.bike or not Sound.indoors(here, 0.6): return _stay()
	_strayed = true; place = ""
	_asks -= delta
	if _asks < 0.0: _asks = 0.1; _straight = _free(global_position, here)
	if _straight: steps = PackedVector3Array([here])
	elif (steps[-1] if steps else global_position).distance_to(here) > 0.25: steps.append(here)
	var off := (global_position - here) * Vector3(1, 0, 1)
	if off.length() < 1.1 and _free(global_position, global_position + off.normalized() * 0.4): global_position += off.normalized() * smoothstep(1.1, 0.7, off.length()) * minf(1.8 * delta, 0.2)          # after you

func _arrive() -> void: comes = false; super()

func _stay() -> void: _left = 0.0; borrowed = false; always = false; comes = false; _rests = true; steps = []; speed = 0.0

func _follow_the_day(since: float) -> void:
	if not _strayed: return super(since)
	if not (visible and (seen(global_position) or seen(global_position - Vector3.UP * 0.7)) or seen(Day.spot(_plan()[0], get_parent()).origin)): _be_there()

func _be_there() -> void:
	if comes or talking: return          # an hour jumps while he is on his way to you
	if _left > 0.0: _stay()
	if not borrowed: _strayed = false; $Body.disabled = false
	super()

func _motion(delta: float) -> void:
	super(delta)
	if pose == "dust" and walking < 0.3:
		var t := sin(clock * 7.0)
		add[HAND_R] += Vector3(t * 0.075, absf(cos(clock * 7.0)) * 0.02, 0)
		add[TURN_R].y += t * 22.0
		add[CHEST].y += t * 3.0
	add[HEAD].z += 9.0 * (smoothstep(0.55, 0.62, fposmod(clock * 0.13, 1.0)) - smoothstep(0.85, 0.92, fposmod(clock * 0.13, 1.0)))     # thinks about it
	add[SPINE].z += sin(stride * TAU) * 5.0 * walking                            # he waddles
