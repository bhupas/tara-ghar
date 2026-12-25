class_name Beast extends Puppet
## An animal that lives round one place: it eats, looks about, wanders a little and lies down at night.
## Hens and ducks too: they are a body, a neck and two legs of the same kind.

## Written for hips one metre high; _packed makes it fit.
const POSES := {
	"stand": {"tail": Vector3(70, 0, 0), "curl": Vector3(3, 0, 0), "eyes": Vector3(56, 0, -7)},
	"graze": {"hip_at": Vector3(0, -0.06, 0), "hips": Vector3(-8, 0, 0), "chest": Vector3(-30, 0, 0), "head": Vector3(-46, 0, 0), "tail": Vector3(74, 0, 0), "curl": Vector3(3, 0, 0), "eyes": Vector3(38, 0, -4)},
	"lie": {"hip_at": Vector3(0, -0.6, 0), "hand_l": Vector3(0, -0.05, -0.1), "hand_r": Vector3(0, -0.05, -0.16), "turn_l": Vector3(80, 0, 0), "turn_r": Vector3(80, 0, 0), "foot_l": Vector3(-0.05, -0.33, -0.08), "foot_r": Vector3(0.05, -0.33, -0.08), "toes": Vector3(76, 0, 0.5),
		"head": Vector3(-6, 0, 0), "tail": Vector3(30, 40, 0), "curl": Vector3(0, 24, -20), "eyes": Vector3(38, 0, -9)},
	"peck": {"hip_at": Vector3(0, -0.08, -0.05), "hips": Vector3(-34, 0, 0), "neck": Vector3(-88, 0, 0), "head": Vector3(-62, 0, 0)},
	"roost": {"hip_at": Vector3(0, -0.5, 0), "neck": Vector3(24, 0, 0)},
	"swim": {"hip_at": Vector3(0, -0.8, 0)},
	"dabble": {"hip_at": Vector3(0, -0.7, 0.1), "hips": Vector3(-72, 0, 0), "neck": Vector3(-30, 0, 0), "head": Vector3(-120, 0, 0)},
}

@export var roams := 5.0                                         ## metres round the place where it starts
@export var habits := PackedStringArray(["graze", "graze", "stand"])      ## not = [...]: then every animal has these in the finished game (tests/test_logic.gd)
@export var night_pose := "lie"
@export var pace := 0.7                                          ## metres per second, walking
@export var shy := 0.0                                           ## runs from you when you are nearer than this
@export var swims := false
@export var tint := Color.WHITE
@export var owned := ""                                          ## "hen": only here once you have bought `nth` of them
@export var nth := 1

## What an animal of your own gives you, once a day.
class Gives extends Interactable:
	var beast: Beast
	var what: Dictionary
	func ready_now() -> bool: return Game.flags.get("gave_%s_%d" % [beast.owned, beast.nth], 0) != Game.day
	func use() -> void:
		Game.flags["gave_%s_%d" % [beast.owned, beast.nth]] = Game.day; prompt = ""
		Game.give(what.item, int(what.amount)); Sound.play(what.sound, global_position)
		super()
var gives: Gives

var home := Vector3.ZERO
var to: Variant = null
var gait := 0.0            ## 0 walk, 1 trot, 2 gallop
var _until := randf() * 6.0
var _leg := 0.3
var _birdlike := false
var _ears: PackedInt32Array = []
var _wings: PackedInt32Array = []

func _poses() -> Dictionary: return POSES
func _unit() -> float: return rest.hips.y

