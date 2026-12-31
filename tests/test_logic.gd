extends Node
## Every logic test. Run: "$GODOT" --headless --path . res://tests/tests.tscn
## Each function starting with test_ runs by itself on a clean Game.

var failed := 0
var crashes := Crashes.new()

## A test that crashes must not look like a test that passed.
class Crashes extends Logger:
	var count := 0
	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _notify: bool, type: int, _traces: Array) -> void:
		if type == ERROR_TYPE_SCRIPT: count += 1

func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		printerr("  FAILED: ", what)

func _ready() -> void:
	OS.add_logger(crashes)
	Game.save_path = "user://test_save"
	var count := 0
	for method in get_method_list():
		if method.name.begins_with("test_"):
			Game.reset()
			print(method.name)
			await call(method.name)
			count += 1
	for ending in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(Game.save_path + ending)
	failed += crashes.count
	print("%d tests, %d failed" % [count, failed])
	get_tree().quit(1 if failed else 0)

## Who had come to the end before there was more to tell gets the new steps, not the end.
func test_an_old_save_goes_on() -> void:
	Game.set_flag("saw_clapper"); Game.set_flag("step", "live"); Story.start()
	check(Story.step.id == "bell", "the first new step, not " + Story.step.id)
	Game.set_flag("bell_rung"); _listen(); check(Story.step.id == "tiger", "then the next, not " + Story.step.id)
	Game.set_flag("bagh_played"); _listen(); Game.set_flag("step", "live"); Story.start()
	check(Story.step.id == "rod", "and then fishing with Gopal, not " + Story.step.id)

## Bagh-chal: four tigers in the corners, twenty goats that come one by one.
func test_tigers_and_goats() -> void:
	var game := BaghChal.new()
	check(game.goats_turn and game.to_place == 20 and game.moves().size() == 21, "goats begin, on any free point")
	check(BaghChal.NEAR[12].size() == 8 and BaghChal.NEAR[0].size() == 3 and BaghChal.NEAR[1].size() == 3 and BaghChal.NEAR[7].size() == 4, "the lines of the board")
	game.play(Vector2i(-1, 1)); game.play(Vector2i(0, 5))
	check(game.board[0] == 0 and game.board[5] == BaghChal.TIGER and game.goats_turn, "a tiger walks one step")
	game = BaghChal.new(); game.play(Vector2i(-1, 1))
	check(Vector2i(0, 2) in game.moves(), "a tiger jumps over a goat")
	check(game.play(Vector2i(0, 2)) == 1 and game.taken == 1 and game.board[1] == 0, "and the goat is gone")
	game = BaghChal.new(); game.play(Vector2i(-1, 1)); game.play(Vector2i(4, 3)); game.play(Vector2i(-1, 2))
	check(not game.moves().any(func(m: Vector2i) -> bool: return m == Vector2i(0, 2)), "never over a goat with another behind it")
	check(not Vector2i(1, 7) in BaghChal.lines(), "no slanting line where none is drawn")
	game = BaghChal.new(); game.taken = 5
	check(game.winner() == "tigers", "five goats are enough for the tigers")
	game = BaghChal.new(); game.to_place = 0; game.goats_turn = false
	for i in 25: game.board[i] = BaghChal.GOAT
	for i: int in [0, 1, 5, 6]: game.board[i] = BaghChal.TIGER
	check(game.moves().is_empty() and game.winner() == "goats", "tigers that cannot move have lost")
	game = BaghChal.new(); game.quiet = BaghChal.QUIET
	check(game.winner() == "nobody", "when nothing happens for long it is a draw")

## He plays by the rules, always ends, never needs long, and can be beaten.
func test_hajurba_plays_fair() -> void:
	seed(7)
	var won := {"tigers": 0, "goats": 0, "nobody": 0}; var slowest := 0
	for round in 6:
		var game := BaghChal.new(); var turns := 0
		while game.winner() == "" and turns < 400:
			var began := Time.get_ticks_msec()
			var move := game.think(1 + (round + turns) % 2)
			slowest = maxi(slowest, Time.get_ticks_msec() - began)
			if move not in game.moves(): check(false, "against the rules: %s" % move); return
			game.play(move); turns += 1
		check(game.board.count(BaghChal.TIGER) == 4 and game.board.count(BaghChal.GOAT) + game.taken + game.to_place == 20, "no piece is lost")
		check(game.winner() != "", "a game ends (turn %d)" % turns)
		won[game.winner()] += 1
	print("  ", won, ", slowest move %d ms" % slowest)
	var trap := BaghChal.new(); trap.play(Vector2i(-1, 1))
	check(trap.think(2) == Vector2i(0, 2), "a hungry tiger sees a goat")

## Fishing: a nibble is not a bite, a fish that runs must be let run, and nothing is ever lost.
func test_fishing() -> void:
	var line := Angling.new("river", 12.0, 7); line.kind = "asala"; line.cm = 30.0
	check(line.strike() == "in" and line.state == Angling.WAIT, "nobody bites yet: the line may come in")
	var heard := _until_heard(line, ["bite"])
	check(line.state == Angling.BITE and heard.count("nibble") >= 1, "it asks before it bites: %s" % [heard])
	check(_until_heard(line, ["away"]).back() == "away" and line.state == Angling.WAIT, "who sleeps feeds the fish, and it comes again")
	_until_heard(line, ["nibble"]); check(line.strike() == "early" and line.state == Angling.WAIT, "too early only frightens it")
	_until_heard(line, ["bite"]); check(line.strike() == "hooked" and line.state == Angling.PULL, "now it is on the hook")
	check(_until_heard(line, ["landed", "off"], func() -> bool: return not line.runs).back() == "landed", "pull while it rests, let go while it runs")
	for what in ["slipper", "ball"]:
		var odd := Angling.new("river", 12.0, 5); odd.is_a(what); _until_heard(odd, ["bite"]); odd.strike()
		check(_until_heard(odd, ["landed", "off"], func() -> bool: return not odd.runs).back() == "landed", what + " comes out as well")
	for one in [["river", "asala"], ["lake", "sahar"], ["pond", "sidra"]]:
		var rough := Angling.new(one[0], 6.0, 3); rough.kind = one[1]; rough.cm = Angling.FISH[one[1]].cm[1]
		_until_heard(rough, ["bite"]); rough.strike()
		check(_until_heard(rough, ["landed", "off"], func() -> bool: return true).back() == ("landed" if one[1] == "sidra" else "off"), "always pulling: %s" % one[1])
	for place: String in ["river", "lake", "pond"]:
		for i in 60:
			var some := Angling.new(place, fmod(i, 24.0), i)
			check(place in Angling.FISH[some.kind].where and some.cm >= Angling.FISH[some.kind].cm[0] and some.cm <= Angling.FISH[some.kind].cm[1], "%s %.0f cm in the %s" % [some.kind, some.cm, place])
	for kind: String in Angling.FISH: check(kind == "sahar" or Angling.FISH[kind].where.is_empty() or kind in Market.goods.sell, "a price and a name for " + kind)
	for day in 40: Game.day = day; check(Market.wanted() not in Angling.FISH, "nobody must learn to fish for the board")
	Story.start(); for flag: String in ["has_rod", "passenger_fed", "found_slipper", "asked_ball"]: Game.set_flag(flag)
	var rod := Fishing.new(); rod._body = Vector3(324, 81, 141); check(rod._story_fish("river") == "ball", "the football Nima asks for"); Game.give("ball"); Game.set_flag("found_ball"); check(rod._story_fish("river") == "", "but only one of it"); rod.free()

