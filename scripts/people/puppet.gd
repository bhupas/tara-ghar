class_name Puppet extends AnimatableBody3D
## Moves a body with bones. A pose is a few turns (degrees) and places (metres, from where that part rests):
## it eases from one pose to the next, puts hands and feet where they belong, breathes, blinks and looks at things.
## People, the robot, the cat and all four-legged animals share it. Each kind brings its own POSES.

enum { HIP_AT, HIPS, SPINE, CHEST, NECK, HEAD, HAND_L, HAND_R, TURN_L, TURN_R, FOOT_L, FOOT_R, TOES, TAIL, CURL, EYES, ELBOWS, COUNT }
const PARTS := ["hip_at", "hips", "spine", "chest", "neck", "head", "hand_l", "hand_r", "turn_l", "turn_r", "foot_l", "foot_r", "toes", "tail", "curl", "eyes", "elbows"]
const LIVE := 6.0           ## metres: nearer than this every pose is worked out anew, with eyes and all; farther away a recorded loop runs
const PICTURES := 20.0      ## a second, in a recorded loop
const AT_REST := ["stand", "sit", "floor", "lie", "roost", "swim"]      ## 8 are enough for these
const FAR := 150.0          ## farther than this nobody takes single steps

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
var slope := 0.0            ## degrees, nose up: the whole body lies on the hill
var elbow_bend := Vector3(0, 0, 1)     ## where the elbows of a four-legged animal point
var now := PackedVector3Array()
var add := PackedVector3Array()
var poses := {}

var bones: Skeleton3D
var part := {}              ## bone name -> number
var rest := {}              ## bone name -> its place on the unposed body
var arms: Array[Limb] = []             ## left, right
var legs: Array[Limb] = []
var eyes: Array[PackedInt32Array] = []  ## for each side: eye, upper lid, lower lid (or -1)
var tail: PackedInt32Array = []
var blink := 0.0
var _next_blink := 2.0
var _gaze := Vector2.ZERO
var _wander := Vector2.ZERO

# people.gd decides who may move, and keeps its notes here
static var rider: Node3D  ## you
var far := 0.0             ## metres from the eye; a long lens brings it nearer
var worth := 0.0           ## how much you would miss it if the bones stood still; 0: they do
var wait := 0.0            ## no need to move them again before this many seconds
var posed := 0.0           ## when they moved last
var thought := 0.0         ## when _think was last called
var always := false        ## decides every frame, wherever you look
var up := false            ## in the list of those who are awake
var _shape: MeshInstance3D

## A pose or a step, played once and written down. Showing the next picture costs a tenth of working it out.
class Loop:
	var whole: Array[Quaternion] = []      ## every bone, as it is in the first picture
	var moving: PackedInt32Array = []      ## the bones that change
	var turns: Array[Quaternion] = []      ## for each picture, each of those
	var hips := PackedVector3Array()
	var mouth := PackedVector3Array()
	var pictures := 0
	var seconds := 0.0                     ## 0: one step, both feet
static var loops := {}                     ## "hen.glb peck": Loop. All hens share it
const WRITTEN := "res://art/models/people/loops.bin"          ## all of them. After a change to a body or a movement: bash tools/shot.sh run=res://tests/people_test.tscn write
const FINE := 1.0 / 4096.0             ## a thirtieth of a degree: a third of the room
const OF_LOOP := ["whole", "moving", "turns", "hips", "mouth", "pictures", "seconds"]
var _kind := ""
var _loop: Loop = null
var _loop_title := ""
var _picture := -1
var _posed := ""           ## the pose it is easing to
var _easing := 0.0         ## seconds left of that
var near := true           ## near enough to see the eyes move
var _hips := 0
var _spine := -1
var _chest := 0
var _neck := 0
var _head_bone := -1
var _hips_at := Vector3.ZERO
var _to_spine := Vector3.ZERO
var _to_chest := Vector3.ZERO
var _to_head := Vector3.ZERO           ## from the chest, or from the hips of a bird
var _chest_at := Vector3.ZERO

## Two bones and what hangs on them. Typed, because everybody moves four of these all the time.
class Limb:
	var up: int
	var low: int
	var end: int
	var from: Vector3
	var rest: Vector3
	var a: float
	var b: float
	var up_frame: Basis
	var low_frame: Basis

