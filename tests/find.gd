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
var map: Control                    ## the map on the tablet

func _ready() -> void:
	Game.save_path = "user://find_save_%d" % OS.get_process_id(); Settings.path = Game.save_path + ".cfg"; Main.fresh = true; shots = "shots" in OS.get_cmdline_user_args()
	if "phone" in OS.get_cmdline_user_args(): Touch.on = true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	main = load("res://scenes/main.tscn").instantiate(); add_child(main); ui = main.ui; player = main.player; bike = main.bike
	while ui.mode != "letter": await get_tree().process_frame
	for i in 2: ui.closed.emit()
	await _wait(1.0); Game.weather = "clear"; Game.clock_runs = false; Game.hour = 12.0
	_lines(); await _pins(); await _things(); await _again(); await _trips(); await _everywhere(); await _falls(); await _morning(); await _names(); await _night(); await _bell(); await _interrupted(); await _kept(); await _seats(); await _called()
	print("FIND ", "PASS" if wrong == 0 else "FAIL: %d things wrong" % wrong)
	for ending: String in ["", ".bak", ".tmp", ".cfg"]: DirAccess.remove_absolute(Game.save_path + ending)
	get_tree().quit(1 if wrong else 0)

## A Control without a size is not drawn once its corner is off the glass: so the way was missing on both maps.
func _lines() -> void:
	for sheet: MapSheet in [ui.get_node("Hud/Minimap/Glass/Sheet"), ui.tablet.screen.get_node("Map/Sheet")]: _true(sheet.get_node("Way") is Node2D, "the way on a map may lie anywhere")

func _true(ok: bool, what: String) -> void: if not ok: wrong += 1; print("WRONG: ", what)
func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout
func _flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
func _put(at: Vector2) -> void: player.put(Vector3(at.x, Ways.height(at.x, at.y) + 0.2, at.y), 0.0)
func _shot(what: String) -> void: if shots: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://build/shots/find_%s.png" % what)
## One place on the large map: its card, and the buttons on it.
func _open() -> void: ui.mode = "play"; await _wait(0.1); map = ui.tablet.screen.get_node("Map"); map._press("", false); ui.tablet.open("map"); await _wait(0.1)
func _find(id: String) -> bool: map.choose({}); map.find(id); return not map.chosen.is_empty()
func _way() -> void: map.get_node("Card/Rows/Buttons/Way").pressed.emit()
func _there() -> void: map.get_node("Card/Rows/Buttons/Go").pressed.emit()
func _goes() -> String: var go: Button = map.get_node("Card/Rows/Buttons/Go"); return go.text if go.visible else ""
func _said() -> String: return map.get_node("Card/Rows/Head/Name").text + " / " + map.get_node("Card/Rows/Line").text
func _marks(at: Vector3) -> bool: return Game.flags.get("mark", []) != [] and Vector2(Game.flags.mark[0], Game.flags.mark[1]).distance_to(Vector2(at.x, at.z)) < 1.0

func _pins() -> void:
	var guide: Guide = ui.get_node("Hud/Guide"); await _wait(0.2); var all := guide.around()
	_true("bike" not in all, "no sign for the bicycle you sit on"); _true("home" not in all and "goal" in all, "today's goal is the house: one sign, not two"); guide._wait = 1.0; guide.goal = Vector3.INF; _true("home" in guide.around(), "the house is on the small map")
	player.get_off(); await _wait(0.2); _true("bike" in guide.around(), "it is there as soon as you get off")
	_put(Vector2(-84, 134)); await _wait(0.3); var glass := Rect2(Vector2.ZERO, guide.pins.size); all = guide.around(); var off: Vector2 = all.bike - glass.size / 2.0
	_true(glass.grow(-20.0).has_point(all.bike) and maxf(absf(off.x), absf(off.y)) > glass.size.x * 0.35, "far away it waits at the edge of the small map (%s of %s)" % [off, glass.size]); for one: String in all: for other: String in all: _true(one == other or one == "mark" or other == "mark" or all[one].distance_to(all[other]) > 33.0, "%s lies on %s" % [one, other]); await _shot("small")

