class_name Paraglider extends Node3D
## The wing on Flying hill: take it, run down the slope, and you hang under it. How it flies is in scripts/village/flying.gd,
## the words are in data/talk.json ("wing"). It opens with the story's kites. Where brown birds circle, warm air goes up.

enum {RESTS, RUNS, FLIES, LIES}
const BEHIND := 6.6                     ## metres from you to the cloth when it lies on the ground
const ALONE := 60.0                     ## metres: so far away nobody sees it go home

@onready var cloth: MeshInstance3D = $Wing/Cloth
@onready var lines: MeshInstance3D = $Wing/Lines_noshadow
@onready var thing: Interactable = $wing_fly
@onready var words: Dictionary = Story._read("talk").wing

var state := RESTS
var air: Flying
var player: Player
var ui: UI
var _lies: Transform3D                  ## how the cloth lies in the grass
var _full := 0.0                        ## 0 it lies there, 1 it stands over you
var _t := 0.0
var _looked := 9.0                      ## seconds since you last turned your head yourself
var _tops := PackedFloat32Array()       ## how high trees, stones and buildings reach, one number for each 8 m

func _ready() -> void:
	thing.used.connect(_use); $Look.timeout.connect(_weather); Story.step_changed.connect(func(_step: Dictionary) -> void: _open())
	Game.loaded.connect(func() -> void: _home(); _open(); _catch())
	var birds := $Warm.find_children("Cheel", "MeshInstance3D", true, false)
	for i in birds.size():
		birds[i].set_instance_shader_parameter("phase", i * TAU / 3.0 + i / 3 * 1.3); birds[i].custom_aabb = AABB(Vector3(-32, -8, -32), Vector3(64, 16, 64)); birds[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_home(); _open(); _weather(); set_process(false)

## From the step of the kites on.
func _open() -> void:
	var from := Story.steps.find_custom(func(step: Dictionary) -> bool: return step.id == "kites")
	thing.enabled = Story.steps.find(Story.step) >= from; $Wing.visible = thing.enabled
	if thing.enabled and _tops.is_empty(): _measure()
	if state == RESTS: thing.prompt = words.take if Game.has_flag("wing_read") else words.read

func _sun() -> float: return smoothstep(7.5, 9.5, Game.hour) * smoothstep(18.0, 16.5, Game.hour) * (1.0 if Game.weather == "clear" else 0.4 if Game.weather == "overcast" else 0.0)

func _weather() -> void: $Warm.visible = _sun() > 0.3

func _use() -> void:
	if state == LIES: Sound.play("cloth"); _home()
	elif not Game.has_flag("wing_read"): Story.run(["flag:wing_read", "say:wing"]); _open()
	else: _take()

func _take() -> void:
	player = get_tree().get_first_node_in_group("player"); ui = player.get_node("../UI")
	air = Flying.new(); air.start(player.global_position, player.yaw); air.tops = _top; air.sun = _sun()
	for one: Node3D in $Warm.get_children(): air.warm.append(Vector2(one.global_position.x, one.global_position.z))
	state = RUNS; _t = 0.0; _looked = 9.0; ui.mode = "game"; thing.enabled = false; Sound.play("cloth")
	player.set_physics_process(false); player.get_node("Shape").disabled = true; set_process(true)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.relative.length() > 2.0: _looked = 0.0

func _process(delta: float) -> void:
	delta = minf(delta, 0.05); _t += delta; _looked += delta
	if state == LIES:
		_full = move_toward(_full, 0.0, delta / 1.8); _show()
		if player.global_position.distance_to(_lies.origin) > ALONE: _home()
		return
	if ui.mode == "play" and Story.talk.is_empty(): ui.mode = "game"
	var yours := ui.mode == "game"; var turn := Input.get_axis("left", "right") if yours else 0.0; var push := Input.get_axis("back", "forward") if yours else 0.0; var was := air.yaw
	if state == RUNS and _full < 1.0: _rise(delta)
	else:
		match air.step(delta, turn, push):
			"up": state = FLIES; _t = 0.0; Sound.play("kite_wind")
			"down": return _land()
	if state == RUNS and yours and Input.is_action_just_pressed("use") and _t > 0.5: return _put_down()
	player.yaw += angle_difference(was, air.yaw); _look(delta); _carry(); _show()
	Sound.loop("ride_wind", state == FLIES, null, 0.6 + 0.03 * air.speed)
	$Words/Keys.text = "" if not yours else _keys(words.run) if state == RUNS else _keys(words.fly) if _t < 14.0 else ""

func _keys(text: String) -> String:
	var keys: Array = words.keys[ui._key("use")]; return text.replace("{use}", ui._key("use")).replace("{run}", keys[0]).replace("{turn}", keys[1]).replace("{back}", keys[2])

## You step in front of it, and it comes up behind you.
func _rise(delta: float) -> void:
	_full = minf(_full + delta / 2.0, 1.0); var soft := 1.0 - exp(-3.0 * delta)
	air.yaw = lerp_angle(air.yaw, $Rest.global_rotation.y, soft); player.yaw = lerp_angle(player.yaw, air.yaw, soft * 0.6)
	var to: Vector3 = $Rest.global_position - $Rest.global_basis.z * BEHIND; air.at = Ground.on(lerpf(air.at.x, to.x, soft), lerpf(air.at.z, to.z, soft))

## Your eyes go where you fly, unless you look somewhere else.
func _look(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick and ui.mode == "game": _looked = 0.0; player._turn(stick * stick.length() * delta * 2.6)
	if Touch.looking: _looked = 0.0
	var soft := 1.0 - exp(-1.2 * delta * smoothstep(3.0, 5.0, _looked))
	player.yaw = lerp_angle(player.yaw, air.yaw, soft); player.pitch = lerpf(player.pitch, -0.16 if state == FLIES else -0.05, soft)

func _eyes() -> Vector3:
	var step := absf(sin(_t * 8.5)) * 0.05 * air.speed / Flying.RUN if state == RUNS else 0.0
	return air.at + Vector3.UP * (Player.EYES + step)

func _carry() -> void:
	player.global_position = air.at; player.reset_physics_interpolation(); player._eye = _eyes().y
	player.rig.global_transform = Transform3D(Basis.from_euler(Vector3(player.pitch, player.yaw, -air.bank * 0.10 * cos(player.yaw - air.yaw))), _eyes())

## Where the cloth is: flat in the grass, up in an arc from behind, or over you, leaning into the curve.
func _show() -> void:
	var up := smoothstep(0.0, 1.0, _full)
	if air: $Wing.global_transform = Transform3D(Basis.from_euler(Vector3(PI * 0.53 * (1.0 - smoothstep(0.25, 1.0, up)) + 0.012 * (air.speed - Flying.CALM) * up, air.yaw, -air.bank * 0.38)), _eyes())
	if up < 0.25 or air == null: $Wing.global_transform = _lies.interpolate_with($Wing.global_transform, up * 4.0) if air else _lies
	lines.visible = up > 0.12; cloth.set_instance_shader_parameter("full", up)

func _flat(at: Vector3, facing: float) -> Transform3D:
	var n := (Ground.on(at.x + 3, at.z) - Ground.on(at.x - 3, at.z)).cross(Ground.on(at.x, at.z + 4) - Ground.on(at.x, at.z - 4)).normalized() * -1.0; var side := Basis(Vector3.UP, facing).x
	var flat := Basis(side, n, side.cross(n)).orthonormalized().scaled_local(Vector3(1.0, 0.10, 1.0)); return Transform3D(flat, at - flat * Vector3(0.0, 3.4, 0.4))

func _land() -> void:
	var behind := air.at - air.way() * BEHIND; var crop := Ground.kind(behind.x, behind.z).r * (0.5 if Game.flags.get("season") == "dashain" else 0.15)          # it lies on the ears of the rice
	_lies = _flat(Ground.on(behind.x, behind.z) + Vector3.UP * crop, air.yaw); state = LIES; Sound.play("cloth"); Sound.loop("ride_wind", false)
	_free(air.way() * air.speed); thing.global_position = Ground.on(behind.x, behind.z) + Vector3.UP * 0.4; thing.global_rotation.y = air.yaw; thing.prompt = words.back; thing.enabled = true

func _put_down() -> void: _land()

## You have your legs back.
func _free(go: Vector3) -> void:
	$Words/Keys.text = ""; player.set_physics_process(true); player.get_node("Shape").disabled = false; player.velocity = go; player.global_position = air.at + Vector3.UP * 0.02; player.reset_physics_interpolation()
	if ui.mode == "game": ui.mode = "play"

## In the grass on the hill, as if it had never been away.
func _home() -> void:
	if state in [RUNS, FLIES]: _free(Vector3.ZERO); Sound.loop("ride_wind", false)
	state = RESTS; air = null; _full = 0.0; _lies = _flat($Rest.global_position, $Rest.global_rotation.y); _show(); set_process(false)
	thing.global_transform = $Rest.global_transform.translated(Vector3.UP * 0.4); _open()

## Who saved in the air wakes up on the ground.
func _catch() -> void:
	for i in 3: await get_tree().physics_frame
	var you: Player = get_tree().get_first_node_in_group("player")
	if you == null or you.seat or you.bike or you.global_position.y - Ground.height(you.global_position.x, you.global_position.z) < 4.0 or you.test_move(you.global_transform, Vector3.DOWN * 4.0): return
	you.put(Flying.new().nearest(you.global_position) + Vector3.UP * 0.1, you.yaw)

# ---- how high things are

## A thousandth of a second in each frame, long before you fly.
func _measure() -> void:
	_tops.resize(256 * 256); var began := Time.get_ticks_usec()
	for kind: Node in [$"../Trees", $"../Stones"]:
		for square: Array in kind._groups[0].values():
			if Time.get_ticks_usec() - began > 1000: await get_tree().process_frame; began = Time.get_ticks_usec()
			for group: Array in square:
				var high: float = kind._shapes[0][group[0]].get_aabb().end.y
				for n in range(group[1] * 16, (group[1] + group[2]) * 16, 16): _mark(kind._rows[n + 3], kind._rows[n + 11], kind._rows[n + 7] + high * kind._rows[n + 13])
	for place: String in ["Village", "Farm", "House"]: for part: MeshInstance3D in get_node("../../" + place).find_children("Far*", "MeshInstance3D", true, false):
		var box := part.global_transform * part.get_aabb()
		for z in range(int(box.position.z), int(box.end.z) + 8, 8): for x in range(int(box.position.x), int(box.end.x) + 8, 8): _mark(x, z, box.end.y)

func _mark(x: float, z: float, high: float) -> void:
	var i := clampi(roundi(z / 8.0) + 128, 0, 255) * 256 + clampi(roundi(x / 8.0) + 128, 0, 255); _tops[i] = maxf(_tops[i], high)

func _top(x: float, z: float) -> float:
	var i := clampi(floori(z / 8.0) + 128, 0, 254) * 256 + clampi(floori(x / 8.0) + 128, 0, 254); return maxf(maxf(_tops[i], _tops[i + 1]), maxf(_tops[i + 256], _tops[i + 257]))