func _ready() -> void:
	sync_to_physics = false
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF   # we move in _process
	var body := func() -> void: process_mode = PROCESS_MODE_INHERIT if visible else PROCESS_MODE_DISABLED      # whoever is not there cannot be bumped into or talked to
	visibility_changed.connect(body); body.call()
	bones = find_children("*", "Skeleton3D", true, false)[0]
	_shape = bones.get_node("Shape")
	_shape.lod_bias = detail
	for i in bones.get_bone_count():
		part[bones.get_bone_name(i)] = i
		rest[bones.get_bone_name(i)] = bones.get_bone_global_rest(i).origin
	for side: String in ["l", "r"]:
		if part.has("arm_" + side): arms.append(_limb_at_rest(["arm_", "fore_", "paw_"], side, Vector3(0, 0, 1)))
		if part.has("thigh_" + side): legs.append(_limb_at_rest(["thigh_", "shin_", "foot_"], side, Vector3(0, 0, -1)))
		if part.has("lid_" + side): eyes.append(PackedInt32Array([part["eye_" + side], part["lid_" + side], part.get("low_" + side, -1)]))
	_hips = part.hips; _spine = part.get("spine", -1); _chest = part.get("chest", -1); _neck = part.get("neck", -1); _head_bone = part.get("head", -1)
	_hips_at = rest.hips; _chest_at = rest.get("chest", rest.hips)
	if _spine >= 0: _to_spine = rest.spine - rest.hips; _to_chest = rest.chest - rest.spine
	if _head_bone >= 0: _to_head = rest.head - _chest_at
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

func _limb_at_rest(names: Array, side: String, bend: Vector3) -> Limb:
	var a: Vector3 = rest[names[0] + side]; var b: Vector3 = rest[names[1] + side]; var c: Vector3 = rest[names[2] + side]
	var hinge := (c - a).cross(bend).normalized()
	var chest: Vector3 = rest.get("chest" if names[0] == "arm_" else "hips")
	var limb := Limb.new()
	limb.up = part[names[0] + side]; limb.low = part[names[1] + side]; limb.end = part[names[2] + side]
	limb.from = a - chest; limb.rest = c; limb.a = (b - a).length(); limb.b = (c - b).length()
	limb.up_frame = _frame((b - a).normalized(), hinge).transposed(); limb.low_frame = _frame((c - b).normalized(), hinge).transposed()
	return limb

static func _frame(along: Vector3, hinge: Vector3) -> Basis:
	return Basis(along, hinge.cross(along).normalized(), hinge)
static func _spin(degrees: Vector3) -> Basis:
	return Basis.from_euler(degrees * (PI / 180.0))

## Two bones reach for a place; the joint between them bends towards `bend`.
func _reach(limb: Limb, base: Basis, from: Vector3, to: Vector3, bend: Vector3, end: Basis) -> void:
	var a := limb.a; var b := limb.b
	var way := to - from
	var far := clampf(way.length(), absf(a - b) + 0.001, (a + b) * 0.9995)
	way = way.normalized()
	var hinge := way.cross(bend).normalized()
	var out := hinge.cross(way)
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var high := sqrt(maxf(a * a - along * along, 0.0))
	var up := _frame((way * along + out * high) / a, hinge) * limb.up_frame
	var low := _frame((way * (far - along) - out * high) / b, hinge) * limb.low_frame
	bones.set_bone_pose_rotation(limb.up, (base.transposed() * up).get_rotation_quaternion())
	bones.set_bone_pose_rotation(limb.low, (up.transposed() * low).get_rotation_quaternion())
	bones.set_bone_pose_rotation(limb.end, (low.transposed() * end).get_rotation_quaternion())

## Only when it stands in a scene without people.gd, which moves everybody much more cheaply.
func _process(delta: float) -> void:
	_think(delta)
	if visible: _animate(delta)

func _player() -> Node3D:
	if not is_instance_valid(rider): rider = get_tree().get_first_node_in_group("player")
	return rider

func shade(on: bool) -> void:
	var want := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _shape.cast_shadow != want: _shape.cast_shadow = want

## Nothing to see but breathing.
func _still() -> bool: return speed < 0.1 and _easing <= 0.0

