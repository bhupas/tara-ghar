class_name Puppet extends AnimatableBody3D
## Moves a body with bones. A pose is a few turns (degrees) and places (metres, from where that part rests):
## it eases from one pose to the next, puts hands and feet where they belong, breathes, blinks and looks at things.
## People, the robot, the cat and all four-legged animals share it. Each kind brings its own POSES.

enum { HIP_AT, HIPS, SPINE, CHEST, NECK, HEAD, HAND_L, HAND_R, TURN_L, TURN_R, FOOT_L, FOOT_R, TOES, TAIL, CURL, EYES, ELBOWS, COUNT }
const PARTS := ["hip_at", "hips", "spine", "chest", "neck", "head", "hand_l", "hand_r", "turn_l", "turn_r", "foot_l", "foot_r", "toes", "tail", "curl", "eyes", "elbows"]
const FULL := 12.0          ## metres: nearer than this every frame, then every 2nd, then every 4th
const FAR := 150.0          ## farther than this nothing moves

@export var pose := "stand"
@export var hands_on_ground := false   ## four legs: the front feet are places on the ground, not in front of the chest
@export var breath := 1.0              ## how big a breath is
@export var detail := 0.4              ## smaller: the simpler meshes come nearer to you

var ease_speed := 6.0       ## how quickly one pose becomes the next
var clock := randf() * 100.0
var speed := 0.0            ## metres per second, now
var stride := 0.0           ## how far through the step, 0 to 1
var _last := 0.0           ## seconds since the bones were last moved
var walking := 0.0          ## 0 standing, 1 in full step
var look_at_point: Variant = null      ## a Vector3 in the world, or null
var looking := 0.0
var slope := 0.0            ## degrees, nose up
var elbow_bend := Vector3(0, 0, 1)     ## where the elbows of a four-legged animal point
var now := PackedVector3Array()
var add := PackedVector3Array()
var poses := {}

var bones: Skeleton3D
var part := {}              ## bone name -> number
var rest := {}              ## bone name -> its place on the unposed body
var limbs := {}
var tail: PackedInt32Array = []
var blink := 0.0
var _next_blink := 2.0
var _gaze := Vector2.ZERO
var _wander := Vector2.ZERO
var _skip := 0.0
var _turn := randi() % 4

func _ready() -> void:
	sync_to_physics = false
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF   # we move in _process
	bones = find_children("*", "Skeleton3D", true, false)[0]
	(bones.get_node("Shape") as MeshInstance3D).lod_bias = detail
	for i in bones.get_bone_count():
		part[bones.get_bone_name(i)] = i
		rest[bones.get_bone_name(i)] = bones.get_bone_global_rest(i).origin
	for side: String in ["l", "r"]:
		if part.has("arm_" + side): limbs["arm_" + side] = _limb_at_rest(["arm_", "fore_", "paw_"], side, Vector3(0, 0, 1))
		if part.has("thigh_" + side): limbs["thigh_" + side] = _limb_at_rest(["thigh_", "shin_", "foot_"], side, Vector3(0, 0, -1))
	for i in range(1, 10):
		if part.has("tail%d" % i): tail.append(part["tail%d" % i])
	var stand := _packed(_poses().stand, null)
	for title: String in _poses(): poses[title] = _packed(_poses()[title], stand)
	now = poses[pose].duplicate()
	add.resize(COUNT)
	_animate(0.0)

## Each kind answers with its own table. A part that is not named stays as in "stand".
func _poses() -> Dictionary: return {"stand": {}}

func _packed(table: Dictionary, base: Variant) -> PackedVector3Array:
	var all := PackedVector3Array()
	if base: all = base.duplicate()
	else: all.resize(COUNT)
	for title: String in table:
		if title in PARTS: all[PARTS.find(title)] = table[title]
	return all

func _limb_at_rest(names: Array, side: String, bend: Vector3) -> Dictionary:
	var a: Vector3 = rest[names[0] + side]; var b: Vector3 = rest[names[1] + side]; var c: Vector3 = rest[names[2] + side]
	var hinge := (c - a).cross(bend).normalized()
	var chest: Vector3 = rest.get("chest" if names[0] == "arm_" else "hips")
	return {"up": part[names[0] + side], "low": part[names[1] + side], "end": part[names[2] + side], "from": a - chest, "rest": c, "a": (b - a).length(), "b": (c - b).length(),
		"up_frame": _frame((b - a).normalized(), hinge).transposed(), "low_frame": _frame((c - b).normalized(), hinge).transposed()}