## What one can do has a chip of its own on the big map: open, or pale as the story says.
func _things() -> void:
	await _open(); map._press("Things", true); var all: Array = map._points.filter(func(one: Dictionary) -> bool: return "thing" in one); _true(all.size() == ui._map.things.size() and all.all(map._shows), "all things to do are there (%d of %d)" % [all.size(), ui._map.things.size()])
	for one: Dictionary in all: _true(one.spot != Vector2.ZERO and one.icon != "" and ResourceLoader.exists("res://art/ui/icons/%s.svg" % one.icon), "a place and a picture for: " + one.name); for other: Dictionary in all: _true(one == other or one.spot.distance_to(other.spot) > 3.0, "two things on one spot: " + other.name)
	for one: Dictionary in map._points: _true(one.icon == "" or ResourceLoader.exists("res://art/ui/icons/%s.svg" % one.icon), "a picture for " + one.name)
	var fish := func() -> Dictionary: return map._points.filter(func(one: Dictionary) -> bool: return one.id == "fishing_beach")[0]
	Game.flags.erase("mark"); map.choose(fish.call()); _true(not map.chosen.open and "later" in _said(), "without a rod it opens later: " + _said()); map._press("Things", false); _true(not map._shows(fish.call()), "and it is not among the places you can go to")
	Game.flags.has_rod = true; await _open(); map.choose(fish.call()); _true(map.chosen.open and " m" in map.get_node("Card/Rows/Head/Far").text and map._shows(map.chosen), "with a rod it says how far: " + map.get_node("Card/Rows/Head/Far").text); _way(); ui.get_node("Hud/Guide").look()
	_true(_flat(ui.get_node("Hud/Guide")._to, UI.place("fishing_beach")) < 1.0 and map._way.size() > 2, "the star leads there, and the way lies on the map"); await _shot("things"); _way(); _true(not Game.flags.get("mark") and map._way != PackedVector2Array(), "Stop takes the mark away, and the way goes to today's goal")
	var asked := []; var hear := func(what: String) -> void: asked.append(what)
	var beach := UI.place("fishing_beach"); _true(_goes() == "", "where you have not been you must go yourself"); Game.flags.stove_lit = true; Game.flags.been_fishing_beach = [beach.x, beach.y, beach.z]
	var were := ui.asked.get_connections().map(func(one: Dictionary) -> Callable: return one.callable); for one: Callable in were: ui.asked.disconnect(one)
	ui.asked.connect(hear); map.choose(fish.call()); _true(_goes() == ui._map.there, "where you have been there is a short way: " + _goes()); _there(); _true(asked == ["place"] and _marks(beach), "and it takes you there")
	ui.asked.disconnect(hear); for one: Callable in were: ui.asked.connect(one)
	for flag: String in ["stove_lit", "has_rod", "been_fishing_beach", "mark"]: Game.flags.erase(flag)
	ui.mode = "play"

func _again() -> void:
	Game.flags.erase("stove_lit"); await _open(); _true(_find("bike") and _find("tara_ghar"), "house and bicycle are on the map"); _find("bike"); _way()
	var there := bike.global_position; _true(_marks(there), "Show me the way sends the star to the bicycle"); await _shot("map")
	ui.get_node("Hud/Guide").look(); _true(_flat(ui.get_node("Hud/Guide")._to, there) < 1.0, "the star knows")
	_true(_goes() == ui._map.bring, "and a neighbour can bring it: " + _goes()); _there(); _true(_flat(bike.global_position, player.global_position) < 60.0, "there it is, %.0f m away" % _flat(bike.global_position, player.global_position)); _true("eighbour" in _said(), "and the card says so: " + _said()); await _shot("brought")
	_true(not Game.flags.get("mark") and map.chosen.spot.distance_to(Vector2(bike.global_position.x, bike.global_position.z)) < 1.0, "the card went with it")
	_find("tara_ghar"); _true(_goes() == "", "before the stove burns the star only leads home"); _way(); _true(_marks(UI.place("tara_ghar")) or "goal" in map.chosen, "it does"); Game.flags.erase("mark")
	Game.set_flag("stove_lit"); await _wait(0.3); while not Story.talk.is_empty(): Story.finish_talk(); await _wait(0.1)
	main.get_node("Moments")._busy = true; await _open(); _find("tara_ghar"); _true(_goes() == "", "nobody leaves in the middle of a scene"); main.get_node("Moments")._busy = false
	var hour := Game.hour; await _open(); _find("tara_ghar"); _true(_goes() == ui._map.home, "afterwards one can: " + _goes()); await _shot("home_note"); _there(); await _wait(2.1); await _shot("home_dark"); await _wait(1.9)
	_true(_flat(player.global_position, UI.place("tara_ghar")) < 20.0 and _flat(bike.global_position, player.global_position) < 6.0, "you are at home, %s, and so is the bicycle, %s" % [player.global_position, bike.global_position])
	_true(ui.mode == "play" and not player.frozen and ui.get_node("Fade").color.a < 0.05 and "mark" not in Game.flags, "awake, free and without the mark (%s)" % ui.mode); _true(Game.hour > hour + 0.4, "it took a while"); await _shot("home")
	player.get_on(bike); player.get_off(); _true(player.global_position.y > 80.0, "and one can get on and off there")

