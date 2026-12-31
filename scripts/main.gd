class_name Main extends Node3D
## Puts the parts together: the opening, big story moments, sleeping, saving.

const START := 14          ## how far down the arrival road the story begins, in road points
const OFTEN := 60.0        ## seconds between two times that everything is written down by itself

@onready var player: Player = $Player
@onready var bike: Bike = $Bike
@onready var ui: UI = $UI

static var fresh := true   ## chosen on the title page: a new story, or go on
static var view: Texture2D ## the title page as it looked last

var _saving := 0.0
var _playing := false
var _began := Time.get_ticks_msec()

func _ready() -> void:
	$UI/Fade/View.texture = view; view = null
	get_tree().auto_accept_quit = false
	Settings.read()
	Settings.apply(get_tree())
	Story.moment.connect(_moment)
	Story.sound.connect(func(id: String, at: Variant) -> void: Sound.play(id, at))
	Game.flag_set.connect(func(flag: String, _value: Variant) -> void:
		_fires()
		if flag.get_slice("_", 0) in ["done", "whole", "room", "swept", "met"]: _keep_soon()
		if flag == "stove_lit": Sound.mood("home"))
	Story.step_changed.connect(func(_step: Dictionary) -> void: _keep_soon()); Game.lamp_lit.connect(func(_lamp: int) -> void: _keep_soon())
	Game.loaded.connect(_fires); ui.asked.connect(func(pin: String) -> void:
		if pin == "bike": fetch_bike()
		else: _go(pin == "home"))
	var save: Button = $UI/Menu/Buttons/Save; save.pressed.connect(func() -> void: save.text = "Saved" if keep(true) else "Could not save. Is the disk full?")
	$UI/Menu.visibility_changed.connect(func() -> void: if $UI/Menu.visible: keep(true))          # to pause saves too
	await _warm()
	if fresh: _new_story()
	else: _go_on()

## The graphics driver builds a program the first time something fades in, and the picture stands still for it (up to 60 ms).
## So one of every kind is drawn now, half see-through and then solid with its shadow, while the screen is still black.
func _warm() -> void:
	if DisplayServer.get_name() == "headless": return
	var one := {}
	for part: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = part.mesh if part is MeshInstance3D else part.multimesh.mesh if part is MultiMeshInstance3D and part.multimesh else null
		if mesh == null or part.visibility_range_begin + part.visibility_range_end == 0.0 or not part.is_visible_in_tree(): continue
		for s in mesh.get_surface_count():
			var paint: Material = part.get_active_material(s) if part is MeshInstance3D else part.material_override if part.material_override else mesh.surface_get_material(s)
			one.get_or_add([part.get_class(), paint, mesh.surface_get_format(s), part.cast_shadow, part.visibility_range_fade_mode], part)
	const LIKE := {"visibility_range_begin": 0.0, "visibility_range_end": 0.0, "extra_cull_margin": 16384.0, "transparency": 0.5}
	var was := {}
	for part: Node in one.values(): was[part] = LIKE.keys().map(func(key: String) -> float: return part.get(key))
	for part: Node in was: for key: String in LIKE: part.set(key, LIKE[key])
	for i in 2: await RenderingServer.frame_post_draw
	for part: Node in was: part.transparency = 0.0
	for i in 2: await RenderingServer.frame_post_draw
	for part: Node in was: for i in LIKE.size(): part.set(LIKE.keys()[i], was[part][i])
	print("warmed up %d kinds, %.1f s after the title" % [was.size(), (Time.get_ticks_msec() - _began) / 1000.0])

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		keep(true)
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED: keep(true)          # a phone may end the game while something else is in front
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var back := InputEventAction.new(); back.action = "pause"; back.pressed = true
		Input.parse_input_event(back)

func _process(delta: float) -> void:
	if not _playing: return
	Settings.keep_pace(delta, get_window())
	_saving += delta
	if _saving > OFTEN and ui.mode == "play" and not player.frozen: keep()
	if Game.hour >= 23.8 and ui.mode == "play" and not Game.has_flag("late"):
		Game.set_flag("late")
		ui.toast("It is very late. Your bed is warm.")
	for one: Node3D in [bike, player]: if one.global_position.y < Ground.height(one.global_position.x, one.global_position.z) - 3.0: _catch(one)
	_call_out()

## People who want something from you say so when you come near.
func _call_out() -> void:
	if ui.mode not in ["play", "game"]: return          # it would count as heard
	for who: String in Story.called:
		if Game.has_flag("met_" + who) or Game.has_flag("called_" + who) or not _is_near(who, 16.0): continue
		Game.set_flag("called_" + who)
		ui.call_out(who, Story.called[who])

func _is_near(who: String, metres: float) -> bool:
	for person: Node3D in get_tree().get_nodes_in_group("villagers"):
		if person.visible and person.name.to_lower() == who and person.global_position.distance_to(player.global_position) < metres: return true
	return false