static func _frame(along: Vector3, hinge: Vector3) -> Basis:
	return Basis(along, hinge.cross(along).normalized(), hinge)
static func _spin(degrees: Vector3) -> Basis:
	return Basis.from_euler(degrees * (PI / 180.0))

## Two bones reach for a place; the joint between them bends towards `bend`.
func _reach(limb: Dictionary, base: Basis, from: Vector3, to: Vector3, bend: Vector3, end: Basis) -> void:
	var a: float = limb.a; var b: float = limb.b
	var way := to - from
	var far := clampf(way.length(), absf(a - b) + 0.001, (a + b) * 0.9995)
	way = way.normalized()
	var hinge := way.cross(bend).normalized()
	var out := hinge.cross(way)
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var high := sqrt(maxf(a * a - along * along, 0.0))
	var up := _frame((way * along + out * high) / a, hinge) * (limb.up_frame as Basis)
	var low := _frame((way * (far - along) - out * high) / b, hinge) * (limb.low_frame as Basis)
	bones.set_bone_pose_rotation(limb.up, (base.transposed() * up).get_rotation_quaternion())
	bones.set_bone_pose_rotation(limb.low, (up.transposed() * low).get_rotation_quaternion())
	bones.set_bone_pose_rotation(limb.end, (low.transposed() * end).get_rotation_quaternion())

func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	var far := eye.global_position.distance_to(global_position) if eye else 0.0
	_think(delta)
	_skip += delta
	_turn = (_turn + 1) % 4
	if not visible or far > FAR or (far > FULL * 3.0 and _turn != 0) or (far > FULL and _turn % 2 != 0): return
	_animate(_skip)
	_skip = 0.0

## Can you see this spot: near enough, in the picture, and nothing solid between?
func seen(spot: Vector3, far := FAR) -> bool:
	var eye := get_viewport().get_camera_3d()
	if eye == null: return false
	if eye.global_position.distance_to(spot) > far or not eye.is_position_in_frustum(spot + Vector3.UP): return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye.global_position, spot + Vector3.UP, 1)).is_empty()

## What this creature decides and where it goes. Runs every frame, also far away.
func _think(_delta: float) -> void: pass
## Small movements on top of the pose: write them into `add`.
func _motion(_delta: float) -> void: pass

## Be in this pose at once, for a picture or after loading.
func snap(title: String, at_clock := 0.0) -> void:
	pose = title; clock = at_clock
	now = poses[title].duplicate()
	_animate(0.0)

func _animate(delta: float) -> void:
	clock += delta
	_last = delta
	var goal: PackedVector3Array = poses[pose]
	var k := 1.0 - exp(-delta * ease_speed)
	for i in COUNT:
		now[i] = now[i].lerp(goal[i], k)
		add[i] = Vector3.ZERO
	var inhale := sin(clock * 1.7) * breath
	add[CHEST].x += inhale * 0.8
	add[HIP_AT].y += inhale * 0.0015
	_motion(delta)
	var hip_turn := _spin(now[HIPS] + add[HIPS] + Vector3(slope, 0, 0))
	var hip: Vector3 = rest.hips + now[HIP_AT] + add[HIP_AT]
	bones.set_bone_pose_position(part.hips, hip)
	bones.set_bone_pose_rotation(part.hips, hip_turn.get_rotation_quaternion())
	var chest_turn := hip_turn
	var chest := hip
	if part.has("spine"):
		var spine := _spin(now[SPINE] + add[SPINE]); var upper := _spin(now[CHEST] + add[CHEST])
		bones.set_bone_pose_rotation(part.spine, spine.get_rotation_quaternion())
		bones.set_bone_pose_rotation(part.chest, upper.get_rotation_quaternion())
		chest = hip + hip_turn * (rest.spine - rest.hips)
		chest_turn = hip_turn * spine
		chest += chest_turn * (rest.chest - rest.spine)
		chest_turn = chest_turn * upper
	_head(delta, chest, chest_turn)
	for right in 2:
		var side := "r" if right else "l"
		var outward := 1.0 if right else -1.0
		var arm: Variant = limbs.get("arm_" + side)
		if arm:
			var to: Vector3 = arm.rest + now[HAND_L + right] + add[HAND_L + right]
			var end := _spin(now[TURN_L + right] + add[TURN_L + right])
			var bend := elbow_bend
			if not hands_on_ground:
				to = chest + chest_turn * (to - rest.chest)
				end = chest_turn * end
				bend = chest_turn * (Vector3(outward * 0.35, -0.5, 1.0) + (now[ELBOWS] + add[ELBOWS]) * Vector3(outward, 1, 1))
			_reach(arm, chest_turn, chest + chest_turn * arm.from, to, bend, end)
		var leg: Variant = limbs.get("thigh_" + side)
		if leg:
			var toes: float = now[TOES].x + add[TOES][right]
			_reach(leg, hip_turn, hip + hip_turn * leg.from, leg.rest + now[FOOT_L + right] + add[FOOT_L + right], Vector3(outward * (0.12 + now[TOES].z), 0, -1), _spin(Vector3(toes, 0, 0)))
	var bend_tail := hip_turn.transposed() * _spin(now[TAIL] + add[TAIL])   # the pose holds the tail in the world, not on the back
	for i in tail.size():
		bones.set_bone_pose_rotation(tail[i], bend_tail.get_rotation_quaternion())
		if i < 2:
			var wave := sin(clock * 1.3 - i * 0.7) * 2.5
			var curl := now[CURL] + add[CURL]
			bend_tail = _spin(Vector3(curl.x + (curl.z if i == 0 else 0.0), curl.y + wave, 0))   # curl.z: how the second bone lies down on the floor