func _until_heard(line: Angling, what: Array, pull := func() -> bool: return false) -> Array:
	var heard := []
	for i in 6000:
		var one := line.step(1.0 / 60.0, pull.call())
		if one: heard.append(one)
		if one in what: return heard
	return heard + ["nothing"]

func test_items() -> void:
	Game.give("log", 2)
	check(Game.count("log") == 2, "two logs")
	check(not Game.take("log", 3), "cannot take three of two")
	check(Game.count("log") == 2, "a refused take changes nothing")
	check(Game.take("log", 2) and Game.count("log") == 0, "take both")

func test_a_lamp_lights_once() -> void:
	var seen := []
	var hear := func(id): seen.append(id)
	Game.lamp_lit.connect(hear)
	Game.light(1); Game.light(1); Game.light(5)
	Game.lamp_lit.disconnect(hear)
	check(seen == [1, 5], "each lamp is announced once")
	check(Game.lamps.size() == 2, "two lamps lit")

func test_clock_passes_midnight() -> void:
	Game.hour = 23.5
	Game.pass_time(1.0)
	check(is_equal_approx(Game.hour, 0.5) and Game.day == 2, "a new day after midnight")

func test_save_and_load() -> void:
	Game.set_flag("met_hajurba"); Game.set_flag("bed_3", "potato"); Game.give("log"); Game.light(2); Game.hour = 6.5; Game.day = 2; Game.weather = "rain"
	Game.where = {"player": Vector3(1, 2, 3)}
	check(Game.save() == OK, "saved")
	Game.reset()
	check(not Game.has_flag("met_hajurba"), "reset is clean")
	check(Game.load_save(), "loaded")
	check(Game.has_flag("met_hajurba") and Game.flags["bed_3"] == "potato" and Game.count("log") == 1 and Game.lamps == [2], "everything came back")
	check(Game.hour == 6.5 and Game.day == 2 and Game.weather == "rain" and Game.where["player"] == Vector3(1, 2, 3), "time, weather and place came back")

func test_broken_save_uses_the_backup() -> void:
	Game.give("log", 1); Game.save(); Game.give("log", 1); Game.save()
	var f := FileAccess.open(Game.save_path, FileAccess.WRITE); f.store_string("broken"); f.close()
	Game.reset()
	check(Game.load_save() and Game.count("log") == 1, "the save before the broken one is used")

## The game was ended between putting the old save aside and putting the new one in its place.
func test_the_title_knows_the_backup() -> void:
	Game.lamps = [1, 2]; Game.save(); DirAccess.rename_absolute(Game.save_path, Game.save_path + ".bak")
	var title: Control = load("res://scenes/title.tscn").instantiate(); add_child(title); check(title.get_node("Buttons/Resume").visible, "Go on is there")
	title._settings(true); title._notification(NOTIFICATION_WM_GO_BACK_REQUEST); check(not title.get_node("Options").visible, "the back button of a phone closes the settings first")
	title.queue_free(); DirAccess.remove_absolute(Game.save_path + ".bak")

## She plays on the phone, goes on at the computer, and nothing is lost on the way.
func test_the_game_goes_along_to_another_device() -> void:
	var copy := "user://test_copy.taraghar"; var painting := PackedByteArray([1, 2, 3]); painting.resize(70000)
	Game.day = 12; Game.hour = 9.5; Game.lamps = range(1, 38); Game.flags = {"pictures": [painting], "step": "live"}; Game.give("rupees", 77); Game.where = {"player": Vector3(1, 2, 3)}; Game.save()
	var title: Control = load("res://scenes/title.tscn").instantiate(); add_child(title); title._settings(true); var options: Options = title.get_node("Options"); var row := options.get_node("Rows/devices/Parts"); var say: Label = options.get_node("Rows/Say")
	check(row.get_child(0).visible and row.get_child(1).visible and "You choose where" in say.text, "one button to save a copy, one to open one, and who decides where: " + say.text)
	await get_tree().process_frame; var card := options.get_global_rect()
	for at: Array in [[card.position + Vector2(60, 60), true, "a tap on the card leaves it open"], [card.position - Vector2(60, -60), false, "a tap beside it closes the settings"]]:
		for down: bool in [true, false]: var click := InputEventMouseButton.new(); click.button_index = MOUSE_BUTTON_LEFT; click.pressed = down; click.position = at[0]; click.global_position = at[0]; get_viewport().push_input(click, true)
		check(options.visible == at[1], at[2])
	title._settings(true)
	var before := Game.now(); options._took(true, [copy], 0); check(FileAccess.file_exists(copy) and say.visible and "Saved" in say.text, "a file is there, and it says so: " + say.text)
	options._took(true, ["user://no/such/place.taraghar"], 0); check("Could not" in say.text, "it says so too when it is not: " + say.text)
	Game.reset(); Game.day = 3; Game.lamps = [1]; Game.save()          # the other device, where she has tried the game before
	options._chose(false, [], 0); check(Game.written().day == 3, "nothing chosen, nothing changed")
	var strange := FileAccess.open("user://test_strange", FileAccess.WRITE); strange.store_string("a holiday picture, or anything else"); strange.close(); options._chose(true, ["user://test_strange"], 0); check(Game.written().day == 3 and "not a game" in say.text, "a strange file does nothing: " + say.text)
	var odd := before.duplicate(true); odd.lamps = "all of them"; strange = FileAccess.open("user://test_strange", FileAccess.WRITE); strange.store_var(odd); strange.close(); options._chose(true, ["user://test_strange"], 0); check(Game.written().day == 3 and "not a game" in say.text, "nor one that only looks like ours")
	options._chose(true, [copy], 0); check(Game.written().day == 3 and "Day 12" in say.text and "Day 3" in say.text, "it asks before a game takes the place of another: " + say.text)
	options.hide(); options.show(); check("Day" not in say.text and row.get_child(1).text == "Open a copy", "closing the settings is a no: " + say.text)
	options._chose(true, [copy], 0); row.get_child(1).pressed.emit()
	check(Game.written() == before, "one more tap and it is the same game, the painting too"); check(Game.read(Game.save_path + ".before").get("day") == 3, "the one that was here is kept beside it")
	check(not options.visible and "Day 12" in title.get_node("Buttons/Resume/Under").text, "Continue goes on with it")
	title.free(); for ending in ["", ".bak"]: DirAccess.remove_absolute(Game.save_path + ending)
	title = load("res://scenes/title.tscn").instantiate(); add_child(title); options = title.get_node("Options"); title._settings(true); check(not options.get_node("Rows/devices/Parts").get_child(0).visible, "a new device has nothing to copy yet")
	options._chose(true, [copy], 0); check(Game.written() == before and title.get_node("Buttons/Resume").visible and title.get_node("Buttons/New").theme_type_variation == &"Card", "there it opens at once, and Continue appears"); title.free()
	for path in [copy, "user://test_strange", Game.save_path + ".before", Game.save_path + ".bak", Game.save_path + ".copy"]: DirAccess.remove_absolute(path)
	Game.save_path = Game.save_path

