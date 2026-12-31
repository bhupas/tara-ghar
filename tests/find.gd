extends Node
## Nothing gets lost: the bicycle and the house are always on both maps and come to you, whoever falls out of the world stands on a road again, places tell their names,
## the bicycle has a lamp at night, and people look up when you ring.
## Run: bash tools/test.sh find          (tools/shot.sh run=res://tests/find.tscn size=1600x720 shots phone  makes pictures; without phone as a computer shows it)

const FAR := [Vector2(-84, 134), Vector2(430, -300), Vector2(-420, -420), Vector2(-300, 380), Vector2(30, 420), Vector2(-160, 30), Vector2(330, 110), Vector2(120, -120), Vector2(-20, 700), Vector2(260, 330)]

var main: Main
var ui: UI
var player: Player
var bike: Bike
var shots := false
var wrong := 0

func _ready() -> void:
	Game.save_path = "user://find_save_%d" % OS.get_process_id(); Settings.path = Game.save_path + ".cfg"; Main.fresh = true; shots = "shots" in OS.get_cmdline_user_args()
	if "phone" in OS.get_cmdline_user_args(): Touch.on = true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	main = load("res://scenes/main.tscn").instantiate(); add_child(main); ui = main.ui; player = main.player; bike = main.bike
	while ui.mode != "letter": await get_tree().process_frame
	Game.flags.dreamt = true          # the dream of New Year's Day has a test of its own (moments.gd)
	for i in 2: ui.closed.emit()
	await _wait(1.0); Game.weather = "clear"; Game.clock_runs = false; Game.hour = 12.0
	await _pins(); await _things(); await _again(); await _trips(); await _everywhere(); await _falls(); await _morning(); await _names(); await _night(); await _bell(); await _interrupted(); await _kept(); await _seats(); await _called()
	print("FIND ", "PASS" if wrong == 0 else "FAIL: %d things wrong" % wrong)
	for ending: String in ["", ".bak", ".tmp", ".cfg"]: DirAccess.remove_absolute(Game.save_path + ending)
	get_tree().quit(1 if wrong else 0)

func _true(ok: bool, what: String) -> void: if not ok: wrong += 1; print("WRONG: ", what)
func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout
func _flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
func _put(at: Vector2) -> void: player.put(Vector3(at.x, Ways.height(at.x, at.y) + 0.2, at.y), 0.0)
func _shot(what: String) -> void: if shots: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://build/shots/find_%s.png" % what)
func _tap(what: String) -> void: ui.tap_book(ui.get_node("Book/Page/Map").get_global_transform() * ui.pins()[what][1]); await _wait(0.1)
func _note() -> String: return ui.get_node("Book/Page/Note").text

func _pins() -> void:
	var pin: Control = ui.get_node("Hud/Minimap/Bike"); var home: Control = ui.get_node("Hud/Minimap/Home"); await _wait(0.2)
	_true(not pin.visible and "bike" not in ui.pins(), "no pin for the bicycle you sit on"); _true(not home.visible, "the red cross is on the house: one pin, not two"); var guide: Guide = ui.get_node("Hud/Guide"); guide._wait = 1.0; guide.goal = Vector3.INF; await _wait(0.1); _true(home.visible, "the house is on the small map")
	player.get_off(); await _wait(0.2); _true(pin.visible and "bike" in ui.pins(), "it is there as soon as you get off")
	_put(Vector2(-84, 134)); await _wait(0.3); var middle: Vector2 = ui.get_node("Hud/Minimap").size / 2.0; var off := (pin.position + pin.size / 2.0 - middle).length()
	_true(pin.visible and off > middle.x * 0.8 and off < middle.x, "far away it waits at the edge of the small map (%.0f of %.0f)" % [off, middle.x]); await _shot("small")

