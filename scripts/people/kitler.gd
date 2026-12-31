class_name Kitler extends Puppet
## Small, black and white, very serious. He comes when he likes: core calls appear() and leave(), never anything else.

signal gone                 ## nobody can see him any more

const SAT := {"hip_at": Vector3(0, -0.122, -0.03), "hips": Vector3(42, 0, 0), "spine": Vector3(6, 0, 0), "chest": Vector3(2, 0, 0), "hand_l": Vector3(0.014, 0, 0), "hand_r": Vector3(-0.014, 0, 0),
	"foot_l": Vector3(-0.012, -0.045, -0.06), "foot_r": Vector3(0.012, -0.045, -0.06), "toes": Vector3(62, 0, 0.22), "tail": Vector3(62, 96, 0), "curl": Vector3(0, 23, -62), "head": Vector3(-3, 0, 0), "eyes": Vector3(22, 34, 9)}
const POSES := {
	"stand": {"eyes": Vector3(24, 34, 9), "tail": Vector3(14, 0, 0), "curl": Vector3(-9, 0, 0)},
	"sit": SAT,
	"loaf": {"hip_at": Vector3(0, -0.139, -0.01), "spine": Vector3(-3, 0, 0), "chest": Vector3(3, 0, 0), "hand_l": Vector3(0.012, -0.016, 0.022), "hand_r": Vector3(-0.012, -0.016, 0.022), "turn_l": Vector3(-80, 0, 0), "turn_r": Vector3(-80, 0, 0),
		"foot_l": Vector3(-0.012, -0.045, -0.045), "foot_r": Vector3(0.012, -0.045, -0.045), "toes": Vector3(62, 0, 0.2), "tail": Vector3(58, 92, 0), "curl": Vector3(0, 20, -58), "head": Vector3(-4, 0, 0), "eyes": Vector3(13, 24, 7)},
	"sleep": {"hip_at": Vector3(-0.05, -0.147, -0.03), "hips": Vector3(0, 0, 74), "spine": Vector3(-50, 0, 0), "chest": Vector3(-52, 0, 0), "neck": Vector3(-34, 0, 0), "head": Vector3(-12, -172, 0), "hand_l": Vector3(0.05, -0.008, 0.1), "hand_r": Vector3(0.0, 0.0, 0.09),
		"foot_l": Vector3(0.09, -0.045, -0.09), "foot_r": Vector3(0.02, -0.03, -0.08), "toes": Vector3(70, 0, 0), "tail": Vector3(38, 48, 0), "curl": Vector3(0, 27, -38), "eyes": Vector3(0, 0, 4)},
	"round_star": {"hip_at": Vector3(-0.105, -0.147, 0.075), "hips": Vector3(0, 26, 74), "spine": Vector3(-44, 0, 0), "chest": Vector3(-50, 0, 0), "neck": Vector3(-40, 0, 0), "head": Vector3(-20, -172, -10), "hand_l": Vector3(0.15, 0.06, 0.17), "hand_r": Vector3(0.085, -0.01, 0.13),
		"foot_l": Vector3(0.04, -0.045, 0.09), "foot_r": Vector3(-0.02, -0.03, 0.09), "toes": Vector3(70, 0, 0), "tail": Vector3(38, 66, 0), "curl": Vector3(0, 22, -38), "eyes": Vector3(0, 0, 4)},      # curled round a ball 0.15 m wide that lies 0.03 m to his right and 0.115 m behind him
	"crouch": {"hip_at": Vector3(0, -0.075, 0.02), "hips": Vector3(9, 0, 0), "chest": Vector3(6, 0, 0), "head": Vector3(22, 0, 0), "tail": Vector3(16, 0, 0), "curl": Vector3(-4, 0, 0), "eyes": Vector3(34, 40, 6)},
	"leap": {"hip_at": Vector3(0, 0.05, 0), "hips": Vector3(30, 0, 0), "spine": Vector3(-6, 0, 0), "chest": Vector3(-8, 0, 0), "hand_l": Vector3(0, 0.15, -0.1), "hand_r": Vector3(0, 0.14, -0.09), "turn_l": Vector3(40, 0, 0), "turn_r": Vector3(40, 0, 0),
		"foot_l": Vector3(0, -0.04, 0.09), "foot_r": Vector3(0, -0.035, 0.1), "toes": Vector3(-70, 0, 0), "tail": Vector3(10, 0, 0), "curl": Vector3(-5, 0, 0), "head": Vector3(12, 0, 0), "eyes": Vector3(36, 40, 6)},
}
const WALK := 0.55
const TROT := 1.7

