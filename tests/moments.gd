extends Node
## Plays the big scenes of scripts/moments.gd one after the other in the real game: each must end by itself, change what it should and set you free.
## Run: "$GODOT" --headless --fixed-fps 60 --path . res://tests/moments.tscn          (with -- home shots: only that one, with pictures in build/shots)

var main: Main
var wrong := 0
var shots := false
var _name := ""

func _ready() -> void:
	Game.save_path = "user://moments_save_%d" % OS.get_process_id();          # several run side by side
	Settings.path = Game.save_path + ".cfg"; Main.fresh = true; Photos.album = "user://test_photos/"; Photos.gallery = Photos.album + "gallery/"
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	while main.ui.mode != "letter": await get_tree().process_frame
	for i in 2: main.ui.closed.emit()          # his letter, then the one from the cat
	await _wait(1.0); main.player.get_off(); Game.weather = "clear"
	for flag: String in ["door_fell", "stove_lit", "room_living", "room_kitchen", "room_bedroom", "room_nook", "met_hajurba", "met_maya", "saw_gift", "saw_clapper", "saw_cat_wall"]: Game.flags[flag] = true
	var only: Array = Array(OS.get_cmdline_user_args()).filter(func(word: String) -> bool: return word != "moments"); shots = "shots" in only
	for scene: String in ["telescope", "echo", "storm", "colour", "last_lamp", "home", "dream", "new_year", "new_year_true", "cat", "race", "bus", "star"]:
		if only.size() > (1 if shots else 0) and scene not in only: continue
		_name = scene; print(scene); await _until_said(""); await call("_" + scene)
		await _until(func() -> bool: return not main.get_node("Moments")._busy and main.ui.mode == "play" and not main.player.frozen, 20.0, scene + " ends and you are free")
	print("MOMENTS ", "PASS" if wrong == 0 else "FAIL: %d things wrong" % wrong)
	for ending: String in ["", ".bak", ".tmp", ".cfg"]: DirAccess.remove_absolute(Game.save_path + ending)
	get_tree().quit(1 if wrong else 0)

func _telescope() -> void:
	Game.hour = 17.0; Story.moment.emit("telescope"); await _wait(3.0); await _shot("a"); await _wait(9.5); await _shot("b"); await _until_said("telescope_done")
	_true(106 in Game.lamps, "lamp 106")

func _echo() -> void: Story.moment.emit("echo"); await _wait(7.5); await _until_said(""); _true(47 in Game.lamps, "lamp 47")

func _storm() -> void:
	_step("storm"); main.player.put(Vector3(328.5, 81.5, 113.5), 0.0); Game.hour = 18.6
	await _until(func() -> bool: return Game.has_flag("storm_on"), 3.0, "the storm comes in the evening, at home"); await _wait(3.0); await _until_said("")
	_true(Game.weather == "rain", "it rains"); await _wait(1.0)
	var cat: Kitler = main.get_node("People/Kitler"); _true(cat.visible and cat.global_position.distance_to(main.get_node("Moments/Nook").global_position) < 0.5, "Kitler sleeps in the nook, at %s" % cat.global_position)
	main.player.put(Vector3(326.6, 84.9, 111.2), PI / 2); main.player.pitch = -0.25; await _wait(0.5); await _shot("nook")
	Game.set_flag("after_storm"); main.player.put(Vector3(316, 81, 100), 0.0); await _wait(1.5); _true(not cat.visible, "and is gone in the morning"); Game.weather = "clear"

func _colour() -> void:
	Game.hour = 11.0; var who: Person = main.get_node("People").villagers.filter(func(one: Person) -> bool: return one.who == "maya")[0]
	var thing := Interactable.new(); who.add_child(thing); main.player.put(who.global_position + who.global_basis.z * 2.2 + Vector3.UP * 0.2, who.rotation.y); await _wait(0.3)
	main.get_node("Moments").play("colour", thing); await _wait(0.4); await _shot("puff"); await _wait(1.5); await _shot("after"); thing.queue_free()