## What one can do is on the big map: every picture free of the others, open or pale as the story says, and one button hides them all.
func _things() -> void:
	ui.mode = "book"; await _wait(0.2); var all := ui.things(); _true(all.size() == ui._map.things.size(), "all things to do are there"); var map: Control = ui.get_node("Book/Page/Map")
	for i in all.size():
		_true(all[i].spot != Vector2.ZERO and all[i].picture != null, "a place and a picture for: " + all[i].words); _true(Rect2(Vector2.ZERO, map.size).grow(-UI.WIDE).has_point(all[i].drawn), "on the paper: " + all[i].words)
		_true(all[i].drawn.distance_to(ui._on_map(all[i].spot)) < 90.0, "%s is drawn %.0f from its place" % [all[i].words, all[i].drawn.distance_to(ui._on_map(all[i].spot))])
		for other: Dictionary in all.slice(i + 1): _true(all[i].spot.distance_to(other.spot) > 3.0, "two things on one spot: " + other.words); _true(all[i].drawn.distance_to(other.drawn) > UI.WIDE * 2.0, "%s lies on %s" % [all[i].words, other.words])
		for pin: Array in ui.pins().values(): _true(all[i].drawn.distance_to(pin[1]) > UI.WIDE + 22.0, all[i].words + " lies on a pin")
	var fish := func() -> Dictionary: return ui.things().filter(func(thing: Dictionary) -> bool: return thing.words.begins_with("Fish"))[0]
	var tap := func() -> void: ui.tap_book(map.get_global_transform() * fish.call().drawn)
	Game.flags.erase("mark"); tap.call(); _true(not fish.call().open and "later" in _note(), "without a rod it opens later: " + _note()); tap.call(); _true("mark" not in Game.flags, "a second tap takes the mark away")
	Game.flags.has_rod = true; tap.call(); _true(fish.call().open and " m away" in _note(), "with a rod it says how far: " + _note()); ui.get_node("Hud/Guide").look()
	_true(_flat(ui.get_node("Hud/Guide")._to, UI.place("fishing_beach")) < 1.0, "the star leads there"); map.get_node("Marks").queue_redraw(); await _shot("things"); Game.flags.erase("has_rod"); Game.flags.erase("mark")
	var look: LabelSettings = ui.get_node("Book/Page/Note").label_settings; for row: Dictionary in ui._map.things: for line: String in [ui._map.do % [row.words, "1840 m"], ui._map.later % row.words, "%s. %s" % [row.words, ui._map.place_click]]:
		_true(look.font.get_string_size(line, 0, -1, look.font_size).x < ui.get_node("Book/Page/Note").size.x, "too long for one line: " + line)
	var asked := []; var hear := func(what: String) -> void: asked.append(what)
	var beach := UI.place("fishing_beach"); Game.flags.has_rod = true; Game.flags.stove_lit = true; Game.flags.been_fishing_beach = [beach.x, beach.y, beach.z]
	var were := ui.asked.get_connections().map(func(one: Dictionary) -> Callable: return one.callable); for one: Callable in were: ui.asked.disconnect(one)
	ui.asked.connect(hear)
	tap.call(); _true("again" in _note() and asked.is_empty(), "where you have been, it says what the next tap does: " + _note()); tap.call(); _true(asked == ["place"], "and the next tap takes you there")
	ui.asked.disconnect(hear); for one: Callable in were: ui.asked.connect(one)
	for flag: String in ["stove_lit", "has_rod", "been_fishing_beach", "mark"]: Game.flags.erase(flag)
	var key := InputEventAction.new(); key.action = "jump"; key.pressed = true; Input.parse_input_event(key); await _wait(0.1)
	_true(ui.things().is_empty() and "Show" in ui.get_node("Book/Page/Things").text, "the jump key hides them"); _true(ui.pins().size() == 2 and ui.mode == "book", "house and bicycle stay"); await _shot("things_hidden")
	Settings.values.things = true; Settings.read(); _true(not Settings.values.things, "and it is remembered")
	key.pressed = false; Input.parse_input_event(key); ui.tap_book(ui.things_room().get_center()); _true(ui.things().size() == all.size() and ui.mode == "book", "a tap on the words brings them back"); ui.mode = "play"

