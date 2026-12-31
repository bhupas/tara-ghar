class_name Fishing extends Node3D
## Fishing with Gopal's old rod, wherever the water is deep enough: stand or sit still, look at the water, cast. What the fish does is in scripts/village/angling.gd,
## the words are in data/talk.json ("fish"). While the line is out you may look about and talk; only while a fish pulls do your feet stand still.

signal kept(home: bool)                 ## what you do with it: take it along or let it go

const PIECES := 8                       ## of the bamboo rod; it bends between them
const LONG := 2.5
const FAR := 13.0                       ## metres you can throw
const MODELS := "res://art/models/village/%s.glb"

@onready var player: Player = $"../Player"
@onready var ui: UI = $"../UI"
@onready var float_: Node3D = $Float
@onready var hook: Node3D = $Hook

var line: Angling                       ## null while the rod rests
var landed := false                     ## it hangs in front of you
var _in_water := false
var _spot: Variant = null               ## the water you look at
var _body := Vector3.ZERO               ## where you stood when you cast
var _heading := 0.0                     ## from you to the float
var _side := 0.0                        ## how far the fish has pulled aside, radians
var _still := 0.0
var _shown := 0.0                       ## 0: the rod is put away, 1: in front of you
var _yaw := 0.0
var _pitch := 0.5
var _bend := 0.0
var _whip := 0.0
var _dip := 0.0                         ## how deep the float is, metres
var _rise := [Vector3.INF, 0.0]         ## where a fish came up, and seconds until the next one does
var _turn := 0                          ## every cast has a number: what still waits for an old one stops
var _next := 0.0

func _ready() -> void:
	$Water.used.connect(cast)
	for i in 5: $Rings.add_child($Rings/Ring.duplicate())
	for i in PIECES * 2: $Rod.multimesh.set_instance_color(i, Color(0.36, 0.25, 0.085).darkened(0.1 * (i % 2)) if i < PIECES else Color(0.17, 0.10, 0.04))
	Game.loaded.connect(func() -> void: _away(); if Game.has_flag("fish_on_stone"): passenger())

# ---- where

func _process(delta: float) -> void:
	_next -= delta
	if _next <= 0.0: _next = 0.1; _look_out()
	if _spot != null and $Water.enabled: $Water.global_position = player.camera.global_transform * Vector3(0, 0, -1.7)
	if line and _in_water and not landed and ui.mode in ["play", "game"]: _fish(delta)
	if _shown > 0.01 or _spot != null or line: _draw(delta)
	elif $Rod.visible: $Rod.visible = false; $Line.visible = false; float_.visible = false

## Ten times a second: may you cast here?
func _look_out() -> void:
	_spot = null
	if not Game.has_flag("has_rod") or player.bike or ui.mode != "play" or line: $Water.enabled = false; _still = 0.0; return
	var rests := player.seat != null or player.velocity.length_squared() < 0.3
	_still = _still + 0.1 if rests and player.aim in [null, $Water] else 0.0
	if _still > 0.3: _spot = water(player.camera.global_position, -player.camera.global_basis.z)
	if _spot != null:
		var sees := PhysicsRayQueryParameters3D.create(player.camera.global_position, _spot, 1, [player.get_rid()])
		if get_world_3d().direct_space_state.intersect_ray(sees): _spot = null
	$Water.enabled = _spot != null; $Water.prompt = Story.fish.cast
	if _spot != null: _rising(_spot)

## The surface you look at, if it is deep enough and near enough; over the edge of your reach the line falls as far out as it goes.
static func water(from: Vector3, look: Vector3) -> Variant:
	for i in range(5, int(FAR * 2.0)):
		var p := from + look * i * 0.5; var deep := Ground.water_depth(p.x, p.z); var top := Ground.height(p.x, p.z) + deep
		if p.y <= top: return Vector3(p.x, top, p.z) if deep > 0.4 and Vector2(p.x - from.x, p.z - from.z).length() > 2.2 else null
	var out := from + Vector3(look.x, 0.0, look.z).normalized() * (FAR - 2.0); var depth := Ground.water_depth(out.x, out.z)
	out.y = Ground.height(out.x, out.z) + depth
	return out if depth > 0.4 and from.y - out.y < 6.0 and look.y < 0.15 else null

static func kind_of(at: Vector3) -> String:
	for still: String in ["pond", "lake"]:
		var w: Array = Ground.world[still]
		if Vector2((at.x - w[0]) / w[3], (at.z - w[2]) / w[4]).length() < 1.2: return still
	return "river"