## Can you see this spot: near enough, in the picture, and nothing solid between?
func seen(spot: Vector3, far := FAR) -> bool:
	var eye := get_viewport().get_camera_3d()
	if eye == null: return false
	if eye.global_position.distance_to(spot) > far or not eye.is_position_in_frustum(spot + Vector3.UP): return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye.global_position, spot + Vector3.UP, 1)).is_empty()

## What this creature decides and where it goes. Out of sight only twice a second.
func _think(_delta: float) -> void: pass
## Small movements on top of the pose: write them into `add`.
func _motion(_delta: float) -> void: pass

## Be in this pose at once, for a picture or after loading.
func snap(title: String, at_clock := 0.0) -> void:
	pose = title; clock = at_clock
	now = poses[title].duplicate()
	_posed = title; _easing = 0.0
	_animate(0.0)

## The next picture of the loop, if there is one for what this body is doing. False: work it out.
func replay(delta: float) -> bool:
	var title := _loop_name()
	if title == "": return false
	if title != _loop_title or _loop == null:
		_loop = loops.get(_kind + title)
		if _loop == null: return false
		_loop_title = title; _picture = -1
		for i in _loop.whole.size(): bones.set_bone_pose_rotation(i, _loop.whole[i])
	clock += delta
	var i := int(fposmod(stride, 1.0) * _loop.pictures) if _loop.seconds == 0.0 else int(fposmod(clock, _loop.seconds) / _loop.seconds * _loop.pictures)
	if i == _picture: return true
	_picture = i
	var at := i * _loop.moving.size()
	for bone in _loop.moving:
		bones.set_bone_pose_rotation(bone, _loop.turns[at])
		at += 1
	bones.set_bone_pose_position(_hips, _loop.hips[i])
	if _loop.mouth: bones.set_bone_pose_scale(part.mouth, _loop.mouth[i])
	return true

## Which recorded loop fits just now; "" if none does.
func _loop_name() -> String: return ""

