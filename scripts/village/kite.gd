class_name KiteHill extends Node3D
## Flying a kite on Kite hill: take it from the bench, stand where you like, let it go. How it flies is in scripts/village/kiting.gd,
## the words are in data/talk.json ("kite"). At Dashain the kites of the village stand in the sky too.

enum {RESTS, HAND, SKY, GRASS}
const AHEAD := Vector3(0.93, 0.0, 0.37)         ## where the wind goes: over the valley, as the grass bends
const ROOM := 45.0                              ## metres from the bench; further away the kite does not go with you

@onready var paper: PaperKite = $Paper
@onready var thing: Interactable = $kite_fly
@onready var words: Dictionary = Story._read("talk").kite

var state := RESTS
var air: Kiting
var wind := 0.0
var player: Player
var ui: UI
var _bench: Transform3D
var _t := 0.0
var _looked := 9.0                              ## seconds since you last turned your head yourself
var _wide := 70.0
var _spin := 0.0

func _ready() -> void:
	_bench = paper.global_transform; thing.prompt = words.take
	thing.used.connect(func() -> void: if state == HAND: _put_back() else: _take())
	Game.loaded.connect(func() -> void: _put_back(); _season())
	Game.flag_set.connect(func(flag: String, _v: Variant) -> void: if flag == "season": _season())
	_season(); set_process(false)

func _season() -> void: $Village_kites.visible = Season.now() == "dashain"

func _take() -> void:
	player = get_tree().get_first_node_in_group("player"); ui = player.get_node("../UI")
	state = HAND; thing.prompt = words.back; Sound.play("paper"); set_process(true)

func _put_back() -> void:
	if state == SKY: _land(); Sound.loop("kite_flutter", false, paper)
	state = RESTS; thing.prompt = words.take; paper.global_transform = _bench; paper.set_instance_shader_parameter("flutter", 0.0)
	$Spool.visible = false; $String.visible = false; $Words/Keys.text = ""; $Words/Title.text = ""; set_process(false)

func _input(event: InputEvent) -> void:
	if state == RESTS: return
	if event is InputEventMouseMotion and event.relative.length() > 2.0: _looked = 0.0
	if state == HAND and ui.mode == "play" and event.is_action_pressed("use") and player.aim == null and player.seat == null and player.is_on_floor():
		get_viewport().set_input_as_handled(); _let_go()

func _let_go() -> void:
	state = SKY; air = Kiting.new(); ui.mode = "game"; _looked = 9.0; _t = 1.5; _wide = player.camera.fov          # with the wind just coming
	Sound.play("cast"); Sound.play("paper")

func _process(delta: float) -> void:
	_t += delta; _looked += delta; wind = Kiting.gust(_t); Sound.loop("kite_flutter", state == SKY, paper, 0.8 + wind * 0.4)
	match state:
		HAND:
			if player.bike or player.global_position.distance_to(global_position) > ROOM: return _put_back()
			_hold(delta)
			_hint(words.ready if ui.mode == "play" and player.aim == null else "")
		SKY: _fly(delta)
		GRASS: _draw(delta)

func _fly(delta: float) -> void:
	if ui.mode == "play" and Story.talk.is_empty(): ui.mode = "game"
	var yours := ui.mode == "game"; var let_out := yours and Input.is_action_pressed("use"); var wind_in := yours and Input.is_action_pressed("back")
	sky(wind)
	if yours and Input.is_action_just_pressed("jump"): air.pull(); Sound.play("paper", null, -8.0); _spin -= 1.2
	var was := air.out
	match air.step(delta, wind, let_out, wind_in):
		"stands": _stands()
		"home": _land(); state = HAND; ui.mode = "play"; Sound.play("paper"); return
		"fell": _fell(); return
	_spin += (air.out - was) * 9.0
	_look(delta); _draw(delta)
	if yours: _hint("%d m      " % air.out + (words.wind_in if air.stood else words.lull if wind < 0.4 else words.fly))
	else: _hint("")