func test_paintings_take_little_room() -> void:
	var page := Canvas.new(); page.picture.fill(Canvas.PAPER); page.brush = 3
	for i in 400: page.colour = i / 40; page._dab(Vector2(i * 37 % 320, i / 40 * 26))
	var plain := page.picture.save_png_to_buffer(); var small := Canvas.small(page.picture); Game.flags.pictures = [small, plain]
	var again := Canvas.picture_from(small); again.convert(Image.FORMAT_RGBA8); var off: float = page.picture.compute_image_metrics(again, false).mean
	check(small.size() * 4 < plain.size() and off < 3.0, "%d instead of %d bytes, and it looks the same (%.1f of 255 off)" % [small.size(), plain.size(), off])
	check(Canvas.framed(1).get_size() == Vector2(Canvas.SIZE) and Canvas.picture_from(plain).get_data() == page.picture.get_data(), "both kinds hang on the wall, the older ones too")
	seed(1); page.brush = 0; for i in 40000: page.colour = randi() % 12; page._dab(Vector2(randf() * 320, randf() * 240))
	small = Canvas.small(page.picture); check(small.size() <= Canvas.ROOM and Canvas.MOST * Canvas.ROOM < 1000000, "even a page full of coloured dots takes %d bytes, and all of them together less than a megabyte" % small.size()); page.free()

## Two devices and one copy between them, as Google Drive keeps it: whoever stops playing on one goes on where they were on the other.
func test_the_copy_goes_along_by_itself() -> void:
	var phone := "user://test_phone"; var laptop := "user://test_laptop"; var copy := "user://test_copy.taraghar"; var was := Game.save_path
	var plays := func(on: String, day: int, lamps: int) -> void: Game.save_path = on; Game.load_save(); Game.day = day; Game.lamps = range(lamps); Game.save(true); await _aside()
	var news := func(on: String) -> String: Game.save_path = on; var got := []; Game.looked.connect(func(other: Dictionary) -> void: got.append(Game.weigh(other)), CONNECT_ONE_SHOT); Game.look(); await _aside(); return got[0] if got else "nothing came"
	Game.save_path = phone; Game.reset(); Game.day = 5; Game.save(true); await _aside(); check(not FileAccess.file_exists(copy), "nobody asked for a copy, there is none")
	check(Game.copy_to(copy), "once by hand"); await plays.call(phone, 6, 10); check(Game.read(copy).day == 6, "then every time she stops")
	Game.day = 7; Game.save(); await _aside(); check(Game.read(copy).day == 6, "not at every little save in between: a phone pays for what it sends"); Game.save(true); await _aside()
	Game.save_path = laptop; Game.reset(); check(Game.twin.is_empty() and Game.bring(Game.read(copy), copy), "the laptop opens it once"); await plays.call(laptop, 9, 20)
	check(await news.call(phone) == "take", "the phone sees that she went on elsewhere"); Game.bring(Game.read(copy), copy); check(Game.written().day == 9 and await news.call(phone) == "", "takes it, and then there is no more news")
	await plays.call(phone, 10, 21); Game.save_path = laptop; Game.day = 9; Game.lamps = range(20); Game.give("log"); Game.save(); check(await news.call(laptop) == "ask", "played on both: it asks")
	await plays.call(phone, 1, 0); Game.save_path = laptop; Game.bring(Game.read(copy), copy); await plays.call(laptop, 12, 30); await plays.call(phone, 1, 0); Game.save_path = phone; Game.bring(Game.read(copy), copy); await plays.call(phone, 1, 0); check(await news.call(laptop) == "ask", "a new story on one never takes the place of the old one by itself")
	Game.save_path = phone; Game._note({"at": "user://no/such/place.taraghar"}); await plays.call(phone, 2, 1); check(Game.twin.get("lost", false) and Game.written().day == 2, "the copy is out of reach: the game itself is saved all the same"); check(await news.call(phone) == "", "and nothing new comes from there")
	Game.save_path = laptop; check(Game.twin.at == copy, "each device remembers its place at its next start")
	for path: String in [phone, laptop]: for ending in ["", ".bak", ".before", ".copy"]: DirAccess.remove_absolute(path + ending)
	DirAccess.remove_absolute(copy); Game.save_path = was

func _aside() -> void: while Game.busy(): await get_tree().process_frame

## The title does it without a tap.
func test_continue_goes_on_from_the_other_device() -> void:
	var copy := "user://test_copy.taraghar"; Game.day = 4; Game.lamps = [1]; Game.save(); Game.copy_to(copy); var other := Game.now(); other.day = 8; other.lamps = range(9); FileAccess.open(copy, FileAccess.WRITE).store_var(other)
	var title: Control = load("res://scenes/title.tscn").instantiate(); add_child(title); await _aside(); await get_tree().process_frame
	check(Game.written().day == 8 and "Day 8" in title.get_node("Buttons/Resume/Under").text and not title.get_node("Options").visible, "Continue is the newer one: " + title.get_node("Buttons/Resume/Under").text); title.free()
	Game.load_save(); Game.give("log"); Game.save(); other.day = 9; FileAccess.open(copy, FileAccess.WRITE).store_var(other)
	title = load("res://scenes/title.tscn").instantiate(); add_child(title); await _aside(); await get_tree().process_frame; var say: Label = title.get_node("Options/Rows/Say")
	check(Game.written().day == 8 and title.get_node("Options").visible and "Day 9" in say.text and "Day 8" in say.text, "played on both: it shows both and waits: " + say.text)
	title.get_node("Options/Rows/devices/Parts").get_child(1).pressed.emit(); check(Game.written().day == 9, "one tap takes the other"); title.free()
	for path in [copy, Game.save_path + ".before", Game.save_path + ".copy", Game.save_path + ".bak"]: DirAccess.remove_absolute(path)
	Game.save_path = Game.save_path

func test_ground_knows_the_valley() -> void:
	var house: Array = Ground.world.house
	check(absf(Ground.height(house[0], house[2]) - house[1]) < 0.3, "the house stands on its yard")
	var river: Array = Ground.world.river[150]
	check(Ground.water_depth(river[0], river[2]) > 0.2, "there is water in the river")
	check(Ground.water_depth(house[0], house[2]) == 0.0, "the house is dry")
	var plain := FileAccess.get_file_as_bytes("res://art/ground/height.bin").to_float32_array(); var worst := 0.0
	for i in range(0, plain.size(), 101): worst = maxf(worst, absf(plain[i] - Ground.heights[i]))
	check(plain.size() == Ground.heights.size() and worst < 0.001, "the packed heights are the plain ones, not %.4f m off; tools/valley.py packs them" % worst)
	check(Ground.surface(352, 138) == "dirt", "the road is dirt")

# ---- the story and the market

## A room is cleaned first, by the same rules (home_test.gd has the details).
func _tidy(room: String) -> void:
	for turn in 2:
		for id: String in (Home.todo(room) if room in Home.data.rooms and Home.dirty(room) else []):
			if id.begins_with("home_floor_"): Game.set_flag("swept_" + id.trim_prefix("home_floor_"))
			else: Story.run(Story.rule(id).do)

func _do(id: String) -> void:
	if id.begins_with("wake_"): _tidy(id.trim_prefix("wake_"))
	var thing := Interactable.new()
	thing.id = id
	add_child(thing)
	check(Story.prompt(thing) != "", "%s can be used in step %s" % [id, Story.step.id])
	Story.use(thing)
	thing.queue_free()
	_listen()

## Clicks through whatever is being said, always taking the last answer.
func _listen() -> void:
	for i in 20:
		if Story.talk.is_empty(): return
		var answers: Array = Story.talk.get("choose", [])
		Story.finish_talk(answers.size() - 1)