func _last_lamp() -> void:
	Game.lamps = range(1, 108); Game.loaded.emit(); _step("last_lamp"); Game.hour = 18.2; Game.set_flag("eve_ready"); main.player.put(Vector3(328.0, 81.5, 112.6), 0.0)
	Story.moment.emit("last_lamp"); await _until_said(""); await _wait(2.5); await _shot("lit"); await _wait(6.5); await _shot("roof"); await _wait(3.0); await _until_said(""); await _wait(2.5)
	_true(108 in Game.lamps and Story.step.id == "day_1", "all 108, and the five days begin (%s)" % Story.step.id)
	await _until(func() -> bool: return not main.get_node("Moments")._busy, 10.0, "over"); await _hold("jump", 0.1); await _until(func() -> bool: return main.player.seat == null, 8.0, "you climb down"); await _wait(0.3); var foot := main.player.global_position; var far := 0.0
	for turn in 8: main.player.yaw = turn * PI / 4.0; await _hold("forward", 0.6); far = maxf(far, main.player.global_position.distance_to(foot))
	_true(far > 1.0, "and walk away: %.2f m, not stuck in the ladder" % far)

func _home() -> void:
	_step("doorstep"); Game.hour = 18.0; main.player.put(Vector3(322.5, 81, 109.2), 0.0)
	Story.moment.emit("home"); await _wait(6.0); await _shot("a"); await _until_said("he_came_not"); await _wait(14.0); await _shot("b"); await _wait(12.0); await _shot("c"); await _wait(12.0); await _shot("d")
	await _until(func() -> bool: return Game.has_flag("he_came"), 60.0, "he has come home"); await _until_said("")
	await _wait(6.0); var cat: Kitler = main.get_node("People/Kitler"); _true(cat.visible and cat.global_position.distance_to(main.get_node("Moments/Bowl").global_position) < 1.0, "he sits at his empty bowl, at %s" % cat.global_position)
	_true(main.get_node("Moments/Star").global_position.y > 100.0, "the star hangs over the house")

## On her first day nobody has to sleep first: ten quiet seconds after the door has fallen, and not before.
## It has to begin by itself, so it needs the word that stands for the date: bash tools/test.sh moments-dream
func _dream_at_home() -> void:
	var before := Game.now(); Game.reset(); Story.start(); Game.loaded.emit(); main.player.put(Vector3(322.5, 81, 109.2), 0.0)
	await _wait(13.0); _true(not Game.dreaming and Story.talk != Story.talks.dream, "no dream before she has knocked")
	Story.use(main.find_children("*", "Interactable", true, false).filter(func(one: Interactable) -> bool: return one.id == "front_door")[0]); await _until_said(""); await _until(func() -> bool: return Story.talk == Story.talks.kanchha_welcome, 5.0, "Kanchha welcomes her first"); await _until_said("")
	var since := Time.get_ticks_msec(); await _until(func() -> bool: return Story.talk == Story.talks.dream, 25.0, "then her eyes fall shut"); print("asleep after %.1f s" % ((Time.get_ticks_msec() - since) / 1000.0)); await _until_said("")
	await _until(func() -> bool: return main.ui.mode == "letter", 12.0, "the letter of the dream"); main.ui.closed.emit(); await _wait(6.0); await _until_said("")
	await _until(func() -> bool: return Story.talk == Story.talks.b_light, 60.0, "one light is missing"); await _until_said("")
	await _until(func() -> bool: return Story.talk == Story.talks.b_comes, 60.0, "he comes"); await _until_said("")
	await _until(func() -> bool: return Story.talk == Story.talks.b_topi, 60.0, "the topi"); await _until_said("")
	await _until(func() -> bool: return Story.talk == Story.talks.dream_over, 60.0, "she wakes up"); await _until_said("")
	await _until(func() -> bool: return main.ui.mode == "letter", 5.0, "paper in her hand"); await _shot("home_paper"); main.ui.closed.emit(); await _wait(1.0); await _shot("home_awake")
	_true(Game.day == 1 and Story.step.id == "fire" and Game.lamps.is_empty() and Game.has_flag("dreamt"), "day 1, and the stove is still cold: day %d, %s" % [Game.day, Story.step.id])
	_true(main.find_children("*", "Interactable", true, false).any(func(one: Interactable) -> bool: return one.id == "hang_door"), "the door lies where it fell")
	await _wait(12.0); _true(Story.talk.is_empty() and not Game.dreaming, "it comes only once")
	main.get_node("Moments")._calm = 0; Game.be(before)