## Playing every loop at each start took a phone seconds.
static func read_loops() -> bool:
	var file := FileAccess.open_compressed(WRITTEN, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null: return false
	var all: Dictionary = file.get_var()
	for title: String in all:
		var loop := Loop.new(); loops[title] = loop
		for i in OF_LOOP.size(): loop.set(OF_LOOP[i], all[title][i])
	return true

static func write_loops() -> void:
	var all := {}
	for title: String in loops:
		for turns: Array[Quaternion] in [loops[title].whole, loops[title].turns]:
			for i in turns.size(): var q := turns[i]; turns[i] = Quaternion(snappedf(q.x, FINE), snappedf(q.y, FINE), snappedf(q.z, FINE), snappedf(q.w, FINE))
		all[title] = OF_LOOP.map(func(what: String) -> Variant: return loops[title].get(what))
	FileAccess.open_compressed(WRITTEN, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD).store_var(all)

## people.gd calls this once, while the game loads.
func record(anew := false) -> void:
	_kind = $Model.scene_file_path.get_file() + " "
	var before := [pose, clock, stride]
	look_at_point = null
	if anew: _record_loops()
	stride = before[2]; walking = 0.0; speed = 0.0
	snap(before[0], before[1])

func _record_loops() -> void: pass

## Plays what this body does now and writes it down. seconds 0: one step.
func _write_down(title: String, seconds: float) -> void:
	if loops.has(_kind + title): return
	var loop := Loop.new()
	loop.seconds = seconds
	loop.pictures = 24 if seconds == 0.0 else roundi(seconds * (8.0 if title in AT_REST else PICTURES))
	var over := 0 if seconds == 0.0 else loop.pictures / 7                      # these run on past the end and melt into the beginning
	var shots: Array[Array] = []
	var places := PackedVector3Array(); var mouths := PackedVector3Array()
	var tick := (seconds if seconds > 0.0 else 1.0) / loop.pictures
	clock = -tick
	for i in loop.pictures + over:
		if seconds == 0.0: stride = float(i) / loop.pictures
		_animate(tick)
		var shot: Array[Quaternion] = []
		for bone in bones.get_bone_count(): shot.append(bones.get_bone_pose_rotation(bone))
		shots.append(shot)
		places.append(bones.get_bone_pose_position(_hips))
		if part.has("mouth"): mouths.append(bones.get_bone_pose_scale(part.mouth))
	for i in over:
		var late := i + loop.pictures; var k := float(i) / over
		for bone in shots[i].size(): shots[i][bone] = (shots[late][bone] as Quaternion).slerp(shots[i][bone], k)
		places[i] = places[late].lerp(places[i], k)
		if mouths: mouths[i] = mouths[late].lerp(mouths[i], k)
	loop.whole.assign(shots[0])
	for bone in loop.whole.size():
		for shot in shots:
			if absf(loop.whole[bone].dot(shot[bone])) < 0.99999: loop.moving.append(bone); break      # half a degree
	for i in loop.pictures:
		for bone in loop.moving: loop.turns.append(shots[i][bone])
	loop.hips = places.slice(0, loop.pictures)
	if mouths and Array(mouths).any(func(m: Vector3) -> bool: return m != mouths[0]): loop.mouth = mouths.slice(0, loop.pictures)
	loops[_kind + title] = loop

func _animate(delta: float) -> void:
	_loop = null
	clock += delta
	_last = delta
	add.fill(Vector3.ZERO)
	if pose != _posed: _posed = pose; _easing = 9.0 / ease_speed
	if _easing > 0.0:                                          # after that it is there, to a tenth of a millimetre
		_easing -= delta
		var goal: PackedVector3Array = poses[pose]
		var k := 1.0 - exp(-delta * ease_speed)
		for i in COUNT: now[i] = now[i].lerp(goal[i], k)
	var inhale := sin(clock * 1.7) * breath
	add[CHEST].x += inhale * 0.8
	add[HIP_AT].y += inhale * 0.0015
	_motion(delta)
	var hip_turn := _spin(now[HIPS] + add[HIPS])
	var hip := _hips_at + now[HIP_AT] + add[HIP_AT]
	bones.set_bone_pose_position(_hips, hip)
	bones.set_bone_pose_rotation(_hips, hip_turn.get_rotation_quaternion())
	var chest_turn := hip_turn
	var chest := hip
	if _spine >= 0:
		var spine := _spin(now[SPINE] + add[SPINE]); var upper := _spin(now[CHEST] + add[CHEST])
		bones.set_bone_pose_rotation(_spine, spine.get_rotation_quaternion())
		bones.set_bone_pose_rotation(_chest, upper.get_rotation_quaternion())
		chest = hip + hip_turn * _to_spine
		chest_turn = hip_turn * spine
		chest += chest_turn * _to_chest
		chest_turn = chest_turn * upper
	_head(delta, chest, chest_turn)
	for right in 2:
		var outward := 1.0 if right else -1.0
		if arms:
			var arm := arms[right]
			var to := arm.rest + now[HAND_L + right] + add[HAND_L + right]
			var end := _spin(now[TURN_L + right] + add[TURN_L + right])
			var bend := elbow_bend
			if not hands_on_ground:
				to = chest + chest_turn * (to - _chest_at)
				end = chest_turn * end
				bend = chest_turn * (Vector3(outward * 0.35, -0.5, 1.0) + (now[ELBOWS] + add[ELBOWS]) * Vector3(outward, 1, 1))
			_reach(arm, chest_turn, chest + chest_turn * arm.from, to, bend, end)
		if legs:
			var leg := legs[right]
			var toes: float = now[TOES].x + add[TOES][right]
			var knee := Vector3(outward * (0.12 + now[TOES].z), 0, -1); var sole := _spin(Vector3(toes, 0, 0))
			if now[TOES].y > 0.0:                               # lying down: knees and toes point where the belly does
				knee = knee.lerp(hip_turn * knee, now[TOES].y); sole = Basis(sole.get_rotation_quaternion().slerp(hip_turn.get_rotation_quaternion(), now[TOES].y))
			_reach(leg, hip_turn, hip + hip_turn * leg.from, leg.rest + now[FOOT_L + right] + add[FOOT_L + right], knee, sole)
	var bend_tail := hip_turn.transposed() * _spin(now[TAIL] + add[TAIL])   # the pose holds the tail in the world, not on the back
	for i in tail.size():
		bones.set_bone_pose_rotation(tail[i], bend_tail.get_rotation_quaternion())
		if i < 2:
			var wave := sin(clock * 1.3 - i * 0.7) * 2.5
			var curl := now[CURL] + add[CURL]
			bend_tail = _spin(Vector3(curl.x + (curl.z if i == 0 else 0.0), curl.y + wave, 0))   # curl.z: how the second bone lies down on the floor

## The pose says how the head is held in the world, whatever the back does; looking at something takes over from there.
func _head(delta: float, chest: Vector3, chest_turn: Basis) -> void:
	if _head_bone < 0: return
	var aim := now[HEAD] + add[HEAD]
	var want := Vector2(aim.x, aim.y)
	looking = move_toward(looking, 1.0 if look_at_point != null else 0.0, delta * 2.5)
	var eyes_to := Vector2.ZERO
	if look_at_point != null:
		var way: Vector3 = global_transform.affine_inverse() * (look_at_point as Vector3) - (chest + chest_turn * _to_head)
		eyes_to = Vector2(rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length())), rad_to_deg(atan2(-way.x, -way.z)))
		if absf(eyes_to.y) > 125.0: eyes_to.y = 0.0; eyes_to.x = 0.0
		_gaze = _gaze.lerp(Vector2(clampf(eyes_to.x, -45, 45), clampf(eyes_to.y, -72, 72)), 1.0 - exp(-delta * 5.0) if delta > 0.0 else 1.0)
	want = want.lerp(_gaze, smoothstep(0.0, 1.0, looking) * 0.92)
	var turn := chest_turn.transposed() * _spin(Vector3(want.x, want.y, aim.z))
	var whole := turn.get_rotation_quaternion()
	var neck := _spin(now[NECK] + add[NECK]).get_rotation_quaternion() * Quaternion.IDENTITY.slerp(whole, 0.4)
	bones.set_bone_pose_rotation(_neck, neck)
	bones.set_bone_pose_rotation(_head_bone, neck.inverse() * whole)
	if eyes.is_empty() or (not near and delta > 0.0): return
	_next_blink -= delta
	if _next_blink < 0.0: _next_blink = randf_range(2.0, 6.0) + 0.3
	blink = maxf(move_toward(blink, 0.0, delta * 9.0), 1.0 if _next_blink < 0.12 else 0.0)
	if randf() < delta * 0.6: _wander = Vector2(randf_range(-4, 4), randf_range(-9, 9))
	var spare := (eyes_to - want if look_at_point != null else _wander).clamp(Vector2(-14, -24), Vector2(14, 24))
	var glance := Quaternion.from_euler(Vector3(deg_to_rad(spare.x), deg_to_rad(spare.y), 0))
	var lids := now[EYES] + add[EYES]
	for right in 2:
		var frown := deg_to_rad(lids.z) * (1.0 if right else -1.0)
		bones.set_bone_pose_rotation(eyes[right][0], glance)
		bones.set_bone_pose_rotation(eyes[right][1], Quaternion.from_euler(Vector3(deg_to_rad(lerpf(maxf(lids.x + spare.x * 0.6, 0.0), 0.0, blink)), 0, frown)))
		if eyes[right][2] >= 0: bones.set_bone_pose_rotation(eyes[right][2], Quaternion.from_euler(Vector3(deg_to_rad(lerpf(-lids.y, 0.0, blink)), 0, 0)))

## One foot in a step: how far forward, how high, how far the toes point down. t runs 0 to 1.
static func step(t: float, long: float, high: float, planted := 0.6) -> Vector3:
	t = fposmod(t, 1.0)
	if t < planted: return Vector3(0, 0, lerpf(-0.5, 0.5, t / planted) * long)
	var s := (t - planted) / (1.0 - planted)
	return Vector3(0, sin(s * PI) * high, lerpf(0.5, -0.5, smoothstep(0.0, 1.0, s)) * long)

## One of the things in art/models/people, tied to a bone.
func _tie(title: String, bone: String) -> MeshInstance3D:
	var knot := BoneAttachment3D.new(); knot.name = title; bones.add_child(knot); knot.bone_name = bone
	var model: Node = load("res://art/models/people/%s.glb" % title).instantiate()
	var thing := MeshInstance3D.new(); thing.mesh = model.find_child("Shape").mesh; model.free()
	thing.material_override = _shape.material_override; thing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; thing.visibility_range_end = 45.0
	knot.add_child(thing)
	return thing