func _ready() -> void:
	hands_on_ground = true
	elbow_bend = Vector3(0, 0.35, 1)
	add_to_group("animals")
	super()
	_birdlike = not part.has("spine")
	if part.has("ear_l"): _ears = [part.ear_l, part.ear_r]
	if part.has("wing_l"): _wings = [part.wing_l, part.wing_r]
	_leg = rest.thigh_l.y * 0.85
	home = global_position
	if part.has("neck") and not _birdlike:                      # as far down as this neck needs to reach the grass
		var up := rad_to_deg(atan2(rest.head.y - rest.neck.y, rest.neck.z - rest.head.z))
		if poses.has("graze"): poses.graze[NECK].x = -up - 32.0
	($Model/Skeleton3D/Shape as MeshInstance3D).set_instance_shader_parameter("tint", tint)
	if owned:
		gives = Gives.new(); gives.beast = self; gives.what = preload("res://scripts/village/bed.gd").FARM.animals[owned]
		var reach := CollisionShape3D.new(); reach.shape = SphereShape3D.new(); reach.shape.radius = 0.45; reach.position.y = _unit(); gives.add_child(reach); add_child(gives)
	pose = habits[randi() % habits.size()]
	snap(pose, clock)

func _packed(table: Dictionary, base: Variant) -> PackedVector3Array:
	var t := table.duplicate()
	for key: String in ["hip_at", "hand_l", "hand_r", "foot_l", "foot_r"]:
		if t.has(key): t[key] *= _unit()
	return super(t, base)

func _think(delta: float) -> void:
	if owned != "":
		visible = Game.count(owned) >= nth
		gives.prompt = gives.what.prompt if visible and gives.ready_now() else ""
		if not visible: return
	var player := _player()
	var away := player.global_position.distance_to(global_position) if player else 1e9
	if away > FAR: return
	look_at_point = player.global_position + Vector3(0, 1.4, 0) if away < 7.0 and fposmod(clock, 9.0) < 4.0 and pose != "graze" else null
	if away < shy and to == null:
		var out := (global_position - player.global_position).normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7))
		to = _allowed(global_position + out * 2.5)
		gait = 1.0; _until = 0.4
	_until -= delta
	if _until < 0.0: _choose()
	_go(delta)

func _choose() -> void:
	_until = randf_range(5.0, 16.0)
	gait = 0.0
	if (Game.hour > 19.5 or Game.hour < 5.5) and not swims: pose = night_pose; to = null; return
	if randf() < 0.45 or swims: to = _allowed(home + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * roams)
	pose = habits[randi() % habits.size()]

## Never into the water, never farther than it may.
func _allowed(spot: Vector3) -> Variant:
	var out := spot - home; out.y = 0.0
	spot = home + out.limit_length(roams)
	if not swims and Ground.water_depth(spot.x, spot.z) > 0.02: return null
	spot.y = home.y if swims else Ways.height(spot.x, spot.z)
	return spot

func _go(delta: float) -> void:
	var here := global_position
	if to == null: speed = move_toward(speed, 0.0, delta * 3.0)
	else:
		var way: Vector3 = to - here; way.y = 0.0
		var flat := way.length()
		if flat < 0.08: to = null
		else:
			speed = move_toward(speed, minf(pace * (1.0 + gait * 1.6), flat * 2.5 + 0.1), delta * (2.0 + gait * 4.0))
			var heading := atan2(-way.x, -way.z)
			rotation.y = rotate_toward(rotation.y, heading, delta * (2.2 + gait * 3.0))
			if absf(angle_difference(rotation.y, heading)) < 0.9: here += way / flat * minf(speed * delta, flat)
			here.y = home.y if swims else Ways.height(here.x, here.z)
			global_position = here
	_legs(delta)

## How far the legs are through their step, and how steep the ground is.
func _legs(delta: float) -> void:
	walking = move_toward(walking, 1.0 if speed > 0.08 else 0.0, delta * 5.0)
	stride += speed * delta / _step_long()
	if walking > 0.0 and not swims and not _birdlike:
		var ahead: Vector3 = -global_basis.z * rest.hips.y * 0.6
		var rise := Ways.height(global_position.x + ahead.x, global_position.z + ahead.z) - Ways.height(global_position.x - ahead.x, global_position.z - ahead.z)
		slope = lerpf(slope, clampf(rad_to_deg(atan(rise / (rest.hips.y * 1.2))), -30.0, 30.0), 1.0 - exp(-delta * 6.0))
		$Model.rotation_degrees.x = slope

