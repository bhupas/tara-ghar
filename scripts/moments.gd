class_name Moments extends Node3D
## The big scenes of the story, from the race to the evening he comes home, and where Kitler is when nobody looks.
## Main hands every moment here that is not its own.

## [what must hold, one of the markers below this node, how he sits]. The first that holds; he only changes places unseen.
const CAT := [
	[["sixth_ready"], "Yard", "sit"],
	[["he_is_home", "hour>=21"], "Small_bed", "sleep"], [["he_is_home", "!hour>=7"], "Small_bed", "sleep"],
	[["he_is_home", "hour>=18"], "By_the_stove", "loaf"], [["he_is_home", "hour>=14"], "Nook", "sleep"],
	[["he_is_home", "hour>=10"], "Garden_wall", "sit"], [["he_is_home"], "Doorstep", "groom"],
	[["he_came"], "Bowl", "sit"],
	[["storm_on", "!after_storm"], "Nook", "sleep"],
	[["tashi_told"], "Pass", "round_star"],
]
const BUS_FROM := 170.0          ## metres of road before the stop
const FINISH := 133              ## the small bridge, in points of the valley road
const START := 226               ## and where that road leaves the market

@onready var main: Main = get_parent()
@onready var player: Player = $"../Player"
@onready var bike: Bike = $"../Bike"
@onready var ui: UI = $"../UI"
@onready var kitler: Kitler = $"../People/Kitler"
@onready var star: Node3D = $Star
var _cat_at := ""
static var _busy := false
var _calm := 0                   ## how long nothing has been going on, in halves of a second
var _carried_by: Person = null

func _ready() -> void:
	_busy = false; $Look.timeout.connect(_look)
	Game.loaded.connect(func() -> void: _cat_at = ""; kitler.visible = false; _put_star(); _put_wishes())          # _cat() puts him where he belongs
	Game.flag_set.connect(func(flag: String, _on: Variant) -> void: if flag == "door_fell": _calm = 0)          # the ride was calm too: Kanchha welcomes you before you dream
	_put_star(); _put_wishes(); set_process(false)

func play(id: String, used: Interactable) -> void:
	match id:
		"race": _race()
		"colour": _colour(used)
		"telescope": _telescope()
		"star": _star()
		"echo": _echo()
		"last_lamp": _last_lamp()
		"home": _home()
		"new_year": _new_year()
		"dream": _dream()

## Twice a second: does something begin by itself? And where should he be?
func _look() -> void:
	_calm = 0 if _busy or ui.mode != "play" or player.frozen else _calm + 1          # frozen: you fall asleep, or somebody shows you something
	if not _calm: return
	_cat(); _put_wishes()
	if _calm > 4 and Game.has_flag("wakes"): _wakes(); return
	if _calm > 20 and Game.has_flag("door_fell") and not Game.has_flag("dreamt") and not Game.has_flag("new_year") and (OS.has_feature("template") and is_new_year() or "dream" in OS.get_cmdline_user_args()): _dream()
	var home := player.global_position.distance_to($Doorstep.global_position) < 22.0
	if Story.step.id == "storm" and Game.hour >= 17.0 and Game.hour < 23.5:
		if Game.weather == "clear": Game.weather = "overcast"
		if home and Game.hour >= 18.4 and not Game.has_flag("storm_on"): _storm()
	if Story.step.id == "bus" and Game.hour >= 15.0 and Game.hour < 17.5 and player.global_position.distance_to(_bus_stop()) < 60.0: _bus()

func _cat() -> void:
	if not kitler._path.is_empty() or kitler._leaving or kitler._on_wall: return
	var now := CAT.filter(func(row: Array) -> bool: return row[0].all(Story.holds))
	var at: String = now[0][1] if now else ""
	if at == _cat_at: return
	if _cat_at and kitler.visible and kitler.seen(kitler.global_position - Vector3.UP * 0.8, 60.0): return
	if at == "":
		_cat_at = ""; kitler.visible = false; return
	var spot: Marker3D = get_node(at)
	if kitler.seen(spot.global_position - Vector3.UP * 0.8, 60.0): return
	kitler.far_size = 0.008; kitler.appear(spot.global_position, spot.global_position - spot.global_basis.z, now[0][2]); _cat_at = at

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds, false).timeout

## Waits until everything has been said, and keeps you where you are.
func _said() -> void:
	while not Story.talk.is_empty(): await Story.talk_changed
	player.frozen = true