## The pose says how the head is held in the world, whatever the back does; looking at something takes over from there.
func _head(delta: float, chest: Vector3, chest_turn: Basis) -> void:
	if not part.has("head"): return
	var aim := now[HEAD] + add[HEAD]
	var want := Vector2(aim.x, aim.y)
	looking = move_toward(looking, 1.0 if look_at_point != null else 0.0, delta * 2.5)
	var eyes_to := Vector2.ZERO
	if look_at_point != null:
		var way: Vector3 = global_transform.affine_inverse() * (look_at_point as Vector3) - (chest + chest_turn * (rest.head - rest.get("chest", rest.hips)))
		eyes_to = Vector2(rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length())), rad_to_deg(atan2(-way.x, -way.z)))
		if absf(eyes_to.y) > 125.0: eyes_to.y = 0.0; eyes_to.x = 0.0
		_gaze = _gaze.lerp(Vector2(clampf(eyes_to.x, -45, 45), clampf(eyes_to.y, -72, 72)), 1.0 - exp(-delta * 5.0) if delta > 0.0 else 1.0)
	want = want.lerp(_gaze, smoothstep(0.0, 1.0, looking) * 0.92)
	var turn := chest_turn.transposed() * _spin(Vector3(want.x, want.y, aim.z))
	var whole := turn.get_rotation_quaternion()
	var neck := _spin(now[NECK] + add[NECK]).get_rotation_quaternion() * Quaternion.IDENTITY.slerp(whole, 0.4)
	bones.set_bone_pose_rotation(part.neck, neck)
	bones.set_bone_pose_rotation(part.head, neck.inverse() * whole)
	if not part.has("lid_l"): return
	_next_blink -= delta
	if _next_blink < 0.0: _next_blink = randf_range(2.0, 6.0) + 0.3
	blink = maxf(move_toward(blink, 0.0, delta * 9.0), 1.0 if _next_blink < 0.12 else 0.0)
	if randf() < delta * 0.6: _wander = Vector2(randf_range(-4, 4), randf_range(-9, 9))
	var spare := (eyes_to - want if look_at_point != null else _wander).clamp(Vector2(-14, -24), Vector2(14, 24))
	var glance := Quaternion.from_euler(Vector3(deg_to_rad(spare.x), deg_to_rad(spare.y), 0))
	var lids := now[EYES] + add[EYES]
	for side: String in ["l", "r"]:
		var frown := deg_to_rad(lids.z) * (-1.0 if side == "l" else 1.0)
		bones.set_bone_pose_rotation(part["eye_" + side], glance)
		bones.set_bone_pose_rotation(part["lid_" + side], Quaternion.from_euler(Vector3(deg_to_rad(lerpf(maxf(lids.x + spare.x * 0.6, 0.0), 0.0, blink)), 0, frown)))
		if part.has("low_" + side): bones.set_bone_pose_rotation(part["low_" + side], Quaternion.from_euler(Vector3(deg_to_rad(lerpf(-lids.y, 0.0, blink)), 0, 0)))

## One foot in a step: how far forward, how high, how far the toes point down. t runs 0 to 1.
static func step(t: float, long: float, high: float, planted := 0.6) -> Vector3:
	t = fposmod(t, 1.0)
	if t < planted: return Vector3(0, 0, lerpf(-0.5, 0.5, t / planted) * long)
	var s := (t - planted) / (1.0 - planted)
	return Vector3(0, sin(s * PI) * high, lerpf(0.5, -0.5, smoothstep(0.0, 1.0, s)) * long)