func test_the_whole_first_day() -> void:
	Story.start()
	var moments := []
	var hear := func(moment: String) -> void:
		moments.append(moment)
		match moment:      # what main.gd shows on screen, without the picture
			"door_falls": Game.set_flag("door_fell"); Story.say("kanchha_welcome")
			"cat_on_stone": Story.say("cat_seen")
			"sleep": Game.day += 1; Game.hour = 6.5; Story.new_day()
			"path_stone": Story.count_stones()
			"cook": Game.set_flag("cooked")
	Story.moment.connect(hear)
	_do("talk_hajurba"); check(Game.has_flag("met_hajurba"), "met Hajurba")
	_do("front_door"); check(Story.step.id == "fire", "the door is a floor now")
	for i in [1, 2, 3]: _do("log_%d" % i)
	_do("stove"); check(1 in Game.lamps and Game.count("log") == 0, "lamp 1")
	_do("cat_bed"); _do("star_seat"); _do("my_bed"); _listen()
	Story.advance(); _listen(); check(Story.step.id == "maya" and Game.has_flag("room_bedroom"), "the second morning, in a room that is awake")
	_do("talk_maya")
	for i in [1, 2, 3]: _do("log_%d" % i)
	_do("maya_wood"); check(2 in Game.lamps, "lamp 2")
	_do("seed_sack"); Game.give("radish", 5)
	for i in 3: Game.set_flag("bed_%d" % (i + 1), {"crop": "radish", "watered": true})
	_listen(); check(3 in Game.lamps and Game.has_flag("path_open"), "lamp 3")
	for i in 6: _do("path_stone_%d" % (i + 1))
	check(4 in Game.lamps, "lamp 4")
	Game.hour = 15.0
	Story.run(["market:sell"]); Story.finish_talk(0); _listen(); check(Game.count("rupees") >= 45, "radishes pay for dinner: %d rupees" % Game.count("rupees"))
	for food: String in ["rice", "lentils"]: check(Market.buy(food), "can afford " + food)
	Story.advance(); _listen(); check(Game.weather == "rain", "surprise rain")
	_do("kitchen_hearth"); check(5 in Game.lamps, "lamp 5")
	_do("talk_hajurba"); _do("my_bed"); Story.advance(); _listen(); _do("doorstep")
	check(Story.step.id == "home", "the first part is finished, at step " + Story.step.id)
	check(Game.lamps == [1, 2, 3, 4, 5], "five lamps, in order")
	Story.moment.disconnect(hear)

func test_sixteen_dinners() -> void:
	Game.lamps = [1, 2, 3, 4, 5]; Game.day = 3; Game.hour = 9.0
	for flag: String in ["door_fell", "met_maya", "met_asha", "maya_has_wood", "path_open", "path_done", "heard_story", "gift_1", "saw_gift"]: Game.set_flag(flag)
	Game.set_flag("step", "home"); Story.start()
	var hear := func(moment: String) -> void: if moment == "path_stone": Story.count_stones()
	Story.moment.connect(hear)
	var at := func(step: String, lamps: Array) -> void: check(Story.step.id == step and lamps.all(func(l: int) -> bool: return l in Game.lamps), "step %s with lamps %s, not %s with %s" % [step, lamps, Story.step.id, Game.lamps])
	for who: String in ["maya", "hari", "dolma", "bir", "sarita"]: _do("talk_" + who)
	at.call("home", []); check(Story.cat_names().size() == 5 and Story.cat_names()[0] == "Chiya", "five names in the notebook: %s" % [Story.cat_names()])
	_do("talk_nima"); at.call("forge", []); _do("talk_bir"); _do("forge_fire"); at.call("forge", [])
	for i in [1, 2, 3]: _do("log_%d" % i)
	_do("forge_fire"); at.call("door", [71]); _do("hang_door"); at.call("upper", [30])
	for i in 6: _do("upper_stone_%d" % (i + 1))
	at.call("harvest", [57]); _do("talk_maya"); at.call("harvest", []); Game.give("radish", 3); _do("talk_maya"); at.call("asha", [23])
	_do("talk_asha"); _listen(); at.call("asha", []); _do("talk_asha"); at.call("paws", [])          # first what she calls him, then what is wrong
	for i in 5: _do("paw_%d" % (i + 1))
	at.call("page", []); _do("talk_asha"); at.call("nook", [34]); _do("wake_nook"); at.call("school", [8]); _do("school_ladder"); at.call("school", [])
	for i in 4: _do("slate_%d" % (i + 1))
	_do("school_ladder"); at.call("library", [66]); _do("wake_library"); at.call("wall", [12]); _do("wall_gate"); at.call("wall", [])
	for who: String in ["hari", "hari", "dolma", "dolma", "hari", "dolma"]: _do("talk_" + who)          # asking twice only makes them impatient
	at.call("gate", []); _do("wall_gate"); at.call("rooms", [26, 28, 58]); _do("wake_guest"); _do("wake_art"); at.call("visit", [7, 56])
	Story.say("cat_wall"); _listen(); at.call("clapper", []); _do("doorstep"); at.call("bell", [])
	_do("great_bell"); at.call("tiger", [73, 46]); Story.say("bagh_first"); _listen(); at.call("rod", [48])
	check(Game.lamps.size() == 21, "21 lamps, not %d" % Game.lamps.size())
	for item: String in ["log", "hinge", "page", "cushion", "books", "slate", "blanket", "paints", "radish"]: check(Game.count(item) == 0, "no %s left in the bag" % item)
	Story.moment.disconnect(hear)

## Who closes the game in the middle of a talk hears it again, and what it gives is not lost: without the hinges there is no front door, and no story.
func test_a_talk_outlives_the_game() -> void:
	Game.set_flag("step", "forge"); Story.start(); Game.set_flag("forge_lit"); Story.say("kanchha_gift")
	check(Story.step.id == "door" and Story.talk == Story.talks.forge_done, "Bir has made the hinges")
	var left := Game.now(); Game.reset(); Story.start(); check(Story.talk.is_empty(), "a new story begins in silence"); Game.be(left); Story.go_on()
	check(Story.talk == Story.talks.forge_done, "he says it again"); Story.finish_talk(); check(Game.count("hinge") == 2, "and gives you both, not %d" % Game.count("hinge"))
	check(Story.talk == Story.talks.kanchha_gift, "whoever waited to speak still does"); _listen(); left = Game.now(); Game.be(left); Story.go_on(); check(Story.talk.is_empty() and Game.count("hinge") == 2, "once")
	Game.set_flag("tomorrow:tihar_3"); Story.new_day(); left = Game.now(); Game.reset(); Game.be(left); Story.go_on(); _listen(); check(Game.has_flag("tihar_night"), "and to go to bed and stop playing does not lose the night of lights")
	Story.say("kanchha_star"); Story.finish_talk(1); left = Game.now(); Game.be(left); Story.go_on(); check(Story.talk == Story.talks.village_helps, "an answer is remembered too"); _listen(); check(Game.has_flag("village_helps"), "the village helps")
	Moments._busy = true; Story.say("star_warm"); left = Game.now(); Moments._busy = false; Game.be(left); Story.go_on(); check(Story.talk.is_empty(), "but a big scene begins again as a whole, and not with its last words")

## What was reached but not yet counted when the game was closed counts when it goes on.
func test_the_last_lamp_counts_after_closing() -> void:
	Game.set_flag("step", "last_lamp"); Game.lamps = range(1, 108); Story.start(); Game.light(108); var left := Game.now(); Game.be(left); Story.go_on(); _listen()
	check(Story.step.id != "last_lamp", "it burns, so the story goes on; it stands at " + Story.step.id)