func _again() -> void:
	Game.flags.erase("stove_lit"); ui.mode = "book"; await _wait(0.2); _true(ui.pins().bike[1].distance_to(ui.pins().home[1]) > 30.0, "two pins, not one on the other")
	await _tap("bike"); var there := bike.global_position; _true(Vector2(Game.flags.mark[0], Game.flags.mark[1]).distance_to(Vector2(there.x, there.z)) < 1.0, "a tap on it sends the star there"); _true("icycle" in _note(), "and says so: " + _note()); await _shot("map")
	ui.get_node("Hud/Guide").look(); _true(_flat(ui.get_node("Hud/Guide")._to, there) < 1.0, "the star knows")
	await _tap("bike"); _true(_flat(bike.global_position, player.global_position) < 60.0, "a second tap brings it, %.0f m away" % _flat(bike.global_position, player.global_position)); _true("eighbour" in _note(), "and says so: " + _note()); await _shot("brought")
	_true(Vector2(Game.flags.mark[0], Game.flags.mark[1]).distance_to(Vector2(bike.global_position.x, bike.global_position.z)) < 1.0, "the mark went with it")
	await _tap("bike") if _flat(bike.global_position, player.global_position) < 25.0 else await _wait(0.0)
	Game.flags.erase("mark"); await _tap("home"); _true("mark" in Game.flags and "home" not in _note(), "before the stove burns the star only leads home: " + _note()); await _tap("home"); _true("mark" not in Game.flags and ui.mode == "book", "and a second tap takes the mark away")
	Game.set_flag("stove_lit"); await _wait(0.3); while not Story.talk.is_empty(): Story.finish_talk(); await _wait(0.1)
	ui.mode = "book"; main.get_node("Moments")._busy = true; await _tap("home"); await _tap("home"); _true(ui.mode == "book" and "mark" not in Game.flags, "nobody leaves in the middle of a scene"); main.get_node("Moments")._busy = false
	var hour := Game.hour; await _tap("home"); await _shot("home_note"); await _tap("home"); await _wait(2.1); await _shot("home_dark"); await _wait(1.9)
	_true(_flat(player.global_position, UI.place("tara_ghar")) < 20.0 and _flat(bike.global_position, player.global_position) < 6.0, "you are at home, %s, and so is the bicycle, %s" % [player.global_position, bike.global_position])
	_true(ui.mode == "play" and not player.frozen and ui.get_node("Fade").color.a < 0.05 and "mark" not in Game.flags, "awake, free and without the mark (%s)" % ui.mode); _true(Game.hour > hour + 0.4, "it took a while"); await _shot("home")
	player.get_on(bike); player.get_off(); _true(player.global_position.y > 80.0, "and one can get on and off there")