## Something was done that nobody wants to do twice: it is written down as soon as the moment has passed.
func _keep_soon() -> void: _saving = maxf(_saving, OFTEN - 3.0)

## Remembers where you and the bicycle are, and writes everything down.
func keep(stops := false) -> bool:
	_saving = 0.0
	if not _playing: return false
	if $Canvas.visible: Game.flags.draft = $Canvas.picture.save_png_to_buffer()          # what you have painted so far
	Game.where = {"player": player.stood if player.stood != null else player.global_position, "yaw": player.yaw, "bike": bike.global_position, "bike_yaw": bike.rotation.y, "riding": player.bike != null}
	if Game.save(stops) == OK:
		if not Game.dreaming: ui.saved()
		return true
	ui.toast("Could not save. Is the disk full?")
	return false

func _new_story() -> void:
	Game.reset()
	Story.start()
	var road: Array = Ground.world.roads.arrival; Game.flags["been_landslide"] = road[START]          # you begin beside it: no name before the first hint
	var from: Array = road[START]
	var to: Array = road[START + 6]
	place_bike(Vector3(from[0], from[1] + 0.1, from[2]), atan2(from[0] - to[0], from[2] - to[2]))
	if not player.bike: player.get_on(bike)
	await Settings.choose(get_tree()); _awake()
	var paw: Control = ui.get_node("Letter/Sheet/Paw"); paw.hide()
	ui.show_letter(Moments.letter(Story.gift, "letter_first"), "There is another letter"); await ui.closed          # the present first, then the story
	paw.show(); ui.show_letter(); await ui.closed
	_play()
	Sound.mood("arrival")

func _awake() -> void: create_tween().tween_property($UI/Fade/View, "modulate:a", 0.0, 0.5).finished.connect($UI/Fade/View.queue_free)

func _go_on() -> void:
	if not Game.load_save(): _new_story(); return
	put_back(); _awake()
	_play()
	Sound.mood("home")

## You and the bicycle, as they were when it was written down.
func put_back() -> void:
	var w := Game.where
	place_bike(w.get("bike", bike.global_position), w.get("bike_yaw", 0.0))
	player.put(w.get("player", player.global_position), w.get("yaw", 0.0))
	if w.get("riding", false): player.get_on(bike)

func _play() -> void:
	_playing = true
	Game.clock_runs = true
	ui.mode = "play"; Story.go_on()
	ui.fade(0.0, 2.5)

## The fires you hear are the fires that burn.
func _fires() -> void:
	Sound.loop("stove", Game.has_flag("stove_lit"), $House/LivingRoom/Stove_.global_position)
	Sound.loop("kitchen", Game.has_flag("cooking"), $House/Kitchen/Hearth_.global_position)

## Nobody stays under the ground.
func _catch(who: Node3D) -> void:
	if who == bike: fetch_bike()
	elif player.bike == null: player.put(Ways.net.get_point_position(Ways.net.get_closest_point(player.global_position)) + Vector3.UP * 0.3, player.yaw)

## A neighbour pushes the bicycle to the road or path nearest to you: where it stands free, no river lies between, and if there is such a place behind your back.
func fetch_bike() -> void:
	var here := player.global_position; var near := []
	for id in Ways.net.get_point_ids(): var at := Ways.net.get_point_position(id); near.append([at.distance_to(here) + 3.0 * absf(at.y - here.y), id])
	near.sort()
	var room := PhysicsShapeQueryParameters3D.new(); room.shape = BoxShape3D.new(); room.shape.size = Vector3(0.7, 0.9, 1.9); room.collision_mask = 1
	for one: Array in near.slice(0, 40).filter(func(p: Array) -> bool: return not player.camera.is_position_in_frustum(Ways.net.get_point_position(p[1]))) + near:
		var at := Ways.net.get_point_position(one[1]); var way := (Ways.net.get_point_position(Ways.net.get_point_connections(one[1])[0]) - at) * Vector3(1, 0, 1); var facing := atan2(-way.x, -way.z)
		for side: float in [1.2, -1.2, 0.0]:          # beside the way rather than on it
			var spot := at + Vector3(side, 0, 0).rotated(Vector3.UP, facing); spot.y = Ground.height(spot.x, spot.z)
			room.transform = Transform3D(Basis(Vector3.UP, facing), spot + Vector3.UP * 0.85)
			if absf(spot.y - at.y) < 0.4 and spot.distance_to(here) > 2.0 and Guide.dry(here, spot) and get_world_3d().direct_space_state.intersect_shape(room, 1).is_empty(): return place_bike(spot + Vector3.UP * 0.1, facing)

