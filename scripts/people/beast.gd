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
@export var size := 1.0
@export var dips := 25.0                                         ## degrees below level: how the neck reaches the grass
@export_group("Yours")
@export var owned := ""                                          ## "hen": only here once you have `nth` of them
@export var nth := 1
@export var young := false                                       ## the young one of its kind: here from the day it is born until it is grown
@export var lamp := 0                                            ## another one's animal, which comes to live with you, at the marker <owned>_shed, once this lamp burns
@export var called := ""                                         ## its name, if data/farm.json has none for it

## Looking after an animal of your own, with one key: stroke it, give it something it likes, take what it gives. Each once a day.
## Whatever you leave out is simply there tomorrow: nobody is ever hungry or sad.
class Care extends Interactable:
	var beast: Beast
	var _next := ""
	func look() -> void:
		_next = ""; prompt = ""
		if not beast.is_yours(): return
		var p := beast.memory(); var words: Dictionary = Bed.FARM.prompts
		_next = "stroke" if p.stroked != Game.day else "" if beast.young else "eat" if p.fed != Game.day and _food() else "take" if p.gave != Game.day else ""
		if _next: prompt = (beast.gives.prompt if _next == "take" else words[_next]) % beast.title()
	func _food() -> String:
		for item: String in beast.gives.eats: if Game.count(item): return item
		return ""
	func use() -> void:
		var p := beast.memory(); var loud := -9.0
		match _next:
			"stroke": p.stroked = Game.day; p.love += 1; beast.enjoy(); beast.glad(6); Game.set_flag("stroked")
			"eat": p.fed = Game.day; p.love += 1; beast.eat(); beast.glad(3); Game.take(_food()); Game.set_flag("fed_animal")
			"take": p.gave = Game.day; loud = 0.0; Game.give(beast.gives.item, int(beast.gives.amount) + int(p.fed == Game.day) + int(p.love >= 10) + int(p.love >= 24))
		if _next: Sound.play({"stroke": "fond", "eat": "cat_eats", "milk": "milk", "wool": "snip"}.get(_next if _next != "take" else beast.gives.item, "got"), global_position)
		if _next: Sound.play(beast.gives.sound, global_position, loud); get_tree().call_group("hands", "act", {"stroke": "stroke", "eat": "feed"}.get(_next, "pull" if beast.gives.item == "milk" else "pick"))
		look(); super()
var care: Care
var gives: Dictionary                                            ## its row of data/farm.json
const FOND := 8                                                  ## so much love, and there may be a young one
const SMALL_FOR := 6                                             ## days

## What it remembers of you.
static func state(kind: String, which: Variant) -> Dictionary: return Game.flags.get_or_add("pet_%s_%s" % [kind, which], {"love": 0, "stroked": 0, "fed": 0, "gave": 0})
func memory() -> Dictionary: return state(owned, "young" if young else str(nth))
func title() -> String: return gives.names[nth - 1] if not young and nth <= gives.names.size() else called
func is_yours() -> bool:
	if young: return Game.has_flag("born_" + owned) and not Game.has_flag("grown_" + owned)
	return lamp in Game.lamps if lamp else Game.count(owned) >= nth
static func _fond(kind: String) -> Array: return range(1, Game.count(kind) + 1).filter(func(n: int) -> bool: return state(kind, n).love >= FOND)

## Every morning: do two who are fond of you have a young one, is a young one grown? One for each kind. The words for a small note, or "".
static func morning() -> String:
	var notes: PackedStringArray = []
	for kind: String in Bed.FARM.animals:
		var its: Dictionary = Bed.FARM.animals[kind]; var fond := _fond(kind)
		if not Game.has_flag("born_" + kind):
			if fond.size() < (1 if kind == "buffalo" else 2): continue
			Game.set_flag("born_" + kind, Game.day); notes.append(Bed.FARM.born.here % [its.young, its.names[fond[0] - 1]])
		elif not Game.has_flag("grown_" + kind) and Game.day - int(Game.flags["born_" + kind]) >= SMALL_FOR:
			Game.set_flag("grown_" + kind); Game.give(kind); Game.flags["pet_%s_%d" % [kind, Game.count(kind)]] = state(kind, "young")
			notes.append(Bed.FARM.born.grown % its.young)
	return " ".join(notes)