## Tap a place where you have been twice and you are there. A place you have never seen you must find yourself.
func _trips() -> void:
	var temple := UI.place("temple"); var map: Control = ui.get_node("Book/Page/Map"); var tap := func(at: Vector3) -> void: ui.tap_book(map.get_global_transform() * ui._on_map(Vector2(at.x, at.z))); await _wait(0.1)
	_put(Vector2(430, -300)); ui._seen.fill(Color.BLACK); Game.flags.erase("been_temple"); ui.mode = "book"; await _wait(0.2); await tap.call(temple); _true("again" not in _note(), "a place where you have not been only gets the star: " + _note())
	await tap.call(temple); _true("mark" not in Game.flags and ui.mode == "book", "and the second tap takes the mark away")
	ui.mode = "play"; _put(Vector2(temple.x + 14.0, temple.z + 9.0)); await _wait(0.5)
	while ui.get_node("Hud/Place").modulate.a > 0.0: await _wait(0.2)          # one name at a time
	await _wait(1.0); var was := player.global_position; _put(Vector2(430, -300)); ui.mode = "book"; await _wait(0.2)
	await tap.call(temple); _true("again" in _note(), "one you know says what the next tap does: " + _note()); await _shot("trip_note")
	await tap.call(UI.place("market")); _true(ui._marked(Vector2(UI.place("market").x, UI.place("market").z)), "a tap on another place moves the mark and does not send you off"); await tap.call(temple); await tap.call(temple); await _wait(4.0)
	_true(_flat(player.global_position, was) < 1.0 and absf(player.global_position.y - was.y) < 0.6 and _flat(bike.global_position, was) < 30.0, "you stand where you stood, %s, not %s, the bicycle %.0f m from you" % [was, player.global_position, _flat(bike.global_position, was)])
	_true(ui.mode == "play" and not player.frozen and ui.get_node("Fade").color.a < 0.05 and "mark" not in Game.flags, "awake, free and without the mark (%s)" % ui.mode); await _shot("trip")
	var space := main.get_world_3d().direct_space_state; ui._seen.fill(Color.WHITE)
	for home: Dictionary in Ground.world.homes:
		if home.id not in ui._map.names: continue
		var spot := ui.stood(Vector2(home.x, home.z)); player.put(spot + Vector3.UP * 0.3, 0.0); await _wait(0.4); var here := player.global_position; _true(_flat(here, Vector3(home.x, 0, home.z)) < 30.0 and Ground.water_depth(here.x, here.z) < 0.1, "%s: on dry ground near the house, %s" % [home.id, here])
		var ask := PhysicsShapeQueryParameters3D.new(); ask.shape = CapsuleShape3D.new(); ask.shape.radius = 0.28; ask.shape.height = 1.4; ask.transform.origin = here + Vector3.UP * 0.95; ask.collision_mask = 1; _true(space.intersect_shape(ask, 1).is_empty(), "%s: and in nothing" % home.id)

## From all over the valley, on the roads and far from them: it stands free, on dry ground, where one can walk to.
func _everywhere() -> void:
	var space := main.get_world_3d().direct_space_state; var longest := 0.0
	for at: Vector2 in FAR:
		_put(at); await _wait(0.25); var from := player.global_position; var took := Time.get_ticks_usec(); main.fetch_bike(); var ms := (Time.get_ticks_usec() - took) / 1000.0; await _wait(0.6)
		var b := bike.global_position; longest = maxf(longest, _flat(b, from)); _true(absf(b.y - Ways.height(b.x, b.z)) < 0.6 and Ground.water_depth(b.x, b.z) < 0.1, "from %s it stands on dry ground, not at %s" % [at, b])
		var ask := PhysicsShapeQueryParameters3D.new(); ask.shape = CapsuleShape3D.new(); ask.shape.radius = 0.28; ask.shape.height = 1.4; ask.transform.origin = b + Vector3.UP * 0.95; ask.collision_mask = 1; _true(space.intersect_shape(ask, 1).is_empty(), "from %s it stands in nothing" % at)
		_true(Guide.dry(from, b), "from %s no river between, %s" % [at, b]); _true(ms < 60.0, "and that took %.0f ms" % ms)
	print("furthest away: %.0f m" % longest)

func _falls() -> void:
	_put(Vector2(-84, 134)); await _wait(0.3); bike.global_position.y -= 40.0; await _wait(1.5); _true(absf(bike.global_position.y - Ways.height(bike.global_position.x, bike.global_position.z)) < 0.6 and _flat(bike.global_position, player.global_position) < 60.0, "a bicycle under the ground comes back, %s" % bike.global_position)
	player.global_position.y -= 40.0; await _wait(1.5); _true(player.global_position.y > Ways.height(player.global_position.x, player.global_position.z) - 0.6 and _flat(player.global_position, Vector3(-84, 0, 134)) < 60.0, "and so do you, %s" % player.global_position)
	player.get_on(bike); bike.global_position.y -= 40.0; await _wait(1.5); _true(player.bike == bike and bike.global_position.y > Ways.height(bike.global_position.x, bike.global_position.z) - 0.6, "and both together, %s" % bike.global_position); player.get_off()