## The talk that began it has to close first: that sets you free.
func _begin() -> void:
	_busy = true; await get_tree().process_frame; player.frozen = true
	create_tween().tween_property($"../UI/Hud", "modulate:a", 0.0, 0.7)

func _over() -> void:
	_busy = false; player.frozen = ui.mode not in ["play", "menu"]
	create_tween().tween_property($"../UI/Hud", "modulate:a", 1.0, 1.0)

func _person(who: String) -> Person:
	return get_tree().get_nodes_in_group("villagers").filter(func(one: Node) -> bool: return one is Person and one.who == who)[0]

## Puts you on a seat at once, looking at a point. Only while the screen is dark.
func _seat(id: String, look: Vector3) -> void:
	var thing: Interactable = get_tree().get_nodes_in_group("seats").filter(func(one: Node) -> bool: return one is Interactable and one.id == id)[0]
	if player.bike: player.get_off()
	player.put(thing.to_global(Vector3(0, 0.1, 0.7)) if id == "star_seat" else thing.global_position, 0.0); player.sit(thing)          # beside the ladder: under it the roof would hold you for ever
	if player._climbing: player._climbing.kill()
	var eyes: Node3D = thing.get_node("Eyes"); player._seat_eyes = eyes.global_transform
	var to := eyes.global_position.direction_to(look)
	player.yaw = atan2(-to.x, -to.z); player.pitch = asin(to.y)
	player.rig.global_transform = Transform3D(Basis.from_euler(Vector3(player.pitch, player.yaw, 0)), eyes.global_position)

# ---- the race

func _road(from: int, to: int, aside := 0.0) -> PackedVector3Array:
	var all: Array = Ground.world.roads.valley; var line := PackedVector3Array(); var way := signi(to - from)
	for i in range(from, to + way, way):
		var here := Vector3(all[i][0], all[i][1], all[i][2]); var next: Array = all[clampi(i + way, 0, all.size() - 1)]
		var along := (Vector3(next[0], 0, next[2]) - Vector3(here.x, 0, here.z)).normalized()
		line.append(here + along.cross(Vector3.UP) * aside)
	return line

## He is a little faster than you when you lead, and looks round when he does. Whoever pedals all the way wins by a wheel.
func _race() -> void:
	await _begin()
	var line := _road(START, FINISH); var him := _person("rajan")
	var far := PackedFloat32Array([0.0]); for i in range(1, line.size()): far.append(far[i - 1] + line[i - 1].distance_to(line[i]))
	var long := far[-1]
	await ui.fade(1.0, 0.7)
	if player.bike == null: player.stand_up(true)
	var to := line[1] - line[0]; var right := to.normalized().cross(Vector3.UP)
	main.place_bike(line[0] + right * 0.9 + Vector3.UP * 0.15, atan2(-to.x, -to.z))
	if player.bike == null: player.get_on(bike)
	player.yaw = 0.0
	him.ride(_road(START, FINISH, -0.9)); Sound.mood("race")
	await ui.fade(0.0, 0.8)
	for count: String in ["Three.", "Two.", "One and a half.", "Go!"]:
		ui.call_out("rajan", count); Sound.play("knock" if count != "Go!" else "bell_bike"); await _wait(0.9)
	player.frozen = false
	var at := 0; var off := 0.0; var first := ""
	while true:
		await get_tree().physics_frame
		var here := player.global_position
		while at < line.size() - 2 and line[at + 1].distance_to(here) < line[at].distance_to(here): at += 1
		var mine := far[at] + clampf((here - line[at]).dot((line[at + 1] - line[at]).normalized()), 0.0, 8.0)
		var gap: float = mine - him.ridden
		him.wish = clampf(5.6 + gap * 0.14, 3.1, 7.0) if him.ridden < long else 0.0
		off = off + get_physics_process_delta_time() if player.bike == null or here.distance_to(line[at]) > 30.0 else 0.0
		if first == "" and (mine >= long - 1.0 or him.ridden >= long - 1.0): first = "you" if mine >= long - 1.0 else "rajan"; Sound.play("bell_bike")
		if off > 12.0 or first and (mine >= long - 14.0 and bike.speed < 1.0 or first == "you" and him.ridden >= long - 3.0 and bike.speed < 3.0): break
	him.wish = 0.0
	Story.say("race_won" if first == "you" else "race_lost")
	await _said(); him.free_again(); _over()