var home := Vector3.ZERO
var to: Variant = null
var gait := 0.0            ## 0 walk, 1 trot, 2 gallop
var _until := randf() * 6.0
var _leg := 0.3
var _birdlike := false
var _ears: PackedInt32Array = []
var _wings: PackedInt32Array = []
var _start: Transform3D
var _mother: Beast = null
var _glad := 0.0           ## seconds left of being stroked
var _follows := 0.0        ## seconds it still walks after you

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
	_leg = rest.thigh_l.y * 0.85 * size
	$Model.scale = Vector3.ONE * size
	home = global_position; _start = global_transform
	if part.has("neck") and not _birdlike:                      # as far down as this neck needs to reach the grass
		var up := rad_to_deg(atan2(rest.head.y - rest.neck.y, rest.neck.z - rest.head.z))
		if poses.has("graze"): poses.graze[NECK].x = -up - dips
	($Model/Skeleton3D/Shape as MeshInstance3D).set_instance_shader_parameter("tint", tint)
	if owned:
		gives = Bed.FARM.animals.get(owned, Bed.FARM.animals.buffalo.merged({"amount": 3, "names": []}, true))      # a cow is a small buffalo
		care = Care.new(); care.beast = self; shy = 0.0
		var reach := CollisionShape3D.new(); reach.shape = CapsuleShape3D.new(); reach.shape.radius = 0.45; reach.shape.height = maxf(0.9, 2.6 * _room())
		reach.rotation.x = PI / 2; reach.position.y = _room(); care.add_child(reach); add_child(care)
		if not lamp: visible = is_yours(); Game.loaded.connect(func() -> void: visible = is_yours())          # it thinks seconds later: a game that went on at home began with a yard full of strangers
	if young:
		bones.set_bone_pose_scale(part.head, Vector3.ONE * 1.25)
		if part.has("horns"): bones.set_bone_pose_scale(part.horns, Vector3.ONE * 0.3)
	pose = habits[randi() % habits.size()]
	snap(pose, clock)

func _packed(table: Dictionary, base: Variant) -> PackedVector3Array:
	var t := table.duplicate()
	for key: String in ["hip_at", "hand_l", "hand_r", "foot_l", "foot_r"]:
		if t.has(key): t[key] *= _unit()
	return super(t, base)

func _think(delta: float) -> void:
	if lamp: _move_in()
	elif owned:
		if young and is_yours() and (_mother == null or not visible): _be_born()
		visible = is_yours()
	if not visible and owned: return
	var player := _player()
	var away := player.global_position.distance_to(global_position) if player else 1e9
	if owned and (away < 5.0 or player == null): care.look()          # nobody reads it from farther away
	if away > FAR: return
	look_at_point = player.global_position + Vector3(0, 1.4, 0) if _glad > 0.0 or away < 7.0 and (_follows > 0.0 or fposmod(clock, 9.0) < 4.0) and pose != "graze" else null
	if away < shy and to == null:
		var out := (global_position - player.global_position).normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7))
		to = _allowed(global_position + out * 2.5)
		gait = 1.0; _until = 0.4
	_until -= delta; _glad -= delta; _follows -= delta
	if _glad > 0.0:
		_until = 0.5; var side := angle_difference(rotation.y, atan2(global_position.x - player.global_position.x, global_position.z - player.global_position.z))
		if absf(side) > 1.0 and pose == _upright() and not lamp: rotation.y += signf(side) * delta * 1.6          # round to you; in the shed there is no room for it
	elif (_follows > 0.0 or (swims and owned and away < 5.0)) and (_until < 0.0 or pose not in EATS): _walk_after(player.global_position)      # ducks come to whoever stands at the pond
	elif young and player and _mother._follows > 0.0 and _mother.to == null and to == null:          # does it lie where she would like to stand? Then it goes to the side
		var you := player.global_position - home; you.y = 0.0; var at := global_position - home
		var aside := you.normalized().rotated(Vector3.UP, 2.1 if you.cross(at).y > 0.0 else -2.1) * roams          # and a little back
		if _mother.global_position.distance_to(player.global_position) > 1.2 + _mother._room() and global_position.distance_to(home + aside) > 0.5: to = home + aside; pose = _upright(); _until = 6.0      # not _allowed: she is about to leave
	if _until < 0.0: _choose()
	_go(delta)

const EATS := ["graze", "peck", "dabble"]
func glad(hearts: int) -> void: Joy.rise(self, "heart", global_position + Vector3.UP * (_room() * 2.0 + 0.1), hearts, 0.25 * _unit() + 0.05); Joy.hop($Model)
func enjoy() -> void:
	_glad = 2.6; _follows = 22.0; to = null
	if pose in EATS: pose = _upright()
func eat() -> void:
	pose = "dabble" if swims else "peck" if _birdlike else "graze"
	_until = 5.0; _follows = 25.0; _glad = 0.0; to = null
func _upright() -> String: return "swim" if swims else "stand"