## On New Year's Day she dreams the end, in the middle of the story and on her bicycle, and everything is as it was afterwards, also in the file.
func _dream() -> void:
	if "dream" in OS.get_cmdline_user_args(): await _dream_at_home()
	_true(Moments.is_new_year({"month": 1, "day": 1}) and not Moments.is_new_year({"month": 12, "day": 31}) and not Moments.is_new_year({"month": 1, "day": 8}), "only in the first week of January")
	_step("race"); Game.lamps = range(1, 24); Game.day = 5; Game.hour = 10.0; for flag: String in ["dreamt", "he_came", "he_is_home", "new_year", "year_ends", "cat_topi", "b_came"]: Game.flags.erase(flag)
	Game.set_flag("season", "autumn"); Game.items = {"log": 2}; Game.loaded.emit(); main.player.put(Ground.on(-84.0, 134.0) + Vector3.UP * 0.1, 0.4); main.place_bike(main.player.global_position, 0.4); main.player.get_on(main.bike); await _wait(1.0); await _until_said("")
	var there := main.bike.global_position; var kitler: Kitler = main.get_node("Moments").kitler; var him: Person = main.get_node("People/Bhupas"); var saw_cat := kitler.visible
	if "dream" in OS.get_cmdline_user_args(): main.get_node("Moments")._calm = 30; main.player.frozen = true; await _wait(1.2); _true(not Moments._busy, "it never begins while she falls asleep or is brought somewhere"); main.player.frozen = false
	Story.moment.emit("dream"); await _until(func() -> bool: return Story.talk == Story.talks.dream, 5.0, "her eyes fall shut"); await _shot("sleepy"); await _until_said("")
	await _until(func() -> bool: return main.ui.mode == "letter", 12.0, "the letter of the dream"); _true(Game.lamps.size() == 108 and Game.flags.season == "winter", "every lamp burns in the dream"); main.ui.closed.emit(); await _wait(6.0); await _shot("roof"); await _until_said("")
	_true(FileAccess.open(Game.save_path, FileAccess.READ).get_var().lamps.size() == 23 and Game.save() == OK and FileAccess.open(Game.save_path, FileAccess.READ).get_var().lamps.size() == 23, "nothing of it is written down")
	for id: String in ["b_light", "b_comes", "b_topi"]:
		await _until(func() -> bool: return Story.talk == Story.talks[id], 45.0, "in the dream: " + id)
		if id == "b_comes": await _shot("comes"); _true(him.visible, "he is there")
		await _until_said("")
	await _wait(9.5); await _shot("card"); await _until(func() -> bool: return Story.talk == Story.talks.dream_over, 30.0, "she wakes up"); _true(FileAccess.open(Game.save_path, FileAccess.READ).get_var().flags.get("wakes", false), "the letter is still to come, also in the file"); await _shot("awake"); await _until_said("")
	await _until(func() -> bool: return main.ui.mode == "letter", 5.0, "paper in her hand"); await _wait(2.0); _true("only a dream" in main.ui.get_node("Letter/Sheet/Words").text, "and what it says"); await _shot("paper"); main.ui.closed.emit(); await _wait(1.0)
	_true(Game.lamps.size() == 23 and Story.step.id == "race" and Game.day == 5 and Game.items == {"log": 2} and Game.flags.season == "autumn" and absf(Game.hour - 10.0) < 0.5, "the story stands where it stood: %d lamps, %s, day %d, %.1f h" % [Game.lamps.size(), Story.step.id, Game.day, Game.hour])
	_true(main.player.bike != null and main.bike.global_position.distance_to(there) < 2.0, "she sits on her bicycle where she was"); _true(not Game.has_flag("new_year") and not Game.has_flag("b_came") and Game.has_flag("dreamt"), "only the dream is remembered")
	Game.set_flag("wakes"); await _until(func() -> bool: return Story.talk == Story.talks.dream_over, 5.0, "whoever closed the game before the letter was read"); await _until_said("")
	await _until(func() -> bool: return main.ui.mode == "letter", 5.0, "still gets it"); main.ui.closed.emit(); await _wait(4.0); _true(main.ui.mode == "play" and not main.player.frozen and Story.talk.is_empty(), "and only once")
	_true(not main.get_node("Moments/Wishes").visible and not main.get_node("Moments/Lantern").visible and not him.visible and not kitler._topi.visible and kitler.visible == saw_cat, "no paw, no lantern, nobody on the step, no topi")
	var kept: Dictionary = FileAccess.open(Game.save_path, FileAccess.READ).get_var(); _true(kept.flags.has("dreamt") and kept.lamps.size() == 23, "that is what is written down"); main.player.get_off()