# ---- colour, telescope, echo

func _colour(used: Interactable) -> void:
	var puff: CPUParticles3D = $Puff.duplicate(); add_child(puff)
	var who: Node3D = used.get_parent(); puff.global_position = who.global_position + Vector3.UP * 1.25
	var tone: Color = [Color(0.95, 0.2, 0.42), Color(1.0, 0.72, 0.1), Color(0.25, 0.68, 0.3), Color(0.5, 0.28, 0.75), Color(0.98, 0.42, 0.12)].pick_random()
	puff.color = tone; puff.emitting = true
	Sound.play("splash_colour", puff.global_position)
	if who.has_method("splash"): who.splash(tone)
	await _wait(6.0); puff.queue_free()

func _telescope() -> void:
	await _begin()
	await ui.fade(1.0, 0.8)
	$Scope.visible = true; $Scope/View.material.set_shader_parameter("found", 0.0)
	Sound.mood("kitler"); ui.fade(0.0, 1.2)
	await create_tween().tween_property($Scope/View, "material:shader_parameter/found", 1.0, 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).finished
	Sound.purr(5.0); await _wait(1.5)
	if not Game.has_flag("telescope_done"): Story.say("telescope_seen"); await _said()
	else: await _wait(4.0)
	await ui.fade(1.0, 0.8); $Scope.visible = false
	await ui.fade(0.0, 1.0); _over()

func _echo() -> void:
	await _begin(); await _wait(5.5)
	var wood: Vector3 = player.global_position + (Vector3(-60, 0, -45) if player.global_position.x < 0.0 else Vector3(60, 0, -45))
	Sound.play("cat_answer", wood); await _wait(1.6)
	Story.say("echo"); await _said(); _over()

# ---- the storm, the bus

func _storm() -> void:
	Game.set_flag("storm_on"); Game.weather = "rain"; Sound.play("thunder_near"); _flash(); await _begin()
	await _wait(2.5); Story.say("storm"); await _said(); _over()
	while Game.has_flag("storm_on") and Game.hour >= 17.0:
		await _wait(randf_range(14.0, 30.0)); Sound.play("thunder_far"); _flash()

func _flash() -> void:
	$Flash.visible = true; var tween := create_tween()
	for bright: float in [0.16, 0.03, 0.11, 0.0]: tween.tween_property($Flash/Light, "color:a", bright, 0.08)
	tween.tween_callback($Flash.hide)

func _bus_stop() -> Vector3: var p: Array = Ground.world.roads.valley[START + 2]; return Vector3(p[0], p[1], p[2])

## It comes round the bend with its horn first, waits for whoever stands in the road, and brings everybody home.
func _bus() -> void:
	_busy = true; Game.set_flag("bus_coming")
	var line := _road(START - 58, START + 2, 0.4); var bus: Node3D = $Bus; var far := 0.0; var long := 0.0; var speed := 7.0
	for i in range(1, line.size()): long += line[i - 1].distance_to(line[i])
	bus.visible = true; Sound.play("bus_horn", line[8]); bus.global_position = line[0]; Sound.loop("bus", true, bus)
	var honked := 0.0
	while far < long - 0.05:
		await get_tree().process_frame
		var delta := get_process_delta_time(); honked -= delta
		var ahead := bus.to_local(player.global_position); var blocked := absf(ahead.x) < 1.8 and ahead.z > 0.0 and ahead.z < 11.0
		if blocked and honked <= 0.0: Sound.play("bus_horn", bus.global_position); honked = 6.0
		speed = move_toward(speed, 0.0 if blocked else minf(7.0, sqrt(maxf(0.2, (long - far) * 2.2))), delta * (6.0 if blocked else 2.2))
		far = minf(long, far + speed * delta); _roll(bus, line, far, speed * delta); Sound.loop("bus", true, bus, 1.0 + speed * 0.07)
	Sound.play("bus_horn", bus.global_position); Game.set_flag("bus_here")
	await _wait(2.0); await _begin()
	await main._look_at(bus.global_position + Vector3.UP * 1.6, player.camera.fov)
	Story.say("bus_home"); await _said(); Sound.loop("bus", false, bus); _over()