func _morning() -> void:
	_put(Vector2(-300, 380)); await _wait(0.2); main.fetch_bike(); player.put(UI.place("tara_ghar") + Vector3(-8, 0.3, 6), 0.0); await _wait(0.2); Story.moment.emit("sleep"); await _wait(6.0)
	while not Story.talk.is_empty(): Story.finish_talk(); await _wait(0.1)
	_true(_flat(bike.global_position, UI.place("tara_ghar")) < 20.0, "in the morning it stands beside your door, %s" % bike.global_position)
	var spot := UI.place("tara_ghar") + Vector3(-12, 0, 14); main.place_bike(Vector3(spot.x, Ways.height(spot.x, spot.z) + 0.1, spot.z), 0.0); await _wait(0.3); Story.moment.emit("sleep"); await _wait(6.0)
	while not Story.talk.is_empty(): Story.finish_talk(); await _wait(0.1)
	_true(_flat(bike.global_position, spot) < 2.0, "but left in the yard it stays where you left it, %s" % bike.global_position)
	Game.hour = 10.0; var now := Bed.now(); var day := Game.day; Story.moment.emit("sleep"); await _wait(6.0); while not Story.talk.is_empty(): Story.finish_talk(); await _wait(0.1)
	_true(Game.day == day + 1 and Bed.now() > now, "who sleeps at ten in the morning wakes on the next one, and nothing in the field gets younger")

func _names() -> void:
	var words: Label = ui.get_node("Hud/Place"); Game.flags.erase("been_telescope"); var at := UI.place("telescope"); _put(Vector2(at.x + 12.0, at.z)); await _wait(2.0)
	_true("telescope" in words.text and words.text[0] == "T" and words.modulate.a > 0.5, "the first time a place says its name: '%s'" % words.text); await _shot("name"); await _wait(5.0); _true(words.modulate.a < 0.05, "and is quiet again")
	_put(Vector2(-20, 700)); await _wait(1.0); words.text = ""; _put(Vector2(at.x + 12.0, at.z)); await _wait(1.5); _true(words.text == "", "only the first time")

func _night() -> void:
	var lamp: SpotLight3D = bike.get_node("Body/Lamp"); Game.hour = 12.0; await _wait(1.5); _true(not lamp.visible, "no lamp by day")
	Game.hour = 21.0; _put(Vector2(-84, 134)); await _wait(0.2); main.fetch_bike(); await _wait(1.5); var parked := lamp.light_energy; _true(lamp.visible and parked > 0.1, "it burns at night, on its stand too"); player.get_on(bike); await _wait(1.5); _true(lamp.light_energy > parked, "brighter when you ride"); await _shot("night"); player.get_off(); var back := bike.global_basis.z; player.put(bike.global_position + back * 7.0 + bike.global_basis.x * 5.0 + Vector3.UP * 0.4, bike.rotation.y + 0.6); await _wait(1.5); await _shot("night_parked")

func _bell() -> void:
	Game.hour = 12.0; await _wait(0.5); var who: Person = main.get_node("People").villagers.filter(func(one: Person) -> bool: return one.visible and one.steps.is_empty() and one.pose.get_slice(" ", 0) not in ["nap", "lie"])[0]
	var at := who.global_position + who.global_basis.x * 9.0; _put(Vector2(at.x, at.z)); var way := who.global_position - player.global_position; main.place_bike(player.global_position, atan2(-way.x, -way.z)); player.get_on(bike); who._greeted = Game.day; await _wait(0.5); player.ring(); await _wait(0.2)
	_true(who.pose.begins_with("wave") and who.look_at_point != null, "%s looks up and waves when you ring (%s)" % [who.who, who.pose]); await _shot("bell"); await _wait(4.0); _true(not who.pose.begins_with("wave"), "and goes on")

func _press(action: String) -> void:
	for down: bool in [true, false]: var e := InputEventAction.new(); e.action = action; e.pressed = down; Input.parse_input_event(e); await _wait(0.1)