func _new_year() -> void:
	Game.flags.erase("dreamt"); await _end_of_the_year("")

## As it is for whoever has dreamt it before: other words.
func _new_year_true() -> void:
	Game.set_flag("dreamt"); await _end_of_the_year("_true")

func _end_of_the_year(dreamt: String) -> void:
	Game.lamps = range(1, 109); Game.set_flag("new_year", false); Game.set_flag("he_came"); Game.set_flag("he_is_home"); Game.set_flag("season", "winter"); Game.set_flag("year_ends"); await _until_said(""); Game.loaded.emit(); Game.hour = 19.0; await _wait(1.0); await _until_said(""); _step("new_year"); var day := Game.day
	Story.moment.emit("new_year"); await _until(func() -> bool: return main.ui.mode == "letter", 8.0, "the last letter opens"); await _wait(2.0); await _shot("letter")
	var words: String = main.ui.get_node("Letter/Sheet/Words").text; _true(("asleep" if dreamt else "216 days") in words and not "{" in words, "it says what it should: " + words)
	main.ui.closed.emit(); await _wait(4.0); await _shot("roof"); var hat: Node3D = main.get_node("Moments").kitler._topi; _true(not hat.visible, "he has no topi yet"); await _wait(1.0); await _until_said("")
	for i in 4: await _wait(5.0); await _shot("rise_%d" % i)
	await _until(func() -> bool: return Story.talk == Story.talks["b_light" + dreamt], 12.0, "one light is missing"); await _until_said(""); var him: Person = main.get_node("People/Bhupas"); await _wait(7.0); await _shot("lantern")
	await _until(func() -> bool: return Story.talk == Story.talks["b_comes" + dreamt], 40.0, "he stands before you"); _true(him.visible and him.global_position.distance_to(main.player.global_position) < 4.0, "he is near: %s" % him.global_position); await _shot("comes"); await _until_said("cat_topi"); _true(hat.visible, "now he has"); await _wait(3.6); await _shot("topi")
	await _until(func() -> bool: return Story.talk == Story.talks.b_topi, 8.0, "whose topi it is"); await _until_said(""); await _wait(5.5); await _shot("beside"); await _wait(4.0); await _shot("card"); await _wait(10.5); await _shot("card_2")
	await _until(func() -> bool: return Story.talk == Story.talks.the_end, 40.0, "the last words"); await _until_said("new_year"); await _wait(1.0)
	_true(him.pose.begins_with("sit") and him.global_position.distance_to(main.get_node("People/Places/b_step").global_position) < 0.4, "he sits beside you: %s at %s" % [him.pose, him.global_position]); _true(not him.borrowed, "and has a day of his own")
	_true(Game.day == day + 1 and Game.hour < 1.0, "it is after midnight, on day %d at %.1f" % [Game.day - day, Game.hour]); _true(Story.step.id == "live", "the story is over: " + Story.step.id)
	var wishes: Node3D = main.get_node("Moments/Wishes"); _true(wishes.visible, "the paw stays in the sky"); Game.hour = 12.0; await _wait(1.0); _true(not wishes.visible, "but not at noon"); Game.hour = 22.0; await _wait(1.0); _true(wishes.visible, "and comes back at night"); await _shot("later")

## Wherever he lives now, at every hour.
func _cat() -> void:
	_step("live"); Game.set_flag("he_came"); Game.set_flag("he_is_home"); Game.set_flag("room_nook"); await _until_said(""); var cat: Kitler = main.get_node("People/Kitler"); var places := {}
	for hour: float in [6.0, 9.0, 12.0, 15.0, 19.0, 22.0]:
		Game.hour = hour; main.player.put(Vector3(316, 81, 98), 0.0); await _wait(1.3); places[main.get_node("Moments")._cat_at] = true; _true(cat.visible, "he is somewhere at %d" % hour)
		if shots:
			main.player.put(cat.global_position + cat.global_basis * Vector3(0.9, 0.1, -1.6), 0.0); var to := main.player.global_position.direction_to(cat.global_position); main.player.yaw = atan2(-to.x, -to.z); main.player.pitch = -0.7; await _wait(0.4); await _shot("%02d" % hour)
	_true(places.size() == 5, "five favourite places: %s" % [places.keys()])