@export var at_home := false     ## later: he lives here now, and picks his own places
@export var far_size := 0.022    ## seen from far away he is never smaller than this part of the picture (up to 11 times his size)

var _slow_blink := -1.0
var _until := 0.0
var _mood := 0
var _path: Array = []            ## places still to walk to
var _pace := WALK
var _then := ""
var _leaving := false
var _leaving_for := 0.0
var _low := false                ## he leaves over the ground, not over a roof
var _size := 1.0
var _on_wall := false            ## he is somewhere of his own accord: on your garden wall, or for a glimpse
var _topi: MeshInstance3D          ## it was meant for somebody else
var _seen_for := 0.0             ## seconds you have had him in the picture there
var _gone_on := -1               ## the day he left again
var _glimpse: Node3D = null      ## the place where you may catch a glimpse of him just now
var _last_spot := ""             ## and the one before: never the same twice in a row
var _glimpsed := -1              ## the day you last did
var _there_for := 0.0            ## seconds he has been there
var _spots: Array = []           ## the twelve places for that

func _poses() -> Dictionary:
	return POSES.merged({"groom": SAT.merged({"spine": Vector3(2, 0, 0), "chest": Vector3(-6, 0, 0), "hand_r": Vector3(-0.022, 0.172, -0.105), "turn_r": Vector3(-60, 0, 0), "head": Vector3(-30, -8, 0), "eyes": Vector3(6, 14, 6)}, true)})

func _ready() -> void:
	hands_on_ground = true
	detail = 1.0
	always = true
	super()
	if get_tree().current_scene != self and not at_home: visible = false
	Game.loaded.connect(func() -> void:
		if _on_wall: _on_wall = false; _glimpse = null; visible = false
		_gone_on = -1; _topi.visible = Game.has_flag("cat_topi"))
	_topi = _tie("topi_small", "head"); _topi.position = Vector3(0, 0.06, -0.021); _topi.scale = Vector3.ONE * 1.16; _topi.visible = Game.has_flag("cat_topi")
	Game.flag_set.connect(func(flag: String, on: Variant) -> void: if flag == "cat_topi": _topi.visible = on; if on: create_tween().tween_property(_topi, "scale", Vector3.ONE, 0.5).from(Vector3.ONE * 0.01).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))

## He is there: on a wall, a roof, a cushion. facing is a point he looks towards, pose one of POSES.
func appear(place: Vector3, facing: Vector3, how := "sit") -> void:
	global_position = place
	var way := facing - place
	rotation = Vector3(0, atan2(-way.x, -way.z), 0)
	_leaving = false; _path = []; speed = 0.0; walking = 0.0; visible = true; _glimpse = null; look_at_point = null
	snap(how, randf() * 20.0)
	_until = 3.0; _mood = 0

## He gets up, walks away from you (or to this point) and is gone once something hides him. He never just vanishes.
func leave(along: Variant = null) -> void:
	if not visible or _leaving: return
	_leaving = true; _leaving_for = 0.0; look_at_point = null
	var player := _player()
	var away := (global_position - player.global_position) if player else global_basis.z * -1.0
	away.y = 0.0
	if along: _low = true; return walk([along], TROT, "stand")
	var on_roof := global_position.y > Ground.height(global_position.x, global_position.z) + 1.5
	var to := global_position + away.normalized() * (6.0 if on_roof else 40.0)
	to.y = global_position.y - 4.0 if on_roof else Ground.height(to.x, to.z)   # over the ridge and down the other side
	_low = not on_roof
	walk([to], WALK if on_roof else TROT, "stand")