## Now and then a fish comes up near where you look. Whoever casts there does not wait long.
func _rising(near: Vector3) -> void:
	_rise[1] -= 0.1
	if _rise[1] > 0.0: return
	_rise[1] = randf_range(2.5, 6.0)
	var at := near + Vector3(randf_range(-3.5, 3.5), 0.0, randf_range(-3.5, 3.5)); var deep := Ground.water_depth(at.x, at.z)
	if deep < 0.4: return
	at.y = Ground.height(at.x, at.z) + deep; _rise[0] = at; _ring(at, 1.5); Sound.play("nibble", at, 3.0)

# ---- casting and waiting

func cast() -> void:
	if _spot == null or line: return
	var to: Vector3 = _spot; var place := kind_of(to)
	line = Angling.new(place, Game.hour); line.is_a(_story_fish(place))
	_turn += 1; var turn := _turn; _body = player.global_position; _heading = atan2(player.global_position.x - to.x, player.global_position.z - to.z); _side = 0.0; _in_water = false; $Water.enabled = false
	var throw := create_tween(); throw.tween_property(self, "_whip", 0.75, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	throw.tween_callback(func() -> void: Sound.play("cast")); throw.tween_property(self, "_whip", -0.35, 0.16); throw.tween_property(self, "_whip", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.42, false).timeout
	if turn != _turn: return
	var from := _tip(); var fly := create_tween()
	fly.tween_method(func(t: float) -> void: float_.global_position = from.lerp(to, t) + Vector3.UP * 5.6 * t * (1.0 - t), 0.0, 1.0, 0.75)
	await fly.finished
	if turn != _turn: return
	Sound.play("plop", to); _ring(to, 1.2); _dip = 0.09; _in_water = true
	line.far = Vector2(to.x - _body.x, to.z - _body.z).length()
	if to.distance_to(_rise[0]) < 2.4: line.hurry()
	_rise[0] = Vector3.INF; _hint(Story.fish.wait)

## The story knows sometimes what must be on the hook.
func _story_fish(place: String) -> String:
	if place != "river": return ""
	if not Game.has_flag("passenger_fed"): return "asala"
	if Story.holds("ask:ball") and not Game.has_flag("found_ball") and _body.z > 120.0 and _body.z < 420.0: return "ball"
	return "slipper" if not Game.has_flag("found_slipper") and randf() < 0.25 else ""

func _input(event: InputEvent) -> void:
	if line == null or not _in_water or ui.mode not in ["play", "game"]: return
	if landed:
		if event.is_action_pressed("use"): kept.emit(line.kind != "sahar"); get_viewport().set_input_as_handled()
		elif event.is_action_pressed("jump"): kept.emit(false); get_viewport().set_input_as_handled()
	elif event.is_action_pressed("use") and (player.aim == null or line.state != Angling.WAIT):
		get_viewport().set_input_as_handled()
		if line.state == Angling.PULL: return
		match line.strike():
			"hooked": ui.mode = "game"; _dip = 0.12; Sound.play("fish_splash", float_.global_position); _ring(float_.global_position, 2.2); _say("hooked"); _hint(Story.fish.pull)
			"early": Sound.play("plop", float_.global_position); _dip = -0.05; _say("early")
			"in": _away()

func _shake(weak: float, strong: float, long: float) -> void:
	if Settings.values.vibration: Input.start_joy_vibration(0, weak, strong, long)
	Touch.buzz(int(long * 1000.0), maxf(weak, strong))

func _fish(delta: float) -> void:
	var at := float_.global_position
	if line.state != Angling.PULL and (player.bike or player.global_position.distance_to(_body) > 2.5): return _away()
	match line.step(delta, Input.is_action_pressed("use")):
		"nibble": _dip = 0.055; Sound.play("nibble", at, 6.0); _ring(at, 0.5); _say("nibble")
		"bite": Sound.play("bite", at, 3.0); _ring(at, 1.4); _hint(Story.fish.bite); _shake(0.5, 0.2, 0.25)
		"away": _say("away"); _hint(Story.fish.wait)
		"runs": Sound.play("fish_splash", at); Sound.play("rod_creak"); _ring(at, 1.8); _shake(0.3, 0.6, 0.5)
		"off": Sound.play("fish_splash", at); _ring(at, 2.0); _say("off"); ui.mode = "play"; _away()
		"landed": _land()
	if line == null or landed: return
	if line.state == Angling.PULL:
		_side = clampf(_side + sin(Time.get_ticks_msec() * 0.0011 + _turn) * delta * (0.55 if line.runs else 0.15), -0.55, 0.55)
		var to := _at(line.far, _side)
		if Ground.water_depth(to.x, to.z) < 0.15:            # the bank: nearer it cannot come
			if Ground.water_depth(_at(line.far, 0.0).x, _at(line.far, 0.0).z) > 0.15: _side *= 0.9; to = _at(line.far, _side)
			else: line.far = Angling.NEAR; to = at
		float_.global_position = at.lerp(to, 1.0 - exp(-6.0 * delta))
		if line.runs and randf() < delta * 2.2: _ring(at, randf_range(0.7, 1.3))
	var deep := 0.16 if line.state == Angling.BITE else 0.05 if line.state == Angling.PULL else 0.0
	_dip = lerpf(_dip, deep, 1.0 - exp(-(14.0 if line.state == Angling.BITE else 5.0) * delta))
	float_.global_position.y = Ground.height(at.x, at.z) + Ground.water_depth(at.x, at.z) - _dip + sin(Time.get_ticks_msec() * 0.0021) * 0.008

func _at(far: float, side: float) -> Vector3: return _body - Vector3(sin(_heading + side), 0.0, cos(_heading + side)) * far

# ---- what came out

func _land() -> void:
	landed = true; ui.mode = "game"
	var from := float_.global_position; var turn := _turn; var kind := line.kind; var alive: bool = kind in ["asala", "katle", "sidra", "sahar"]
	Sound.play("fish_splash", from, 2.0); _ring(from, 1.5)
	var one: Node3D = load(MODELS % (kind if not alive else "fish_" + kind)).instantiate(); hook.add_child(one); one.scale = Vector3.ONE * (line.cm / 100.0 if alive else 1.0)
	var up := create_tween(); up.tween_method(func(t: float) -> void: hook.global_position = from.lerp(_before_you(), t) + Vector3.UP * 0.8 * t * (1.0 - t), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	var best: bool = alive and line.cm > Game.flags.get("best_" + kind, 0.0)
	if best: Game.set_flag("best_" + kind, line.cm)
	$Words/Title.text = Story.fish.found[kind] if not alive else "%s, %d cm%s" % [Story.fish.names[kind], roundi(line.cm), "   " + Story.fish.best if best else ""]
	_hint(Story.fish.goes_back if kind == "sahar" else Story.fish.keep if alive else Story.fish.take); _say("landed_" + kind)
	await up.finished
	var home: bool = await kept
	if turn != _turn: return
	$Words/Title.text = ""
	if home or not alive: Game.give(kind, 1); Sound.play("basket"); if not alive: Game.set_flag("found_" + kind)
	else:
		var to := _at(maxf(3.0, line.far), 0.0); to = Vector3(from.x, from.y - 0.1, from.z) if Ground.water_depth(to.x, to.z) < 0.2 else Vector3(to.x, from.y - 0.1, to.z)
		var start := hook.global_position; var down := create_tween(); down.tween_method(func(t: float) -> void: hook.global_position = start.lerp(to, t) + Vector3.UP * 1.6 * t * (1.0 - t); hook.rotation.x = -2.2 * t, 0.0, 1.0, 0.7)
		await down.finished
		Sound.play("fish_splash", to); _ring(to, 2.0); Game.set_flag("fish_let_go", Game.flags.get("fish_let_go", 0) + 1)
	ui.mode = "play"; _away()

func _before_you() -> Vector3:
	return player.camera.global_position + Basis(Vector3.UP, player.yaw) * Vector3(0.0, 0.0052 * line.cm - 0.045, -0.36 - 0.0098 * line.cm)

func _away() -> void:
	_turn += 1
	if line and _in_water and not landed: Sound.play("plop", float_.global_position)
	if ui.mode == "game" and line: ui.mode = "play"
	line = null; landed = false; _in_water = false; _dip = 0.0; $Words/Title.text = ""; $Words/Keys.text = ""; hook.rotation = Vector3.ZERO
	for one in hook.get_children(): if one != $Hook/Light: one.queue_free()

# ---- the first fish is not yours

## It lies on the flat stone. While somebody looks, nobody comes.
func passenger() -> void:
	var stone: Vector3 = $"../Village".find_child("passenger_stone", true, false).global_position; var alone := 0.0
	while alone < 3.0:
		await get_tree().create_timer(0.25, false).timeout
		if not Game.has_flag("fish_on_stone"): return
		var to := stone - player.camera.global_position
		alone = alone + 0.25 if to.normalized().dot(-player.camera.global_basis.z) < 0.35 or to.length() > 40.0 else 0.0
	Game.set_flag("fish_on_stone", false); Game.set_flag("fish_taken"); Sound.purr(4.0); _say("paid")

# ---- how it looks

func _tip() -> Vector3:
	var t: Transform3D = $Rod.multimesh.get_instance_transform(PIECES - 1); return t * Vector3(0, 0.5, 0)

func _draw(delta: float) -> void:
	var out := line != null; var pull := out and line.state == Angling.PULL; var hard := pull and Input.is_action_pressed("use")
	_shown = move_toward(_shown, 1.0 if out or _spot != null else 0.0, delta * 2.6)
	var yaw := player.yaw; var pitch := player.pitch * 0.5 + 0.42; var bend := 0.10
	if landed: pitch = 1.2; bend = 0.5
	elif pull: yaw = _heading + _side * 0.6; pitch = 0.95 if hard else 0.5; bend = 0.35 + (0.75 if hard else 0.1) + 0.7 * line.strain + (0.25 if line.runs else 0.0)
	elif out and _in_water: yaw = _heading; pitch = 0.36; bend = 0.12 + _dip * 2.0
	var ease := 1.0 - exp(-8.0 * delta)
	_yaw = lerp_angle(_yaw, yaw, ease if $Rod.visible else 1.0); _pitch = lerpf(_pitch, pitch, ease if $Rod.visible else 1.0); _bend = lerpf(_bend, bend, 1.0 - exp(-11.0 * delta))
	var p := player.camera.global_position + Basis(Vector3.UP, _yaw) * Vector3(0.36, -0.52 - 0.9 * (1.0 - smoothstep(0.0, 1.0, _shown)), -0.30)
	var many: MultiMesh = $Rod.multimesh; var each := LONG / PIECES
	for i in PIECES:
		var f := (i + 0.5) / PIECES; var way := Basis.from_euler(Vector3(_pitch + _whip - _bend * f * f * 1.6 + (sin(Time.get_ticks_msec() * 0.03) * 0.012 * f if pull else 0.0), _yaw - (_side * 0.25 * f if pull else 0.0), 0.0))
		var thick := lerpf(0.0112, 0.0026, f); var along := -way.z
		many.set_instance_transform(i, Transform3D(Basis(way.x * thick, along * each, way.y * -thick), p + along * each * 0.5))
		many.set_instance_transform(PIECES + i, Transform3D(Basis(way.x * thick * 1.22, along * 0.012, way.y * -thick * 1.22), p + along * 0.006))
		p += along * each
	$Rod.visible = true
	var end := hook.global_position + Vector3.UP * 0.005 if landed else float_.to_global(Vector3.UP * 0.08) if out and (_in_water or _whip < 0.0) else p + Vector3.DOWN * 0.7
	if not landed and not (out and (_in_water or _whip < 0.0)): float_.global_position = end - Vector3.UP * 0.07
	float_.visible = not landed and _shown > 0.3; float_.scale = Vector3.ONE * clampf(p.distance_to(end) * 0.36, 1.0, 3.2)        # far away a cork would be one dot
	$Hook/Light.visible = landed
	if landed: hook.rotation.y = player.yaw + PI / 2.0 + 0.55 * sin(Time.get_ticks_msec() * 0.0013); $Hook/Light.global_position = player.camera.global_position + Basis(Vector3.UP, player.yaw) * Vector3(-0.35, 0.25, 0.1)
	_thread(p, end, 0.0 if pull or landed else 0.10 if _in_water else 0.0, line.strain if pull else 0.0)

func _thread(from: Vector3, to: Vector3, slack: float, strain: float) -> void:
	var mesh: ImmediateMesh = $Line.mesh; var paint := Color(0.86, 0.86, 0.80).lerp(Color(0.95, 0.16, 0.08), strain * strain); var sag := from.distance_to(to) * slack
	mesh.clear_surfaces(); mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in 15: var t := i / 14.0; mesh.surface_set_normal(Vector3.UP); mesh.surface_set_color(paint); mesh.surface_add_vertex(from.lerp(to, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	mesh.surface_end(); $Line.visible = true

func _ring(at: Vector3, size: float) -> void:
	var ring: MeshInstance3D = $Rings.get_child(0); $Rings.move_child(ring, -1)
	ring.global_position = at + Vector3.UP * 0.02; ring.scale = Vector3.ONE * size * 1.5
	create_tween().tween_method(func(age: float) -> void: ring.set_instance_shader_parameter("age", age), 0.0, 1.0, 1.9)

func _hint(words: String) -> void:
	$Words/Keys.text = words

## Gopal says something about it if he sits near.
func _say(what: String) -> void:
	if what in Story.fish and Mind.where("gopal") == "river_bench" and Vector2(player.global_position.x + 31.0, player.global_position.z - 560.0).length() < 14.0: ui.call_out("gopal", Story.fish[what].pick_random())