## The wall has three logs a day. Before the stove burns nobody can sleep, so nothing else may take them.
func test_maya_does_not_take_the_first_logs() -> void:
	Game.set_flag("door_fell"); Game.set_flag("met_maya"); Game.give("log", 3); check(Story.rule("maya_wood").is_empty(), "first your own stove")
	Game.set_flag("stove_lit"); check(not Story.rule("maya_wood").is_empty(), "then hers")

## A save in the middle of a list of things to do holds the whole list.
func test_a_save_is_never_half() -> void:
	Game.set_flag("step", "page"); Game.set_flag("paw_5"); Game.give("page"); Story.start(); Story.say("asha_happy"); _listen(); await get_tree().process_frame
	check(Story.step.id == "nook" and Game.written().items.get("cushion", 0) == 1, "her cushion is in the save, or nobody could ever go on")

## Midnight is not a morning: who stays up late still has to sleep.
func test_midnight_is_no_morning() -> void:
	for night: Array in [["roof", "saw_cat", "sleep", "maya"], ["evening", "heard_story", "sleep_again", "gift"]]:
		Game.reset(); Game.set_flag("saw_cat", night[1] == "heard_story"); Game.set_flag("step", night[0]); Story.start(); Game.set_flag(night[1]); check(Story.step.id == night[2], "%s follows, not %s" % [night[2], Story.step.id])
		Game.hour = 0.5; Game.day = 4; Game.set_flag("late"); Story.advance(); check(Story.step.id == night[2] and Story.talk.is_empty(), "nobody says good morning at midnight")
		check("moment:sleep" in Story.rule("my_bed").get("do", []), "the bed is ready"); Game.hour = 6.4; Story.new_day(); _listen(); check(Story.step.id == night[3], "then it is morning: " + Story.step.id)

## "Rest until evening" brings you to an evening on which one can sleep.
func test_after_a_rest_comes_the_night() -> void:
	Game.set_flag("saw_cat"); Game.set_flag("met_maya"); Game.hour = 12.0; check(Story.rule("my_bed").do == ["moment:rest"], "by day one rests")
	Game.hour = 18.3; check(Story.rule("my_bed").do == ["moment:sleep"], "in the evening one sleeps")

## Where the star leads to the bed while a big evening is waited for, the bed brings the evening. To sleep would bring the same morning again and again.
func test_the_bed_brings_the_big_evenings() -> void:
	for evening: Array in [["visit", "cat_on_wall"], ["storm", "telescope_done"]]:
		Game.reset(); for flag: String in ["saw_cat", "met_maya", "heard_story", evening[1]]: Game.set_flag(flag)
		Game.set_flag("step", evening[0]); Story.start(); Game.hour = 9.0; check(Story.rule("my_bed").do == ["moment:rest"] and Story.step.find[0].ends_with("?my_bed") and Story.holds(Story.step.find[0].get_slice("?", 0)), evening[0] + ": by day the star leads to the bed, and one rests")
		Game.hour = 18.3; check(not Story.holds(Story.step.find[0].get_slice("?", 0)) and Story.rule("my_bed").do == ["moment:sleep"], evening[0] + ": in the evening no more")
	for evening: Array in [["day_3", "tihar_night", "diya_1"], ["new_year", "year_ends", "star_seat"], ["last_lamp", "eve_ready", "last_lamp"]]:
		Game.reset(); for flag: String in ["saw_cat", "met_maya", "heard_story", evening[1]]: Game.set_flag(flag)
		Game.set_flag("step", evening[0]); Story.start(); Game.hour = 6.4; check(Story.rule("my_bed").do == ["moment:rest"], evening[0] + ": by day one rests")
		Game.hour = 18.3; check(Story.rule(evening[2]).do.size() > 0 and not "say:last_lamp_wait" in Story.rule(evening[2]).do, "and in the evening it can begin: " + evening[2])

## Kanchha has heard it, whatever you answer.
func test_kanchha_is_told_once() -> void:
	for answer in 2: Game.reset(); Game.set_flag("star_found"); Game.set_flag("step", "tell"); Game.lamps = range(1, 60); Story.start(); Story.say("kanchha_star"); Story.finish_talk(answer); _listen(); check(Story.step.id == "rest", "answer %d: he does not ask again; it stands at %s" % [answer, Story.step.id])

func test_tomorrow() -> void:
	Game.set_flag("painted_a"); Game.set_flag("painted_b", false); check(Story.holds("painted_*>=1") and not Story.holds("painted_*>=2"), "flags that begin alike are counted")
	Story.run(["tomorrow:tihar_1", "season:winter"]); check(not Game.has_flag("tihar_1") and not Story.holds("season:winter"), "not today")
	Story.new_day(); check(Game.has_flag("tihar_1") and Story.talk == Story.talks.tihar_1 and Story.holds("season:winter"), "but next morning, and Kanchha says so"); _listen()
	Game.set_flag("tihar_1", false); Story.new_day(); check(not Game.has_flag("tihar_1"), "only once")
	Game.set_flag("village_helps"); Story.new_day(); check(Game.lamps.size() == 107 and 108 not in Game.lamps, "the village lights every lamp but the last"); _listen()

func test_the_last_letter() -> void:
	var with := Moments.letter({"to": "Maya", "from": "Bir", "letter": ["Dear {to},", "", "look up.", "{from}"]}); check(with == "Dear Maya,\n\nlook up.\nBir", "with names: " + with)
	var without := Moments.letter({"to": "", "from": "", "letter": ["Dear {to},", "", "look up.", "{from}"]}); check(without == "look up.", "without names: " + without)
	var real := Moments.letter(Story._read("gift")); check("New Year" in real and "{" not in real and real.count("\n") < 12, "the real one fits its sheet: " + real)
	for which: String in ["letter_first", "letter_true", "letter_dreamt"]: check(Moments.letter(Story.gift, which).count("\n") < 12, which + " fits its sheet")
	Game.be(FileAccess.open("res://data/last_night.bin", FileAccess.READ).get_var()); check(Story.step.id == "new_year" and Game.lamps.size() == 108, "the dream begins on the last night (else run tools/last_night.tscn): " + Story.step.id)