func walk(places: Array, pace := WALK, then := "sit") -> void:
	_path = places.duplicate(); _pace = pace; _then = then; pose = "stand"

## Up onto a wall, or down.
func jump_to(place: Vector3, then := "sit") -> void:
	var from := global_position
	var way := place - from
	rotation.y = atan2(-way.x, -way.z)
	pose = "crouch"; ease_speed = 9.0
	var high := maxf(from.y, place.y) + 0.25 - from.y
	var tween := create_tween()
	tween.tween_interval(0.45)
	tween.tween_callback(func() -> void: pose = "leap"; ease_speed = 16.0)
	tween.tween_method(func(t: float) -> void:
		global_position = Vector3(lerpf(from.x, place.x, t), from.y + way.y * t + 4.0 * (high - way.y * 0.5) * t * (1.0 - t), lerpf(from.z, place.z, t)), 0.0, 1.0, 0.42)
	tween.tween_callback(func() -> void: pose = "crouch")
	tween.tween_interval(0.25)
	tween.tween_callback(func() -> void: pose = then; ease_speed = 5.0)

## In the language of cats: I like you. One heart, if you are near enough to be meant.
func slow_blink() -> void:
	_slow_blink = 0.0
	if near and is_instance_valid(rider) and rider.global_position.distance_to(global_position) < 5.0: Joy.rise(self, "heart", bones.to_global(bones.get_bone_global_pose(_head_bone).origin) + Vector3.UP * 0.16, 1, 0.02)

## One evening he sits on your garden wall. He appears only where nobody looks, stays while you keep 5 m away, and goes a
## little after you have seen him: core hears of it as the moment "cat_wall". If you scare him, he is back the next evening.
func _visit(delta: float) -> void:
	var place := get_parent().get_node_or_null("Places/garden_wall") as Node3D
	var player := _player()
	if place == null or player == null: return
	var evening := Game.hour >= 17.0 and Game.hour < 23.0
	if not _on_wall:
		if visible or not evening or _gone_on == Game.day or not Story.holds("cat_on_wall") or Story.holds("saw_cat_wall"): return
		if player.global_position.distance_to(place.global_position) < 8.0 or seen(place.global_position - Vector3.UP * 0.7): return
		appear(place.global_position, place.global_position - place.global_basis.z)
		_on_wall = true; _seen_for = 0.0
		return
	if seen(global_position - Vector3.UP * 0.7, 25.0):          # his chest, not the air above him
		var before := _seen_for
		_seen_for += delta
		if before < 3.0 and _seen_for >= 3.0: Story.moment.emit("cat_wall")
	elif _seen_for >= 3.0: _seen_for += delta
	if evening and _seen_for < 9.0 and player.global_position.distance_to(global_position) > 5.0: return
	_gone_on = Game.day
	_go_down(global_position - place.global_basis.z)