func _race() -> void:
	await _until_said(""); Game.hour = 10.0; Game.set_flag("passenger_fed"); Story.moment.emit("race"); await _wait(5.6); await _shot("start"); var bike: Bike = main.bike
	var line: PackedVector3Array = main.get_node("Moments")._road(226, 120, 0.9); var at := 1; var shot := false; Input.action_press("forward")
	for i in 60 * 90:
		await get_tree().physics_frame
		while at < line.size() - 1 and bike.global_position.distance_to(line[at]) < 9.0: at += 1
		var to := bike.to_local(line[at]); var turn := clampf(-atan2(to.x, -to.z) * 2.0, -1.0, 1.0)
		for side: Array in [["left", turn], ["right", -turn]]: Input.action_press(side[0], maxf(side[1], 0.0))
		if at > 40 and not shot: shot = true; await _shot("middle")
		if at > 97: Input.action_release("forward"); Input.action_press("back")
		if Story.talk in [Story.talks.race_won, Story.talks.race_lost]: break
		if Story.talk: Story.finish_talk(-1)          # somebody else has something to say
	for key: String in ["forward", "back", "left", "right"]: Input.action_release(key)
	await _until_said("raced"); _true(Game.has_flag("race_won"), "whoever pedals all the way wins")

func _bus() -> void:
	_step("bus"); Game.hour = 15.2; main.player.get_off() if main.player.bike else null
	var stop: Vector3 = main.get_node("Moments")._bus_stop(); main.player.put(stop + Vector3(5, 0.3, 5), 0.0); await _wait(4.0); await _shot("comes")
	await _until(func() -> bool: return Game.has_flag("bus_here"), 60.0, "the bus arrives"); await _wait(4.5); await _shot("here"); await _until(func() -> bool: return not Story.talk.is_empty(), 15.0, "they get out and talk"); await _until_said("bus_home")

func _star() -> void:
	_step("pass"); Game.hour = 16.0; Game.set_flag("tashi_told"); Game.set_flag("season", "tihar"); Game.lamps = range(1, 107); Game.loaded.emit(); var there: Vector3 = main.get_node("Moments/Pass").global_position; main.player.put(there + Vector3(-1.4, 0.4, -2.0), 0.0)
	await _wait(2.0); Story.moment.emit("star"); await _wait(4.0); await _shot("cat"); await _until_said(""); await _wait(6.0); await _shot("seat"); main.ui._show_line(); await _wait(9.0); await _shot("valley"); while main.ui._lines: await _wait(2.0); main.ui._show_line()
	await _wait(5.0); await _shot("warm"); await _until_said("star_found"); _true(107 in Game.lamps, "lamp 107")

# ----

func _step(id: String) -> void: Story.step = Story.steps.filter(func(step: Dictionary) -> bool: return step.id == id)[0]; Game.flags.step = id

func _until_said(flag: String) -> void:
	await _wait(0.3)
	for i in 40:
		if Story.talk.is_empty(): break
		Story.finish_talk(-1); await _wait(0.1)
	if flag and flag != "he_came_not": _true(Game.has_flag(flag), "said, and %s" % flag)

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _until(what: Callable, seconds: float, words: String) -> void:
	var left := seconds
	while left > 0.0 and not what.call(): left -= get_process_delta_time(); await get_tree().process_frame
	_true(what.call(), words + ("" if what.call() else " (screen: %s, talk: %s)" % [main.ui.mode, Story.talk.get("lines", [])]))

func _true(ok: bool, what: String) -> void:
	if not ok: wrong += 1; print("WRONG: ", what)

func _shot(what: String) -> void:
	if not shots: return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/shots/moment_%s_%s.png" % [_name, what]); print("saved moment_%s_%s.png" % [_name, what])
func _hold(action: String, seconds: float) -> void:
	for down: bool in [true, false]: var event := InputEventAction.new(); event.action = action; event.pressed = down; Input.parse_input_event(event); await _wait(seconds if down else 0.05)