## Tap a place where you have been twice and you are there. A place you have never seen you must find yourself.
func _trips() -> void:
	var temple := UI.place("temple")
	_put(Vector2(430, -300)); ui._seen.fill(Color.BLACK); Game.flags.erase("been_temple"); await _open(); _true(_find("temple") and _goes() == "", "a place where you have not been only gets the star"); _true(not _find("kiln") and not _find("cave"), "and what you have never seen is not on the map")
	ui.mode = "play"; _put(Vector2(temple.x + 14.0, temple.z + 9.0)); await _wait(0.5)
	while ui.get_node("Hud/Place").modulate.a > 0.0: await _wait(0.2)          # one name at a time
	await _wait(1.0); var was := player.global_position; _put(Vector2(430, -300)); await _open()
	_find("temple"); _true(_goes() == ui._map.there, "one you know has a short way: " + _goes()); await _shot("trip_note"); _there(); await _wait(4.0)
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
		await _press(page); _true(ui.mode in ["menu", "tablet"], "%s opens" % page); Story.say("kanchha_gift"); await _wait(0.2)
		if ui.mode == "menu": await _press(page)
		_true(ui.mode == "talk", "whoever began to speak during %s can be heard to the end (%s)" % [page, ui.mode])
		for i in 8: await _press("use"); await _wait(0.1)
		_true(free.call(), "and then you walk on (%s)" % ui.mode); if not free.call(): ui.mode = "talk"; Story.finish_talk()
	player.frozen = true; await _press("notebook"); _true(ui.mode == "play", "no tablet in a scene"); ui.mode = "play"
	player.frozen = true; await _press("pause"); await _press("pause"); _true(ui.mode == "play" and player.frozen, "after a pause the scene still holds you")
	await _press("pause"); main.get_node("Moments")._over(); await _press("pause"); _true(free.call(), "and when it ended in between, you are free")
	Game.set_flag("stove_lit"); ui.mode = "tablet"; ui.asked.emit("home"); await _wait(0.2); await _press("pause"); await _wait(2.5); await _press("pause"); await _wait(0.5); _true(free.call(), "home during a pause, and free")

## Going on with a saved game: what is in the bag is not news, and a dinner that was not finished is still in the bag.
func _kept() -> void:
	var toasts := ui.get_node("Hud/Toasts"); var state := Game.now(); state.items = {"radish": 5, "rice": 1, "lentils": 1}; state.flags.cooked = false; state.flags.step = "live"; Game.be(state); main.put_back(); await _wait(0.2)
	Game.take("radish"); var said: String = toasts.get_child(-1).find_children("*", "Label", true, false)[0].text; _true(said == "-1 radish", "one radish less is one less, not '%s'" % said)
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
	ui.mode = "tablet"; player.put(hajurba.global_position + hajurba.global_basis.z * -3.0 + Vector3.UP * 0.2, 0.0); for flag: String in ["met_hajurba", "called_hajurba"]: Game.flags.erase(flag)
	await _wait(0.5); _true(not Game.has_flag("called_hajurba"), "nobody calls while you look at the tablet"); ui.mode = "play"; await _wait(0.3)
	_true(Game.has_flag("called_hajurba") and ui.line.text == Story.called.hajurba and ui.get_node("Talk").visible, "but when you look up: " + ui.line.text)