## About once a day he is somewhere ahead, on a ridge, a wall, a rail or a stone. He was there before you looked, he looks at
## you, and he goes when you have seen him for a few seconds or come too near. If you never notice him he tries another place.
func _show_himself(delta: float) -> void:
	var player := _player()
	if player == null: return
	if _glimpse == null:
		if visible or Game.day == _glimpsed or Game.hour < 7.0 + absi(hash(["glimpse", Game.day])) % 8 or Game.hour > 17.0 or Game.weather == "rain": return
		if not Story.holds("saw_cat") or Story.holds("star_found") or Story.holds("he_is_home") or not Story.talk.is_empty(): return
		var story := get_node_or_null("../../Moments")
		if story and (story._busy or story._cat_at != ""): return
		var eye := get_viewport().get_camera_3d(); var here := player.global_position
		if eye == null or Sound.indoors(here): return
		if _spots.is_empty(): _spots = get_node("../Places").get_children().filter(func(spot: Node3D) -> bool: return spot.name.begins_with("glimpse_"))
		var free := _spots.filter(func(spot: Node3D) -> bool:
			var way := spot.global_position - here
			return spot.name != _last_spot and way.length() > 35.0 and way.length() < 90.0 and way.normalized().dot(-eye.global_basis.z) > 0.2 and not seen(spot.global_position - Vector3.UP * 0.7))
		if free.is_empty(): return
		var place: Node3D = free.pick_random()
		appear(place.global_position, here); far_size = 0.014
		_glimpse = place; _last_spot = place.name; _on_wall = true; _seen_for = 0.0; _there_for = 0.0
		return
	_there_for += delta
	look_at_point = player.global_position + Vector3(0, 1.6, 0)
	var metres := player.global_position.distance_to(global_position)
	var in_sight := seen(global_position - Vector3.UP * 0.7)
	if in_sight:
		var middle := -get_viewport().get_camera_3d().global_basis.z
		_seen_for += delta * (1.0 if middle.dot((global_position - player.global_position).normalized()) > 0.9 else 0.3)      # at the edge of the picture he is easily missed
	elif _there_for > 60.0 or metres > 110.0: _glimpse = null; _on_wall = false; visible = false; return
	if _seen_for < 3.5 and metres > 20.0: return
	_glimpsed = Game.day
	var ways := _glimpse.get_children(); _glimpse = null           # a bridge has two ends: he takes the one that is farther from you
	ways.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(player.global_position) > b.global_position.distance_to(player.global_position))
	if global_position.y > Ways.height(global_position.x, global_position.z) + 2.6: _on_wall = false; return leave()      # over the roof
	var off: Vector3 = (ways[0].global_position if ways else global_position * 2.0 - player.global_position) - global_position
	off.y = 0.0
	_go_down(global_position + off.normalized() * 1.6, ways[0].global_position if ways else null)

## Down from where he sits, and off.
func _go_down(to: Vector3, along: Variant = null) -> void:
	_on_wall = false; _leaving = true; _leaving_for = 0.0; look_at_point = null
	jump_to(Vector3(to.x, Ways.height(to.x, to.z), to.z), "stand")
	await get_tree().create_timer(1.2).timeout
	if _leaving: _leaving = false; leave(along)                  # else he is needed somewhere already

func _think(delta: float) -> void:
	if not _glimpse: _visit(delta)
	if _glimpse or not _on_wall: _show_himself(delta)
	if not visible: return
	if at_home and _path.is_empty() and clock > _until and _mood == 0: _live()
	if _path.is_empty(): speed = move_toward(speed, 0.0, delta * 3.0)
	else:
		var way: Vector3 = _path[0] - global_position
		var flat := Vector2(way.x, way.z).length()
		if flat < 0.05:
			_path.remove_at(0)
			if _path.is_empty(): pose = _then
		else:
			speed = move_toward(speed, _pace, delta * 2.5)
			rotation.y = rotate_toward(rotation.y, atan2(-way.x, -way.z), delta * 4.0)
			if absf(angle_difference(rotation.y, atan2(-way.x, -way.z))) < 0.8:
				global_position += way * minf(1.0, speed * delta / flat)
				if _leaving and _low: global_position.y = Ways.height(global_position.x, global_position.z)
	walking = move_toward(walking, 1.0 if speed > 0.1 else 0.0, delta * 4.0)
	stride += speed * delta / lerpf(0.24, 0.42, clampf((speed - WALK) / (TROT - WALK), 0.0, 1.0))
	var eye := get_viewport().get_camera_3d()
	if eye:
		_size = clampf(eye.global_position.distance_to(global_position) * tan(deg_to_rad(eye.fov) * 0.5) * 2.0 * far_size / 0.36, 1.0, 11.0)
		scale = Vector3.ONE * _size
		var skin := $Model/Skeleton3D/Shape as MeshInstance3D
		skin.set_instance_shader_parameter("clear_air", smoothstep(1.0, 6.0, _size) * 0.85)      # a dark shape in the evening haze, with two small lights
		skin.set_instance_shader_parameter("shine", smoothstep(1.0, 6.0, _size) * 1.5)
	if _leaving:
		_leaving_for += delta
		if _leaving_for > 0.8 and not seen(global_position + Vector3(0, 0.2 * _size, 0), 400.0):
			_leaving = false; visible = false; _path = []
			gone.emit()
	elif _glimpse == null: _attention(delta)