func _walk_after(you: Vector3) -> void:
	var way := global_position - you; way.y = 0.0
	var left := way.length() - 0.8 - _room()
	to = _allowed(you + way.normalized() * (0.8 + _room())) if left > 0.3 else null
	gait = 1.0 if left > 1.5 else 0.0
	pose = _upright(); _until = 1.0

func _be_born() -> void:
	_mother = get_parent().get_children().filter(func(one: Node) -> bool: return one is Beast and one.owned == owned and one.nth == (_fond(owned) + [1])[0] and not one.young)[0]
	home = _mother.home; global_position = _mother.global_position + Vector3(_mother._room() + 0.1, 0, 0).rotated(Vector3.UP, _mother.rotation.y)
	if not swims: global_position.y = Ways.height(global_position.x, global_position.z)

## Once you do not look she has moved.
func _move_in() -> void:
	var there: Transform3D = get_node("../Places/%s_shed" % owned).global_transform if is_yours() else _start
	if home == there.origin or seen(global_position) or seen(there.origin): return
	home = there.origin; global_transform = there; to = null

func _room() -> float: return _unit() * size

func _choose() -> void:
	_until = randf_range(5.0, 16.0)
	gait = 0.0
	if (Game.hour > 19.5 or Game.hour < 5.5) and not swims: pose = night_pose; to = null; return
	if young and randf() < 0.7: to = _allowed(_mother.global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * (_mother._room() + _room() + 0.2))
	elif randf() < 0.45 or swims: to = _allowed(home + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * roams)
	pose = habits[randi() % habits.size()]

## Never into the water, never farther than it may, and those that are yours not into each other.
func _allowed(spot: Vector3) -> Variant:
	var out := spot - home; out.y = 0.0
	spot = home + out.limit_length(0.0 if lamp and is_yours() else roams)
	if not swims and Ground.water_depth(spot.x, spot.z) > 0.02: return null
	spot.y = home.y if swims else Ways.height(spot.x, spot.z)
	if owned: for one in get_parent().get_children(): if one is Beast and one != self and one.owned and one.visible and one.global_position.distance_to(spot) < _room() + one._room(): return null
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
	if _glad > 0.0:                                              # its eyes fall shut and it leans on you; a hen sits down
		var soft := smoothstep(0.0, 0.5, _glad) * (1.0 - smoothstep(2.1, 2.6, _glad))
		add[EYES].x -= now[EYES].x * soft; add[HIPS].z += 3.5 * soft
		if _birdlike and not swims: add[HIP_AT].y -= 0.3 * u * soft
	if tail: add[TAIL].y += sin(clock * 2.3) * 14.0 * maxf(0.0, sin(clock * 0.37))
	for side in 2:
		var q := 1.0 if side else -1.0
		if _ears: bones.set_bone_pose_rotation(_ears[side], Quaternion.from_euler(Vector3(0, 0, q * 0.35 * maxf(0.0, sin(clock * 1.1 + q)) ** 8.0)))
		if _wings: bones.set_bone_pose_rotation(_wings[side], Quaternion.from_euler(Vector3(0, 0, q * (0.9 * absf(sin(clock * 22.0)) if gait >= 1.0 and speed > 0.3 else 0.0))))
	if walking <= 0.0 or swims: return
	var trot := minf(gait, 1.0); var run := maxf(gait - 1.0, 0.0)
	var leg := _leg / size; var long := _step_long() * _planted() / size      # on the unscaled body
	var when := [0.0, lerpf(lerpf(0.25, 0.5, trot), 0.55, run), lerpf(0.5, 0.12, run), lerpf(lerpf(0.75, 1.0, trot), 0.67, run)]
	for i in 4:                                                  # left hind, left front, right hind, right front
		if _birdlike and i % 2: continue
		var foot := Puppet.step(stride + when[i], long, leg * lerpf(0.16, 0.34, gait * 0.5), _planted()) * walking
		add[[FOOT_L, HAND_L, FOOT_R, HAND_R][i]] += foot
		var tip := -foot.y / leg * 170.0
		if i % 2: add[TURN_L if i == 1 else TURN_R].x += tip
		elif i == 0: add[TOES].x += tip
		else: add[TOES].y += tip
	var beat := sin(stride * TAU * 2.0)
	add[HIP_AT].y += (beat * 0.02 + (sin(stride * TAU) * 0.07 - 0.02) * run) * u * walking
	add[HIPS] += Vector3(beat * 1.2 + sin(stride * TAU + 0.9) * 8.0 * run, sin(stride * TAU) * 3.0 * (1.0 - run), 0) * walking
	add[SPINE].x -= sin(stride * TAU + 0.4) * 11.0 * run * walking
	if _birdlike: add[NECK].x += sin(stride * TAU * 2.0) * 16.0 * walking; add[HIPS].z += sin(stride * TAU) * 5.0 * walking