## Whoever tries everything again and again, with money and a good farm, lights all 108 lamps by the rules of the story, and sees its end.
func test_the_whole_story() -> void:
	var people: Node = load("res://scenes/people.tscn").instantiate(); add_child(people)
	Story.start(); var picks := [0]; var seen := []
	var hear := func(moment: String) -> void:
		match moment:          # what main.gd and the small games do, without the picture
			"door_falls": Game.set_flag("door_fell"); Story.say("kanchha_welcome")
			"cat_on_stone": Story.say("cat_seen")
			"path_stone": Story.count_stones()
			"cook": Game.set_flag("cooked")
			"bagh_goats", "bagh_tigers": Story.say("bagh_first")
			"passenger": Game.set_flag("fish_on_stone", false); Game.set_flag("fish_taken")
			"race": Story.say("race_won")
			"telescope": Story.say("telescope_seen")
			"echo": Story.say("echo")
			"star": Story.say("star_warm")
			"momo": Story.say("momo_done")
			"pottery": Story.say("pot_done")
			"weaving": Story.say("weave_done")
			"last_lamp": Story.say("eve_guests"); Game.light(108)
			"home": Game.set_flag("he_came"); Story.say("bowl_empty")
			"new_year": Story.say("the_end")
	Story.moment.connect(hear)
	var ids: Array = Story.things.keys().filter(func(id: String) -> bool: return not id.begins_with("market"))
	for lamp: String in Story.jobs: for i in Story.jobs[lamp].count: ids.append("job_%s_%d" % [lamp, i + 1])
	for id: String in Home.data.mends: ids.append("home_mend_" + id)
	for turn in 900:
		Game.hour = [6.5, 8.0, 10.0, 12.5, 15.5, 16.5, 17.5, 18.5, 19.2][turn % 9]
		if turn % 9 == 0: Game.day += 1; Story.new_day()
		for food: String in ["radish", "maize", "chilli", "seed_mustard", "seed_radish", "log", "rice", "lentils", "plank", "rope", "slate", "sapling", "straw", "asala", "mud", "glass"]: if Game.count(food) < 9: Game.give(food, 9)
		for i in 3: Game.set_flag("bed_%d" % (i + 1), {"crop": "radish", "watered": true})
		if Game.has_flag("has_rod"): Game.set_flag("found_slipper"); if not Game.has_flag("slipper_back") and Game.count("slipper") == 0: Game.give("slipper")
		if Story.holds("ask:ball") and Game.count("ball") == 0: Game.give("ball")
		if Story.step.id == "storm" and Game.hour > 18.4: Game.set_flag("storm_on"); Story.say("storm")
		if Story.step.id == "bus" and Game.hour > 15.0 and Game.hour < 17.0: Story.say("bus_home")
		if turn > 100 and Game.has_flag("cat_on_wall"): if not Game.has_flag("saw_cat_wall"): Story.say("cat_wall")
		if turn % 9 == 3: _once_a_day(turn / 9)
		for id: String in ids:
			if id.begins_with("wake_"): _tidy(id.trim_prefix("wake_"))
			_answer(turn); if Game.has_flag("gone:" + id) or Story.rule(id).get("do", []) == []: continue
			var thing := Interactable.new(); thing.id = id; add_child(thing); Story.use(thing); thing.queue_free(); _answer(turn)
		Story.advance(); _answer(turn)
		if Story.step.id not in seen: seen.append(Story.step.id)
		if Story.step.id == "live": print("  the end on day %d" % Game.day); break
	var dark := range(1, 109).filter(func(lamp: int) -> bool: return lamp not in Game.lamps)
	check(Story.step.id == "live", "the story ends; it stands at " + Story.step.id); Story.start(); check(Story.step.id == "live", "and is still over after Continue; it stands at " + Story.step.id); check(dark.is_empty(), "all lamps burn, but not %s" % [dark])
	check(Home.data.rooms.keys().all(func(room: String) -> bool: return Game.has_flag("whole_" + room)), "every room is whole")
	check(Story.asks.all(func(ask: Dictionary) -> bool: return ask.has("farm") or Game.has_flag("done_" + ask.id)), "every wish is fulfilled, but not %s" % [Story.asks.filter(func(ask: Dictionary) -> bool: return not Game.has_flag("done_" + ask.id)).map(func(ask: Dictionary) -> String: return ask.id)])
	Story.moment.disconnect(hear)

## A lamp a day from the machines, the trails, the kite and the swing, which have tests of their own.
func _once_a_day(day: int) -> void:
	for lamp in range(76, 100):
		if day < lamp - 70 or lamp == 78: continue
		if lamp % 2: Game.set_flag("machine_%d" % lamp)
		Game.light(lamp)
	if Story.step.id == "kites": Game.light(102); Game.light(103)

func _answer(turn: int) -> void:
	for i in 30:
		if Story.talk.is_empty(): return
		var answers: Array = Story.talk.get("choose", [])
		Story.finish_talk(-1 if answers.is_empty() else 0 if turn % 2 else answers.size() - 1)

func test_four_rooms_wake_with_what_the_farm_gives() -> void:
	Game.set_flag("forge_lit"); Game.lamps = []
	for room: Array in [["bathroom", "log", 2, 24], ["prayer", "seed_mustard", 2, 10], ["balcony", "chilli", 3, 9], ["terrace", "seed_radish", 3, 11]]:
		_do("wake_" + room[0]); check(not Game.has_flag("room_" + room[0]), "%s needs %s" % [room[0], room[1]])
		Game.give(room[1], room[2]); _do("wake_" + room[0]); check(Game.has_flag("room_" + room[0]) and room[3] in Game.lamps and Game.count(room[1]) == 0, "%s wakes with lamp %d" % [room[0], room[3]])

## The star shows the way: a goal, a wish or a hint is read in one look.
func test_few_words() -> void:
	for step: Dictionary in Story.steps + Story.asks: check(step.today.length() <= 45, "%s: %d letters: %s" % [step.id, step.today.length(), step.today])
	for hint: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/hints.json")): for how: String in ["keys", "touch"]: check(hint[how].length() <= 60, "%s: %s" % [hint.id, hint[how]])

func test_story_words_all_exist() -> void:
	var rules := []
	for id: String in Story.things: rules += Story.things[id]
	var actions := []
	for rule: Dictionary in rules: actions += rule.do
	for i in Story.steps.size(): check(Story.steps.find_custom(func(step: Dictionary) -> bool: return step.id == Story.steps[i].id) == i, "only one step is called " + Story.steps[i].id)
	for step: Dictionary in Story.steps + Story.asks: actions += step.then + step.get("start", [])
	for id: String in Story.talks:
		var talk: Dictionary = Story.talks[id]
		actions += talk.get("do", [])
		for line: Array in talk.lines: check(line[0] in Story.names and line[1].length() < 130, "%s: a known speaker and a short line" % id)
		for answer: Dictionary in talk.get("choose", []): actions += answer.get("do", []); check(answer.get("go", id) in Story.talks, "%s leads to %s" % [id, answer.get("go")])
	for action: String in actions:
		var words := action.split(":")
		check(words[0] in ["flag", "!flag", "give", "take", "lamp", "weather", "hour", "sound", "say", "moment", "market", "save", "gone", "ensure", "life", "knock", "season", "tomorrow", "farm"], "known action " + action)
		if words[0] in ["say", "life"]: check(words[1] in Story.talks, "a talk called " + words[1])

func test_the_map_knows_every_place() -> void:
	for step: Dictionary in Story.steps + Story.asks: if step.at: check(UI.place(step.at) != Vector3.ZERO, "%s is on the map: %s" % [step.id, step.at])
	for item: String in ["plank", "rope", "slate", "sapling", "straw"]: Game.items["rupees"] = 50; check(Market.buy(item) and Game.count(item) == 1, "the market sells a " + item)

func test_the_board_tells_the_news() -> void:
	var shown := preload("res://scripts/village/shown.gd"); var told := {}
	for lamps: int in [0] + shown.STALLS.values() + shown.FAMILIES.values() + [shown.FIRE, shown.LANE]:
		Game.lamps = range(1, lamps + 1); var news: String = Market.talk("board").lines[1][1]
		check(not news in told or told[news] == lamps, "%d lamps are news" % lamps); told[news] = lamps
	Game.lamps = range(1, 20); check(Market.talk("board").lines[1][1] == Market.goods.news["16"], "until something new happens the last note stays")