## Looks at you. Then finds something better to look at.
func _attention(_delta: float) -> void:
	if clock < _until or pose in ["sleep", "round_star"]: return
	var player := _player()
	var near := player != null and player.global_position.distance_to(global_position) < 40.0
	_mood = (_mood + 1) % 2
	if _mood == 1 and near:
		look_at_point = player.global_position + Vector3(0, 1.6, 0)
		_until = clock + randf_range(2.2, 4.0)
		if randf() < 0.5: slow_blink()
		if randf() < 0.15 and Game.has_flag("he_is_home") and player.global_position.distance_to(global_position) < 5.0: Sound.play("cat_mew", global_position, -12.0)          # he has an opinion, now that this is his house
	else:
		look_at_point = global_transform * Vector3(randf_range(-3, 3), randf_range(-0.3, 0.8), -2.0) if randf() < 0.7 else null
		_until = clock + randf_range(5.0, 11.0)

func _live() -> void:
	pose = ["sit", "loaf", "groom", "sleep", "sit"].pick_random()

func _motion(delta: float) -> void:
	if _slow_blink >= 0.0:
		_slow_blink += delta
		add[EYES] = -now[EYES] * Vector3(1, 0.6, 0) * smoothstep(0.0, 0.5, _slow_blink) * (1.0 - smoothstep(1.0, 1.7, _slow_blink))
		if _slow_blink > 1.7: _slow_blink = -1.0
	var flick := maxf(0.0, sin(clock * 0.9)) ** 12.0                     # now and then the end of the tail has an opinion
	add[CURL].y += sin(clock * 9.0) * 7.0 * flick
	if pose == "groom":
		var lick := sin(clock * 13.0)
		add[HEAD].x += lick * 7.0
		add[HAND_R].y += lick * 0.004
	if walking > 0.0:
		var trot := clampf((speed - WALK) / (TROT - WALK), 0.0, 1.0)
		var long := lerpf(0.14, 0.23, trot); var high := lerpf(0.03, 0.05, trot)
		for i in 4:                                                       # left hind, left front, right hind, right front
			var t: float = stride + [0.0, lerpf(0.25, 0.5, trot), 0.5, lerpf(0.75, 1.0, trot)][i]
			var foot := Puppet.step(t, long, high, lerpf(0.62, 0.52, trot)) * walking
			add[[FOOT_L, HAND_L, FOOT_R, HAND_R][i]] += foot
			var tip := -foot.y / high * 38.0
			if i % 2: add[TURN_L if i == 1 else TURN_R].x += tip
			elif i == 0: add[TOES].x += tip
			else: add[TOES].y += tip
		add[HIP_AT].y += sin(stride * TAU * 2.0) * 0.004 * walking
		add[HIPS] += Vector3(sin(stride * TAU * 2.0) * 1.0, sin(stride * TAU) * 4.0, 0) * walking
		add[SPINE].y -= sin(stride * TAU) * 7.0 * walking
		add[HEAD].x += (sin(stride * TAU * 2.0) * 1.5 - 4.0) * walking
		add[TAIL].x -= 34.0 * walking                                     # carried high
		add[CURL].x -= 6.0 * walking