func _roll(bus: Node3D, line: PackedVector3Array, far: float, by: float) -> void:
	var back := _along(line, maxf(far - 4.4, 0.0)); var front := _along(line, far)
	if back.distance_to(front) < 0.5: back = front - (line[1] - line[0]).normalized() * 4.4
	bus.global_transform = Transform3D(Basis.looking_at(front - back, Vector3.UP, true), (front + back) * 0.5)
	for wheel in bus.find_children("*heel*", "Node3D", true, false): wheel.rotate_object_local(Vector3.RIGHT, by / 0.48)

static func _along(line: PackedVector3Array, far: float) -> Vector3:
	for i in range(1, line.size()):
		var piece := line[i - 1].distance_to(line[i])
		if far <= piece: return line[i - 1].lerp(line[i], far / piece)
		far -= piece
	return line[-1]

# ---- the star

func _star() -> void:
	await _begin(); Sound.mood("kitler"); Sound.purr(3.0)
	var lonely: Node3D = $"../Village".find_child("Lonely_star", true, false)
	_put_star(true, lonely.global_position + Vector3.UP * 0.095, 0.55); star.scale = Vector3.ONE * 0.238; _shine(0.6)          # as small as a mango, exactly where the lonely one lies
	await main._look_at($Pass.global_position + Vector3.UP * 0.2, 48.0)
	Story.say("star_cat"); await _said()
	await ui.fade(1.0, 1.4)
	$"../Village".find_child("Old_blanket", true, false)._put(true)
	Game.hour = 20.6; Game.weather = "clear"; player.camera.fov = 46.0
	_seat("star_view", $Pass.global_position)
	await ui.fade(0.0, 2.5); await _wait(1.0)
	var here := player._seat_eyes.origin; var valley := Vector3(0, 60, 0)
	Story.say("star_warm"); create_tween().tween_method(_shine, 0.6, 2.6, 30.0)
	while Story.talk and ui._lines.size() > 5: await get_tree().process_frame
	_glide($Edge.global_position, valley, player.view, 7.0)          # "down there is the whole valley": your eyes go to the edge
	while Story.talk and ui._lines.size() > 1: await get_tree().process_frame
	await _glide(here, lonely.global_position + Vector3.UP * 0.15, 40.0, 5.0)          # and back to him
	await _said(); await _wait(2.0); star.scale = Vector3.ONE; _put_star(false); create_tween().tween_property(player.camera, "fov", player.view, 1.5); _over()

func _shine(level: float) -> void: $Star/Glow.set_instance_shader_parameter("level", level); $Star/Light.light_energy = level * 0.06

## Your eyes float to a place and turn to a point, while you sit.
func _glide(to: Vector3, look: Vector3, fov: float, seconds: float) -> void:
	var way := to.direction_to(look); var move := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	move.tween_property(player, "_seat_eyes:origin", to, seconds); move.tween_property(player, "pitch", asin(way.y), seconds); move.tween_property(player.camera, "fov", fov, seconds)
	move.tween_property(player, "yaw", player.yaw + angle_difference(player.yaw, atan2(-way.x, -way.z)), seconds); await move.finished

## Its place is over the house, from the evening he brings it back. big: metres its glow is wide at least, so that one sees it from the roof while it is far.
func _put_star(on := Game.has_flag("he_came"), at: Vector3 = $Star_home.global_position, big := 1.5) -> void:
	star.visible = on; star.global_position = at; $Star/Light.light_energy = 2.2
	var glow: MeshInstance3D = $Star/Glow; glow.mesh.material.set_shader_parameter("size", big)
	glow.set_instance_shader_parameter("level", 1.0); glow.set_instance_shader_parameter("color", Color(0.72, 0.95, 0.9))

## Everybody lights the last one; then you see from the roof what it does.
func _last_lamp() -> void:
	await _begin(); Story.say("eve_guests"); await _said()
	Sound.play("match"); await _wait(0.8); Game.light(108); Sound.play("lamp_on"); await _wait(3.5)
	await ui.fade(1.0, 1.2); Game.hour = maxf(Game.hour, 19.2)
	_seat("star_seat", $Pass.global_position); Sound.mood("last_lamp")
	_put_star(true, $Pass.global_position + Vector3.UP * 3.0, 44.0)
	await ui.fade(0.0, 2.0)
	for lamp: Lamp in get_tree().root.find_children("*", "Lamp", true, false):
		if lamp.id: create_tween().tween_method(lamp._show, 1.0, 1.35, 3.0)
	create_tween().tween_property(star, "global_position", $Pass.global_position.lerp($Star_home.global_position, 0.3) + Vector3.UP * 60.0, 26.0).set_trans(Tween.TRANS_SINE)
	await _wait(3.0); ui.get_node("Photos").take("The last lamp"); Story.advance(); await _said()
	await _wait(2.0); _put_star(); Sound.mood("home"); _over()

