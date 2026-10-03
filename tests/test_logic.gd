extends Node
## Every logic test. Run: "$GODOT" --headless --path . res://tests/tests.tscn
## Each function starting with test_ runs by itself on a clean Game.

var failed := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		printerr("  FAILED: ", what)

func _ready() -> void:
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
	print("%d tests, %d failed" % [count, failed])
	get_tree().quit(1 if failed else 0)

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

func test_ground_knows_the_valley() -> void:
	var house: Array = Ground.world.house
	check(absf(Ground.height(house[0], house[2]) - house[1]) < 0.3, "the house stands on its yard")
	var river: Array = Ground.world.river[150]
	check(Ground.water_depth(river[0], river[2]) > 0.2, "there is water in the river")
	check(Ground.water_depth(house[0], house[2]) == 0.0, "the house is dry")
	check(Ground.surface(352, 138) == "dirt", "the road is dirt")