func test_everybody_can_tell_about_their_day() -> void:
	var people: Node = load("res://scenes/people.tscn").instantiate(); add_child(people)
	for who: String in Story.life:
		for hour in 24:
			Game.hour = hour + 0.5; Game.flags.erase("said_" + who)
			var said: Dictionary = Story._life(who, who + "_again"); var heard: Dictionary = Story._knock(who)
			check(Mind.doing(who) == "sleep" or said.lines[0][1] in Story.life[who].values(), "%s knows what to say at %d h (%s)" % [who, hour, Mind.doing(who)])
			check(heard.lines[0][1] != "" and not "%s" in heard.lines[0][1], "somebody or nobody answers at the door of %s at %d h" % [who, hour])

func test_the_families_that_come_back_can_talk() -> void:
	for who: String in Day.people:
		if Day.people[who].get("home", "") not in Day.Shown.FAMILIES: continue
		check(who in Story.life and Story.names.get(who, "") != "", "%s has a name and a day to tell about" % who)
		_do("talk_" + who); check(Game.has_flag("met_" + who), "you have met %s" % who)
		for answer: Dictionary in Story.talks[who + "_meet"].get("choose", []): check("flag:met_" + who in Story.talks[answer.go].do, "whatever you ask %s" % who)

func test_whoever_is_at_home_opens() -> void:
	var people: Node = load("res://scenes/people.tscn").instantiate(); add_child(people); var others := 0
	for hour in range(24, 88):
		Game.hour = hour / 4.0; var heard: Array = Story._knock("hajurba").lines[0]
		if heard[0] == "asha": others += 1; check(Mind.at_home("asha") and not (Mind.at_home("hajurba") and Mind.doing("hajurba") != "sleep"), "Asha only answers when Hajurba cannot")
	check(others > 0, "the child of the house opens when the old man is out")

func test_market_is_fair() -> void:
	Game.give("potato", 3)
	check(Market.price("potato") == Market.price("potato"), "one price all day")
	check(Market.sell("potato", 3) and Game.count("potato") == 0 and Game.count("rupees") > 0, "sold")
	check(not Market.sell("potato", 1), "cannot sell what you do not have")
	Game.items["rupees"] = 5
	check(not Market.buy("goat") and Game.count("rupees") == 5, "too poor for a goat, and nothing is lost")
	var wrong := 0
	for day in 60:
		Game.day = day; Game.items = {"egg": 3, "tomato": 2, "radish": 4, "wool": 1}          # some of it could not be had now: it is wished for only while you carry it
		for crop: String in ["egg", "tomato", "radish", "wool"]: var said := Market.price(crop) * Game.count(crop); var had := Game.count("rupees"); Market.sell(crop, Game.count(crop)); if Game.count("rupees") - had != said: wrong += 1
	check(wrong == 0, "you get what the list says, not %d times something else" % wrong); var asked := {}
	for day in 30: Game.day = day; asked[Market.wanted()] = true
	check(asked.size() >= 4, "and not the same thing is wished for every day: %s" % [asked.keys()])

func test_dinner_is_never_out_of_reach() -> void:
	Story.start(); Game.items = {}
	check(Market.buy("rice") and Market.buy("lentils") and Game.count("rice") == 1, "Suntali writes it in her book")
	check(not Market.buy("rice") and Game.count("rice") == 1, "but only one bag at a time")
	check(Market.buy("seed_radish") and Game.count("seed_radish") == 10 and not Market.buy("seed_radish"), "nor is a new beginning, without money and without a seed")


func test_settings_are_kept() -> void:
	Settings.path = "user://test_settings.cfg"
	var before := Settings.values.duplicate()
	var options: Options = load("res://scenes/options.tscn").instantiate()
	add_child(options)
	var rows := options.get_node("Rows"); check(rows.get_child_count() == 7, "a title, four settings, the other device and what it says")
	Settings.values.quality = 2; options.hide(); options.show()
	check((rows.get_node("quality/Parts").get_child(2) as Button).button_pressed and rows.get_node("quality/Parts").get_children().filter(func(one: Button) -> bool: return one.button_pressed).size() == 1, "it shows the picture the game chose for this computer")
	(rows.get_node("quality/Parts").get_child(1) as Button).pressed.emit(); check(Settings.values.quality == 1, "a tap on Normal is Normal")
	(rows.get_node("Master/Slider") as HSlider).value = 0.5
	Settings.values = before.duplicate()
	Settings.read()
	check(is_equal_approx(Settings.values.Master, 0.5), "the sound I chose is still there next time")
	options.free()
	Settings.values = before
	Settings.apply(get_tree())
	DirAccess.remove_absolute(Settings.path)

func test_music_and_vibration_can_be_switched_off() -> void:
	Settings.path = "user://test_settings.cfg"
	var before := Settings.values.duplicate(); var shaken := []; var motor := Touch.motor; var was := Touch.on
	Touch.on = true; Touch.motor = func(ms: int, strength: float) -> void: shaken.append([ms, strength])
	Settings.values.Music = 0.6; Settings.values.vibration = true
	var options: Options = load("res://scenes/options.tscn").instantiate(); add_child(options)
	var rows := options.get_node("Rows"); check(rows.get_child_count() == 8, "a phone has one setting more")
	var music: Button = rows.get_node("Music/Switch"); var slider: HSlider = rows.get_node("Music/Slider"); var vibration: Button = rows.get_node("vibration/Switch")
	check(music.button_pressed and vibration.button_pressed, "both show that they are on")
	music.button_pressed = false
	check(Settings.values.Music == 0.0 and slider.value == 0.0 and not music.button_pressed, "one tap and the music is off")
	music.button_pressed = true
	check(is_equal_approx(Settings.values.Music, 0.6) and music.button_pressed, "one more and it is as loud as before")
	slider.value = 0.0
	check(not music.button_pressed, "pulled down to nothing is off too")
	Touch.buzz(30, 0.5); check(shaken == [[30, 0.5]], "it shakes")
	vibration.button_pressed = false; shaken.clear()
	Touch.buzz(30, 0.5); Sound.play("hammer"); check(shaken.is_empty(), "switched off it never shakes")
	Settings.values = before.duplicate(); Settings.values.vibration = true; Settings.read()
	check(Settings.values.vibration == false, "and stays off next time")
	vibration.button_pressed = true; check(shaken.size() == 1, "switched on you feel at once what you get")
	shaken.clear(); var eye := Camera3D.new(); add_child(eye); eye.make_current()
	Sound.play("hammer"); Sound.play("hammer", Vector3(1, 0, 1)); check(shaken.size() == 2, "you feel your own hammer")
	Sound.play("hammer", Vector3(30, 0, 0)); Sound.play("rooster"); check(shaken.size() == 2, "but nobody else's, and no rooster")
	Game.lamp_lit.emit(-1); check(shaken.size() == 3, "you feel every lamp you light")
	for id: String in Touch.FELT: check(ResourceLoader.exists("res://audio/fx/%s_1.ogg" % id) or ResourceLoader.exists("res://audio/fx/%s_1.wav" % id), "there is a sound called " + id)
	Touch.on = false; shaken.clear(); Touch.buzz(30, 0.5); check(shaken.is_empty(), "a computer does not shake")
	Touch.on = was; Touch.motor = motor; options.free(); eye.free(); Settings.values = before; Settings.apply(get_tree()); DirAccess.remove_absolute(Settings.path)