## He walks up the road, in the exact middle, with the star behind him. There is time.
func _home() -> void:
	await _begin(); await ui.fade(1.0, 1.0)
	Game.hour = maxf(Game.hour, 19.6); Game.weather = "clear"; Sound.mood("")
	var way := $Way.get_children().map(func(one: Node3D) -> Vector3: return Ground.on(one.global_position.x, one.global_position.z))
	_seat("front_step", way[1] + Vector3.UP * 0.5)
	var door: Moves = $"../House/LivingRoom/FrontDoor"
	if not door.moved: door.go(true)          # tonight every door in the valley stands open
	Sound.mood("he_comes")          # as long as his walk
	kitler.far_size = 0.012; kitler.appear(way[0], way[1], "stand"); kitler.walk(way.slice(1) + [$Doorstep.global_position], 1.05, "sit"); _cat_at = "Bowl"
	_put_star(true, way[0] + Vector3(-1.5, 1.6, 2.5)); create_tween().tween_property(player.camera, "fov", 44.0, 24.0).set_trans(Tween.TRANS_SINE)
	await ui.fade(0.0, 2.5); Story.say("he_comes")
	var eased := kitler.global_position
	while not kitler._path.is_empty():
		await get_tree().process_frame
		var delta := get_process_delta_time(); var behind := kitler.global_position + kitler.global_basis.z * 2.2 + Vector3.UP * (1.7 + 0.18 * sin(Time.get_ticks_msec() * 0.0013))
		star.global_position = star.global_position.lerp(behind, 1.0 - exp(-1.6 * delta))
		eased = eased.lerp(kitler.global_position + Vector3.UP * 0.15, 1.0 - exp(-2.0 * delta))
		var to := player.camera.global_position.direction_to(eased)
		player.yaw = lerp_angle(player.yaw, atan2(-to.x, -to.z), 1.0 - exp(-1.5 * delta)); player.pitch = lerpf(player.pitch, asin(clampf(to.y, -1.0, 1.0)), 1.0 - exp(-1.5 * delta))
		if kitler._path.size() == 2 and player.camera.fov < 45.0: create_tween().tween_property(player.camera, "fov", player.view, 5.0).set_trans(Tween.TRANS_SINE)
		Sound.purr(kitler.global_position.distance_to(player.global_position))
	await _said(); await _wait(1.5)
	kitler.walk([$Inside.global_position, $Bowl.global_position], 0.55, "sit"); create_tween().tween_property(star, "global_position", $Star_home.global_position, 14.0).set_trans(Tween.TRANS_SINE)
	await main._look_at($Star_home.global_position, player.camera.fov); await _wait(5.0)
	Game.set_flag("he_came"); Story.say("bowl_empty"); await _said()
	player.stand_up(true); _over()

# ---- the last night of the year

## The forty-fourth letter, and what every lamp does at midnight. The names and the words of the letter: data/gift.json.
func _new_year(dream := false) -> void:
	await _begin(); await ui.fade(1.0, 1.5)
	Game.hour = 23.5; Game.set_flag("late"); Game.set_flag("b_came", false); Game.set_flag("cat_topi", false); Game.weather = "clear"
	ui.show_letter(letter(Story.gift, "letter_true" if Game.has_flag("dreamt") else "letter"), "Look up"); await ui.closed
	ui.mode = "play"; player.frozen = true
	_seat("star_seat", _paw(0) - Vector3.UP * 195.0)
	kitler.appear($Roof.global_position, $Roof.global_position + Vector3(-0.35, 0, 1), "sit"); kitler.look_at_point = _paw(0); _cat_at = "Roof"
	await ui.fade(0.0, 3.0); await _wait(1.5)
	Story.say("year_count"); await _said()
	if Game.hour > 12.0: Game.pass_time(24.0 - Game.hour)
	Sound.play("temple_bell", $"../Village/Temple/Great_bell".global_position); Sound.mood("the_end"); Sound.purr(2.0)
	var from := get_tree().root.find_children("*", "Lamp", true, false).filter(func(lamp: Lamp) -> bool: return lamp.id > 0).map(func(lamp: Lamp) -> Vector3: return lamp.global_position + Vector3.UP * maxf(lamp.lift, 0.0))
	$Wishes.set_instance_shader_parameter("level", 1.0); $Wishes.visible = true
	create_tween().tween_method(_rise.bind(from), 0.0, 1.0, 20.0)
	await _wait(5.0); await main._look_at(_paw(0) - Vector3.UP * 56.0, player.camera.fov); await _wait(13.0)
	kitler.look_at_point = null; _tell("b_light"); await _said(); await _b_comes()
	var last := [$End/Words/Name.text, $End/Words/Thanks.text]
	$End/Words/Name.label_settings.font_size = 100; await _card("Happy New Year, " + Story.gift.to, Story.gift.made_for if dream else ""); $End/Words/Name.label_settings.font_size = 150
	if dream: return
	await _card(last[0], Story.gift.made_for + "\n" + last[1])
	Story.say("the_end"); await _said(); _over()