func _go(home: bool) -> void:
	ui.mode = "play"; player.frozen = true
	await ui.fade(1.0, 1.0)
	if player.bike: player.get_off()
	if not home:
		var to := Vector2(Game.flags.mark[0], Game.flags.mark[1]); var spot := ui.stood(to); player.put(spot + Vector3.UP * 0.3, atan2(spot.x - to.x, spot.z - to.y)); fetch_bike()
	else:
		var by: Transform3D = $Bike_home.global_transform; place_bike(by.origin, $Bike_home.rotation.y); player.put(by * Vector3(4.6, 0.1, -3.0), $Bike_home.rotation.y + 2.35)
	Game.flags.erase("mark"); Game.pass_time(0.5)
	await get_tree().create_timer(0.8).timeout
	player.frozen = ui.mode not in ["play", "menu"]; ui.fade(0.0, 1.5)

func place_bike(at: Vector3, facing: float) -> void:
	var mark: Array = Game.flags.get("mark", []); if mark and Vector2(mark[0] - bike.global_position.x, mark[1] - bike.global_position.z).length() < 3.0: Game.flags.mark = [at.x, at.z]          # your mark goes with it
	bike.global_position = at
	bike.rotation = Vector3(0, facing, 0)
	bike.velocity = Vector3.ZERO
	bike.speed = 0.0
	bike.reset_physics_interpolation()

func _moment(id: String) -> void:
	match id:
		"door_falls":
			Game.set_flag("door_fell")
			Sound.play("door_fall")
			Sound.mood("house_dark")
			await get_tree().create_timer(1.6).timeout
			Story.say("kanchha_welcome")
		"cat_on_stone": _cat_on_stone()
		"cat_wall": Story.say("cat_wall")
		"sleep": _sleep()
		"rest":
			await ui.fade(1.0, 1.0)
			Game.hour = maxf(Game.hour, 18.3)
			ui.fade(0.0, 1.5)
		"path_stone": Story.count_stones()
		"bell":
			var tongue: Node3D = $Village/Temple/Great_bell/Tongue; var swing := create_tween()
			for i in 9: swing.tween_property(tongue, "rotation:x", (0.42 if i % 2 else -0.42) * (1.0 - i / 8.0), 0.55).set_trans(Tween.TRANS_SINE)
		"bagh_goats", "bagh_tigers": $Baghchal.play(id.trim_prefix("bagh_"), get_tree().get_nodes_in_group("villagers").filter(func(one: Node) -> bool: return one is Person and one.who == "hajurba")[0], player, ui)
		"passenger": $Fishing.passenger()
		"cook":
			player.frozen = true; Game.set_flag("cooking")
			Sound.play("sizzle")
			await ui.fade(1.0, 1.0)
			Game.pass_time(0.7)
			Sound.play("stir")
			await get_tree().create_timer(1.5).timeout
			player.frozen = false; ui.fade(0.0, 1.5)
			Story.run(["take:rice", "take:lentils", "flag:cooked"])          # only now: whoever closes the game before the dinner is there still has the food
		_: $Moments.play(id, Story._used)

## Dusk becomes night while you sit; then, for a moment, somebody sits on a stone at the edge of the wood.
func _cat_on_stone() -> void:
	player.frozen = true
	if Game.hour < 20.2 and Game.hour > 12.0:
		create_tween().tween_property(Game, "hour", 20.2, 6.0)
	Sound.mood("kitler")
	await get_tree().create_timer(4.5).timeout
	var stone: Vector3 = $People/Places/Cat_stone.global_position
	var wide := player.camera.fov
	create_tween().tween_property($UI/Hud, "modulate:a", 0.0, 1.0)
	$People/Kitler.appear(stone, player.global_position, "sit")
	await _look_at(stone + Vector3.UP * 0.2, 2.6)
	Sound.purr(6.0)
	await get_tree().create_timer(4.0).timeout
	$People/Kitler.leave()
	await get_tree().create_timer(2.5).timeout
	await _look_at(stone, wide)
	create_tween().tween_property($UI/Hud, "modulate:a", 1.0, 1.0)
	player.frozen = false
	Story.say("cat_seen")

## Turns the player's head slowly towards something, and narrows the eyes when it is far.
func _look_at(at: Vector3, fov: float) -> void:
	var to := player.camera.global_position.direction_to(at)
	var turn := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	turn.tween_property(player, "yaw", player.yaw + angle_difference(player.yaw, atan2(-to.x, -to.z)), 3.0)
	turn.tween_property(player, "pitch", asin(to.y), 3.0)
	turn.tween_property(player.camera, "fov", fov, 3.0)
	await turn.finished

func _sleep() -> void:
	player.frozen = true
	Sound.play("sleep")
	await ui.fade(1.0, 1.6)
	if Game.hour >= 6.4: Game.day += 1          # who goes to bed in the morning sleeps until the next one: time never runs back
	Game.hour = 6.4
	Game.set_flag("late", false)
	Game.set_flag("cooking", false)
	if bike.global_position.distance_to($Bike_home.global_position) > 35.0: place_bike($Bike_home.global_position, $Bike_home.rotation.y)          # beside the door every morning; in the yard it stays where you left it
	await get_tree().create_timer(1.2).timeout
	Sound.play("wake")
	Sound.mood("home")
	player.frozen = false
	ui.fade(0.0, 2.5)
	Story.new_day()
	keep()