## Your eyes follow it, unless you look somewhere else.
func _look(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick and ui.mode == "game": _looked = 0.0; player._turn(stick * stick.length() * delta * 2.6)
	var to := paper.global_position - player.camera.global_position; var soft := 1.0 - exp(-1.5 * delta * smoothstep(1.2, 2.5, _looked))
	player.yaw = lerp_angle(player.yaw, atan2(-to.x, -to.z), soft); player.pitch = lerpf(player.pitch, asin(to.normalized().y) - 0.26, soft)
	player.camera.fov = lerpf(player.camera.fov, _wide - 12.0 * smoothstep(10.0, 60.0, air.out), 1.0 - exp(-2.0 * delta))

func _stands() -> void:
	Sound.play("star_chime"); $Words/Title.text = words.stands
	await get_tree().create_timer(3.5, false).timeout
	$Words/Title.text = ""
	if state != SKY or Game.has_flag("kite_flown"): return
	ui.mode = "play"; Story.run(["flag:kite_flown", "lamp:102", "say:kite_flown"])

## It lies in the grass for a moment, and then you have it back.
func _fell() -> void:
	state = GRASS; Sound.play("page", paper.global_position); _hint(""); $Words/Title.text = words.fell.pick_random()
	var on := Ground.on(paper.global_position.x, paper.global_position.z); var lie := Basis.looking_at(-Ground.normal(on.x, on.z), AHEAD) * Basis(Vector3.BACK, 0.7)
	var from := paper.global_transform; var to := Transform3D(lie.scaled(Vector3.ONE * from.basis.x.length()), on + Vector3.UP * 0.25)
	create_tween().tween_method(func(k: float) -> void: paper.global_transform = from.interpolate_with(to, k), 0.0, 1.0, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await get_tree().create_timer(2.6, false).timeout
	if state != GRASS: return
	_land(); state = HAND; ui.mode = "play"; Sound.play("paper")

func _land() -> void:
	sky(-1.0); player.camera.fov = _wide; $Words/Title.text = ""
	if ui.mode == "game": ui.mode = "play"

## The grass shows the gusts. -1: the wind is the weather's again.
func sky(gust: float) -> void: $"../Sky".gust = lerpf(0.5, 2.6, gust) if gust >= 0.0 else 1.0

# ---- how it looks

func _hold(delta: float) -> void:
	var at := _before_you(Vector3(0.42, -0.30, -0.95)); var face := player.camera.global_basis * Basis.from_euler(Vector3(-0.35, -0.45, 0.30 + 0.05 * sin(_t * 2.1)))
	paper.global_transform = paper.global_transform.interpolate_with(Transform3D(face.scaled(Vector3.ONE * 0.75), at), 1.0 - exp(-14.0 * delta))
	paper.set_instance_shader_parameter("flutter", 0.6); $String.visible = false; $Spool.visible = false

func _before_you(by: Vector3) -> Vector3:
	var narrow := tan(deg_to_rad(player.camera.fov) * 0.5) / 0.70; return player.camera.global_transform * (by * Vector3(narrow, narrow, 1.0))

func _draw(delta: float) -> void:
	var hand := _before_you(Vector3(0.29, -0.35, -0.62))
	if state == SKY:
		var to := hand + air.at(AHEAD.normalized()); var way := (hand - to).normalized(); var before := paper.global_position
		var size := lerpf(0.9, 7.0, smoothstep(2.0, 62.0, air.out))          # as far away as that a true one would be a dot
		var lean := clampf((to - before).dot(way.cross(Vector3.UP).normalized()) / maxf(delta, 0.004) / air.out * 3.0, -0.9, 0.9) + 0.10 * sin(_t * 3.1) * sin(_t * 0.9)
		var face := Basis.looking_at(-way, Vector3.UP) * Basis(Vector3.BACK, lean) * Basis(Vector3.RIGHT, 0.25)
		paper.global_transform = Transform3D(Basis(paper.global_basis.orthonormalized().get_rotation_quaternion().slerp(face.get_rotation_quaternion(), 1.0 - exp(-8.0 * delta))).scaled(Vector3.ONE * size), to)
		paper.set_instance_shader_parameter("flutter", 0.3 + wind)
	$Spool.visible = true; $Spool.global_transform = Transform3D(player.camera.global_basis * Basis.from_euler(Vector3(0.3, 0.5, 1.35)) * Basis(Vector3.UP, _spin).scaled(Vector3.ONE * 0.8), hand)
	var mesh: ImmediateMesh = $String.mesh; var end := paper.global_position; var sag := hand.distance_to(end) * (0.05 + 0.05 * (1.0 - wind))
	mesh.clear_surfaces(); mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in 25:
		var t := pow(i / 24.0, 1.6); mesh.surface_set_normal(Vector3.UP); mesh.surface_set_uv(Vector2(2, 0)); mesh.surface_set_uv2(Vector2.ZERO)
		mesh.surface_add_vertex(hand.lerp(end, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	mesh.surface_end(); $String.visible = true

func _hint(text: String) -> void: $Words/Keys.text = text.replace("{use}", ui._key("use")).replace("{jump}", ui._key("jump")).replace("{back}", words.keys[ui._key("use")])