## Whoever has dreamt it hears other words when it comes true.
func _tell(id: String) -> void: Story.say(id + "_true" if Game.has_flag("dreamt") else id)

## From the first of January on, by the clock of the computer or phone. A week long, so that nobody misses it.
static func is_new_year(today := Time.get_date_dict_from_system()) -> bool: return today.month == 1 and today.day <= 7

## On New Year's Day you dream the last night of the story (data/last_night.bin, made by tools/last_night.gd), wherever you are in it once you have reached the house (the editor and the tests do not look at the date),
## and wake up exactly where you were.
func _dream() -> void:
	_busy = true; player.frozen = true; main.keep(); var awake: Dictionary = Game.now(); Game.dreaming = true
	Story.say("dream"); await _said(); Sound.play("sleep"); await ui.fade(1.0, 3.0)
	Game.be(FileAccess.open("res://data/last_night.bin", FileAccess.READ).get_var())
	await _new_year(true)
	await ui.fade(1.0, 3.0)
	awake.flags.dreamt = true; awake.flags.wakes = true; Game.be(awake); main.put_back(); player.camera.fov = player.view; Game.dreaming = false; main.keep()
	await _wait(1.0); Sound.play("wake"); Sound.mood("home"); await ui.fade(0.0, 3.0)
	_wakes()

## The letter in your hand. Whoever closes the game before it is read finds it at the next start.
func _wakes() -> void:
	_busy = true; player.frozen = true
	Story.say("dream_over"); await _said()
	ui.show_letter(letter(Story.gift, "letter_dreamt"), "Keep it"); await ui.closed
	Game.set_flag("wakes", false); ui.mode = "play"; _over(); main.keep()

## One light has not gone up: he carries it. He sits down beside you, and from then on he lives here too.
func _b_comes() -> void:
	var him := _person("bhupas"); var way := $Way.get_children().map(func(one: Node3D) -> Vector3: return Ground.on(one.global_position.x, one.global_position.z))
	await ui.fade(1.0, 1.2)
	_seat("front_step", way[6] + Vector3.UP * 1.2); player._seat_eyes.origin = $You.global_position; player.rig.global_position = $You.global_position          # further back, or whoever sits beside you is not in the picture
	him.borrowed = true; him._put(Transform3D(Basis(), way[5])); him.steps = PackedVector3Array(way.slice(6, 8) + [$Meets_you.global_position]); him._then = "stand"; him._face = $Meets_you.global_rotation.y; him.visible = true
	kitler.appear($In_the_middle.global_position, $You.global_position, "sit"); _cat_at = "In_the_middle"
	$Lantern.visible = true; _carried_by = him; set_process(true)
	await ui.fade(0.0, 2.5)
	while not him.steps.is_empty(): _follow(him.global_position + Vector3.UP * 1.25, 2.0); await get_tree().process_frame
	him.look_at_player(true); him.act("namaste"); await _wait(1.2); ui.get_node("Photos").take("Somebody with a light"); await _wait(1.2)
	_tell("b_comes"); await _said(); await main._look_at(kitler.global_position + Vector3.UP * 0.33, 46.0); await _wait(1.0)
	Story.say("b_topi"); await _said()
	await ui.fade(1.0, 1.0); set_process(false); _carried_by = null; $Lantern.global_position = $Lantern_stays.global_position
	him.look_at_player(false); him.borrowed = false; him._be_there()
	kitler.appear($In_the_middle.global_position, _paw(0), "sit"); kitler.look_at_point = _paw(0)
	player._seat_eyes.origin = $Beside.global_position; player.rig.global_position = $Beside.global_position          # and forward again, or the roof hides the paw
	var to := $Beside.global_position.direction_to(_paw(0) - Vector3.UP * 85.0) as Vector3; player.camera.fov = player.view; player.yaw = atan2(-to.x, -to.z) + 0.38; player.pitch = asin(to.y)
	await ui.fade(0.0, 2.0); await _wait(2.5); ui.get_node("Photos").take("Happy New Year"); await _wait(1.0)