const STEPS := ["step 0", "step 1", "step 2", "step 3", "step 4", "step 5", "step 6", "step 7", "step 8"]      ## from walking over trotting to galloping
func _loop_name() -> String:
	if pose != _posed or _easing > 0.0 or looking > 0.0: return ""
	if walking == 1.0 and not swims: return STEPS[roundi(gait * 4.0)]
	return pose if far > LIVE and (walking == 0.0 or swims) else ""

func _gaits() -> Array: return [0.0, 1.0]

func _record_loops() -> void:
	for title in habits + PackedStringArray([night_pose]):
		snap(title)
		_write_down(title, 7.0 if title in ["peck", "graze"] else 4.0)
	if swims: return
	walking = 1.0
	for g: float in _gaits():
		gait = g; speed = pace * (1.0 + gait * 1.6)
		snap("stand")
		_write_down(STEPS[roundi(g * 4.0)], 0.0)
	gait = 0.0

func _planted() -> float: return lerpf(0.62, 0.5, gait) if gait < 1.0 else lerpf(0.5, 0.3, gait - 1.0)
func _step_long() -> float: return _leg * (lerpf(0.75, 1.25, gait) if gait < 1.0 else lerpf(1.25, 1.55, gait - 1.0)) / _planted()

func _motion(_delta: float) -> void:
	var u: float = _unit()
	if pose in ["graze", "peck", "dabble"] and walking < 0.5:
		var bite := sin(clock * (2.6 if pose == "graze" else 9.0))
		if pose == "peck": add[NECK].x += 60.0 * smoothstep(-0.1, 0.5, sin(clock * 0.8 + bite * 0.12)) + maxf(0.0, bite) * 14.0      # looks up, then again and again at the same grain
		else: add[HEAD].x += bite * 4.0; add[NECK].y += sin(clock * 0.45) * 10.0
	if tail: add[TAIL].y += sin(clock * 2.3) * 14.0 * maxf(0.0, sin(clock * 0.37))
	for side in 2:
		var q := 1.0 if side else -1.0
		if _ears: bones.set_bone_pose_rotation(_ears[side], Quaternion.from_euler(Vector3(0, 0, q * 0.35 * maxf(0.0, sin(clock * 1.1 + q)) ** 8.0)))
		if _wings: bones.set_bone_pose_rotation(_wings[side], Quaternion.from_euler(Vector3(0, 0, q * (0.9 * absf(sin(clock * 22.0)) if gait >= 1.0 and speed > 0.3 else 0.0))))
	if walking <= 0.0 or swims: return
	var trot := minf(gait, 1.0); var run := maxf(gait - 1.0, 0.0)
	var long := _step_long() * _planted()
	var when := [0.0, lerpf(lerpf(0.25, 0.5, trot), 0.55, run), lerpf(0.5, 0.12, run), lerpf(lerpf(0.75, 1.0, trot), 0.67, run)]
	for i in 4:                                                  # left hind, left front, right hind, right front
		if _birdlike and i % 2: continue
		var foot := Puppet.step(stride + when[i], long, _leg * lerpf(0.16, 0.34, gait * 0.5), _planted()) * walking
		add[[FOOT_L, HAND_L, FOOT_R, HAND_R][i]] += foot
		var tip := -foot.y / _leg * 170.0
		if i % 2: add[TURN_L if i == 1 else TURN_R].x += tip
		elif i == 0: add[TOES].x += tip
		else: add[TOES].y += tip
	var beat := sin(stride * TAU * 2.0)
	add[HIP_AT].y += (beat * 0.02 + (sin(stride * TAU) * 0.07 - 0.02) * run) * u * walking
	add[HIPS] += Vector3(beat * 1.2 + sin(stride * TAU + 0.9) * 8.0 * run, sin(stride * TAU) * 3.0 * (1.0 - run), 0) * walking
	add[SPINE].x -= sin(stride * TAU + 0.4) * 11.0 * run * walking
	if _birdlike: add[NECK].x += sin(stride * TAU * 2.0) * 16.0 * walking; add[HIPS].z += sin(stride * TAU) * 5.0 * walking