## Pausing or looking at the map in the wrong moment: nobody speaks to a wall, and a scene keeps you until it is over.
func _interrupted() -> void:
	if player.bike: player.get_off()
	ui.mode = "play"; Story.start(); var free := func() -> bool: return ui.mode == "play" and not player.frozen and not ui.get_node("Talk").visible
	for page: String in ["pause", "notebook"]:
		await _press(page); _true(ui.mode in ["menu", "book"], "%s opens" % page); Story.say("kanchha_gift"); await _wait(0.2)
		if ui.mode == "menu": await _press(page)
		_true(ui.mode == "talk", "whoever began to speak during %s can be heard to the end (%s)" % [page, ui.mode])
		for i in 8: await _press("use"); await _wait(0.1)
		_true(free.call(), "and then you walk on (%s)" % ui.mode); if not free.call(): ui.mode = "talk"; Story.finish_talk()
	player.frozen = true; await _press("notebook"); _true(ui.mode == "play", "no notebook in a scene"); ui.mode = "play"
	player.frozen = true; await _press("pause"); await _press("pause"); _true(ui.mode == "play" and player.frozen, "after a pause the scene still holds you")
	await _press("pause"); main.get_node("Moments")._over(); await _press("pause"); _true(free.call(), "and when it ended in between, you are free")
	Game.set_flag("stove_lit"); ui.mode = "book"; ui.asked.emit("home"); await _wait(0.2); await _press("pause"); await _wait(2.5); await _press("pause"); await _wait(0.5); _true(free.call(), "home during a pause, and free")

## Going on with a saved game: what is in the bag is not news, and a dinner that was not finished is still in the bag.
func _kept() -> void:
	var toasts := ui.get_node("Hud/Toasts"); var state := Game.now(); state.items = {"radish": 5, "rice": 1, "lentils": 1}; state.flags.cooked = false; state.flags.step = "live"; Game.be(state); main.put_back(); await _wait(0.2)
	Game.take("radish"); var said: String = toasts.get_child(-1).text; _true(said == "-1 radish", "one radish less is one less, not '%s'" % said)
	Story.run(Story.rule("kitchen_hearth").do); await _wait(1.2); var half := Game.now(); _true(half.items.rice == 1 or Game.has_flag("cooked"), "the rice is not gone before the dinner is there")
	_true(player.frozen, "and you stay with the pot"); await _wait(3.0); _true(Game.has_flag("cooked") and Game.count("rice") == 0 and Game.count("lentils") == 0 and not player.frozen, "then it is eaten (%s, frozen %s)" % [Game.items, player.frozen])

## A scene may put you on a seat. When it is over you stand up and walk away, also if the game was closed meanwhile.
func _seats() -> void:
	for id: String in ["star_seat", "front_step", "star_view"]:
		main.get_node("Moments")._seat(id, Vector3.ZERO); await _wait(0.3); var there := player.global_position; player.stand_up(true); await _wait(0.5); var most := 0.0
		for i in 8:
			player.put(there, i * PI / 4.0); await _wait(0.3); var from := player.global_position; Input.action_press("forward"); await _wait(1.0); Input.action_release("forward"); most = maxf(most, _flat(from, player.global_position))
		_true(most > 0.9 and absf(player.global_position.y - there.y) < 3.0, "from %s you can walk away (%.1f m in a second)" % [id, most])

## Who calls you while you read or speak waits until you can hear it.
func _called() -> void:
	Game.hour = 10.0; Game.loaded.emit(); await _wait(0.3); var hajurba: Person = main.get_node("People").villagers.filter(func(one: Person) -> bool: return one.who == "hajurba")[0]
	ui.mode = "book"; player.put(hajurba.global_position + hajurba.global_basis.z * -3.0 + Vector3.UP * 0.2, 0.0); for flag: String in ["met_hajurba", "called_hajurba"]: Game.flags.erase(flag)
	await _wait(0.5); _true(not Game.has_flag("called_hajurba"), "nobody calls into your book"); ui.mode = "play"; await _wait(0.3)
	_true(Game.has_flag("called_hajurba") and ui.line.text == Story.called.hajurba and ui.get_node("Talk").visible, "but when you look up: " + ui.line.text)