## Files that Godot does not know are left out of the finished game unless the export asks for them. Once that was every tree.
func test_nothing_is_left_out_of_the_finished_game() -> void:
	var plan := ConfigFile.new(); plan.load("res://export_presets.cfg"); var todo := ["res://art", "res://data", "res://audio"]
	while todo:
		var dir: String = todo.pop_back()
		for sub in DirAccess.get_directories_at(dir): todo.append(dir.path_join(sub))
		for file in DirAccess.get_files_at(dir):
			var path := dir.path_join(file)
			if file.get_extension() in ["import", "txt", "uid", "md"] or FileAccess.file_exists(path + ".import") or ResourceLoader.exists(path): continue
			for preset in ["preset.0", "preset.1"]: check("*." + file.get_extension() in plan.get_value(preset, "include_filter").split(","), "%s goes into the %s game" % [path, plan.get_value(preset, "name")])

## Godot 4.8 forgets on export what a scene says for a packed list whose default is a plain [...]. Hens grazed like cows. Scripts with @tool are safe.
func test_packed_lists_survive_the_export() -> void:
	var todo := ["res://scripts"]; var risky := RegEx.create_from_string("@export var \\w+: *Packed\\w+ *= *\\[")
	while todo:
		var dir: String = todo.pop_back()
		for sub in DirAccess.get_directories_at(dir): todo.append(dir.path_join(sub))
		for file in DirAccess.get_files_at(dir):
			var text := FileAccess.get_file_as_string(dir.path_join(file)) if file.ends_with(".gd") else ""
			check(text.begins_with("@tool") or not risky.search(text), file + ": write := PackedStringArray([...]) instead")

func test_the_picture_suits_the_computer() -> void:
	check(Settings.suits(3.0) == 2, "a fast computer gets Beautiful")
	check(Settings.suits(8.0) == 1, "a good one gets Normal")
	check(Settings.suits(20.0) == 0, "a slow one gets Fast")

func test_the_picture_keeps_pace() -> void:
	check(Settings.sharper(0.85, 0.85, 45.0, 20.0) < 0.85, "too slow: a little less sharp")
	check(Settings.sharper(0.5, 0.85, 20.0, 40.0) == 0.5, "never less than half")
	check(Settings.sharper(0.85, 0.85, 40.0, 4.0) == 0.85, "when the drawing is not what is slow, it stays sharp")
	check(Settings.sharper(0.7, 0.85, 60.0, 5.0) > 0.7, "time to spare: sharper again")
	check(Settings.sharper(0.85, 0.85, 60.0, 2.0) == 0.85, "never sharper than the setting")
	check(Settings.sharper(0.7, 0.85, 60.0, 12.0) == 0.7, "smooth and busy: leave it alone")

func test_the_star_keeps_ahead_on_the_road() -> void:
	var road := PackedVector3Array([Vector3.ZERO, Vector3(10, 0, 0), Vector3(10, 0, 20)]); var you := Vector3(2, 0, 1)
	var next := Guide.ahead(road, you, 5.0); check(next[0].is_equal_approx(Vector3(7, 0, 0)) and next[1] == 0 and is_equal_approx(next[2], 1.0) and is_equal_approx(next[3], 28.0), "five metres ahead of you on the road, 28 to go: %s" % [next])
	check(Guide.ahead(road, you, 14.0)[0].is_equal_approx(Vector3(10, 0, 6)), "it goes round the bend")
	check(Guide.ahead(road, you, 99.0)[0].is_equal_approx(road[2]), "and waits at the end")
	next = Guide.ahead(road, Vector3(11, 0, 19), 5.0, 1); check(next[1] == 1 and next[3] < 1.1, "near the end it is on the last piece: %s" % [next])
	check(Guide.ahead(PackedVector3Array([you]), Vector3.ZERO, 5.0)[0] == you, "without a road it waits over the place")

func test_a_phone_draws_less_and_stays_steady() -> void:
	var was := Settings.phone; var before := Settings.values.duplicate()
	Settings.values.quality = 0; Settings.phone = false; check(Settings.level() == 0, "Fast on a computer"); Settings.phone = true; check(Settings.level() == -1, "Fast on a phone is lighter still")
	Settings.values.quality = 2; check(Settings.level() == 1, "Beautiful on a phone is what a computer calls Normal")
	check(is_equal_approx(Settings.most(1080), Settings.SHARP[1]) and Settings.most(1440) < Settings.SHARP[1], "a phone with a finer screen draws no more than others")
	Settings.phone = false; check(is_equal_approx(Settings.most(2160), Settings.SHARP[2]), "a computer draws what it was asked for")
	# [pictures a second, how sharp] once a second: it takes the calm 30 only when 60 is really out of reach
	var limit := func(seconds: Array) -> int:
		Settings._weak = 0; var now := 60
		for one: Array in seconds: now = Settings.steady(now, one[0], one[1])
		return now
	check(limit.call([[60, 0.67], [58, 0.5], [59, 0.5], [60, 0.5], [57, 0.5], [60, 0.5], [60, 0.5]]) == 60, "a good phone keeps 60")
	check(limit.call([[41, 0.67], [40, 0.6], [42, 0.55], [44, 0.55], [40, 0.55], [41, 0.55], [40, 0.55]]) == 60, "first the picture gets less sharp")
	check(limit.call([[41, 0.5], [40, 0.5], [42, 0.5], [44, 0.5], [40, 0.5], [41, 0.5]]) == 30, "then a steady 30 is better than a jumpy 41")
	check(limit.call([[41, 0.5], [40, 0.5], [60, 0.5], [44, 0.5], [40, 0.5], [60, 0.5]]) == 60, "two slow moments are not enough")
	Settings.phone = was; Settings.values = before

func test_the_title_offers_only_a_newer_version() -> void:
	var title: Node = load("res://scenes/title.tscn").instantiate(); var button: Update = title.get_node("Buttons/Update")
	var release := func(tag: String, page: String = Update.PAGE, sum := "sha256:ab") -> Dictionary: return {"tag_name": tag, "assets": [{"name": "else", "browser_download_url": page + "else", "digest": sum}, {"name": "TaraGhar-Windows.zip", "browser_download_url": page + tag + "/TaraGhar-Windows.zip", "digest": sum, "size": 5.0}]}
	check(Update.newer("v0.10", "0.9") and Update.newer("v1.0", "0.99") and not Update.newer("v0.9", "0.10") and not Update.newer("v0.19", "0.19"), "0.10 comes after 0.9")
	for wrong: Variant in [null, [], {}, {"message": "rate limit"}, {"tag_name": "v999.0"}, release.call("v0.1"), release.call("v" + ProjectSettings.get_setting("application/config/version")), release.call("v999.0", "https://example.org/"), release.call("v999.0", Update.PAGE, "")]:
		button.offer(wrong); check(not button.visible, "nothing to offer in %s" % [wrong])
	button.offer(release.call("v999.0")); check(button.visible and "999.0" in button.text, "a newer one shows: " + button.text)
	button._file = "res://project.godot"; check(not button._there(), "a wrong or half file is never put in place"); button._sum = FileAccess.get_sha256(button._file); check(button._there(), "the published one is")
	title.free()
	var place := "user://tidy_test/"; DirAccess.make_dir_recursive_absolute(place)
	for file: String in ["TaraGhar.apk", "0.24-TaraGhar.apk", "0.25-TaraGhar.apk", "0.26-TaraGhar.apk"]: FileAccess.open(place + file, FileAccess.WRITE).store_string("x")
	Update.tidy("0.25", place); check(DirAccess.get_files_at(place) == PackedStringArray(["0.26-TaraGhar.apk"]), "after an update the old download is thrown away (%s)" % [DirAccess.get_files_at(place)])
	Update.tidy("", place); check(DirAccess.get_files_at(place).is_empty(), "and before a new one is fetched, everything"); DirAccess.remove_absolute(place)