## Turns your eyes after somebody, softly. Call it every frame.
func _follow(at: Vector3, quick: float) -> void:
	var to := player.camera.global_position.direction_to(at); var much := 1.0 - exp(-quick * get_process_delta_time())
	player.yaw = lerp_angle(player.yaw, atan2(-to.x, -to.z), much); player.pitch = lerpf(player.pitch, asin(clampf(to.y, -1.0, 1.0)), much)

## The lantern hangs from the hand of whoever carries it.
func _process(_delta: float) -> void:
	if _carried_by: $Lantern.global_position = _carried_by.bones.global_transform * _carried_by.bones.get_bone_global_pose(_carried_by.part.paw_r).origin + Vector3.DOWN * 0.1

func _card(big: String, small: String) -> void:
	$End/Words/Name.text = big; $End/Words/Thanks.text = small; $End.visible = true
	await create_tween().tween_property($End/Words, "modulate:a", 1.0, 2.5).from(0.0).finished; await _wait(6.0)
	await create_tween().tween_property($End/Words, "modulate:a", 0.0, 2.0).finished; $End.visible = false

## The words of the letter. A line for a name that nobody has filled in is left out.
static func letter(from: Dictionary, which := "letter") -> String:
	return "\n".join(from[which].filter(func(line: String) -> bool: return not ("{to}" in line and not from.to or "{from}" in line and not from.from))).strip_edges().format(from)

## Where the light of lamp i hangs in the end: 108 of them draw a paw in the sky over the valley, and its pad is a heart.
func _paw(i: int) -> Vector3:
	var at: Vector2
	if i < 48:
		var turn := TAU * i / 48.0
		at = Vector2(16.0 * pow(sin(turn), 3.0), 13.0 * cos(turn) - 5.0 * cos(2.0 * turn) - 2.0 * cos(3.0 * turn) - cos(4.0 * turn)) / 17.0
	else:
		var toe: Vector2 = [Vector2(-1.35, 0.95), Vector2(-0.5, 1.6), Vector2(0.5, 1.6), Vector2(1.35, 0.95)][(i - 48) / 15]; var turn := TAU * (i % 15) / 15.0
		at = toe + Vector2(0.27 * sin(turn), 0.4 * cos(turn))
	var seat: Array = Ground.world.star_seat; var eye := Vector3(seat[0], seat[1], seat[2]); var ahead := $"../Village/Chautari".global_position - eye as Vector3
	ahead = Vector3(ahead.x, 0, ahead.z).normalized()
	return eye + ahead * 350.0 + ahead.cross(Vector3.UP) * at.x * 70.0 + Vector3.UP * (163.0 + at.y * 70.0)          # nearer than the mountains, or they would hide half of it

## 0: each light is still at its lamp. 1: all have arrived. They do not leave together.
func _rise(how_far: float, from: Array) -> void:
	for i in from.size():
		var way := smoothstep(0.0, 1.0, clampf(how_far * 1.8 - 0.8 * fposmod(i * 0.618, 1.0), 0.0, 1.0))
		$Wishes.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, from[i].lerp(_paw(i), way) + Vector3.UP * 35.0 * sin(PI * way)))

## From then on the paw is there every night.
func _put_wishes() -> void:
	var dark := maxf(smoothstep(18.6, 19.8, Game.hour), smoothstep(5.4, 4.4, Game.hour))
	if Game.has_flag("new_year") and dark > 0.0 and not $Wishes.visible: _rise(1.0, range(108).map(_paw))
	$Lantern.visible = Game.has_flag("new_year"); $Lantern.global_position = $Lantern_stays.global_position
	$Wishes.visible = Game.has_flag("new_year") and dark > 0.0; $Wishes.set_instance_shader_parameter("level", dark)
