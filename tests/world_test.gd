extends Node
## The seasons and their weather. Run: "$GODOT" --headless --path . res://tests/world_test.tscn

var failed := 0
var world: Node3D

func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		printerr("  FAILED: ", what)

func _ready() -> void:
	Game.save_path = "user://world_test_save"
	world = load("res://scenes/world.tscn").instantiate(); add_child(world)
	var count := 0
	for method in get_method_list():
		if method.name.begins_with("test_"):
			Game.reset(); Game.loaded.emit()
			print(method.name)
			await call(method.name)
			count += 1
	for ending in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(Game.save_path + ending)
	print("%d tests, %d failed" % [count, failed])
	get_tree().quit(1 if failed else 0)

func _wait() -> void: world.get_node("Season")._weather()

## the first day and hour of this season with this weather
func _find(season: String, weather: String, from := 1) -> Array:
	for day in range(from, from + 30):
		for half in 48: if Season.weather_at(season, day, half * 0.5) == weather: return [day, half * 0.5]
	return []

func test_every_season_has_a_whole_row() -> void:
	check(Season.rows.keys().slice(1) == ["autumn", "winter", "spring", "monsoon", "dashain", "tihar"], "six seasons")
	for season: String in Season.rows.keys().slice(1):
		check(Season.rows[season].keys() == Season.rows.autumn.keys(), season + " has every number")
		check(Season.rows[season].fields.size() == (0 if season == "autumn" else 5), season + " has five crops")

func test_the_weather_of_the_seasons() -> void:
	var wet := {}; var mist := 0
	for season: String in Season.rows.keys().slice(1):
		wet[season] = 0
		for day in range(1, 101):
			var today := range(48).map(func(half: int) -> String: return Season.weather_at(season, day, half * 0.5))
			check(today == range(48).map(func(half: int) -> String: return Season.weather_at(season, day, half * 0.5)), "one day has one weather")
			if "rain" in today: wet[season] += 1; check(today[today.find("rain") - 1] == "overcast", "clouds come before the rain")
			if season == "winter" and "mist" in today: mist += 1; check(today.rfind("mist") < 18, "the mist is gone at nine")
	check(wet.autumn == 0 and wet.winter == 0 and wet.dashain == 0 and wet.tihar == 0, "dry seasons: %s" % wet)
	check(wet.monsoon > 75 and wet.monsoon < 98, "a shower on most days of the monsoon, not %d of 100" % wet.monsoon)
	check(mist > 60 and mist < 90, "mist on most winter mornings, not %d of 100" % mist)

func test_the_story_overrules_the_season() -> void:
	Game.set_flag("season", "monsoon"); var wet := _find("monsoon", "rain")
	Game.day = wet[0]; Game.hour = wet[1]; _wait(); check(Game.weather == "rain", "it rains by itself")
	Story.run(["weather:clear"]); _wait(); check(Game.weather == "clear", "the story clears the sky")
	Game.hour += 0.5; _wait(); check(Game.weather == "clear", "for the whole day")
	wet = _find("monsoon", "rain", wet[0] + 1); Game.day = wet[0]; Game.hour = wet[1]; _wait(); check(Game.weather == "rain", "the next shower comes")
	Game.set_flag("season", "autumn"); _wait(); check(Game.weather == "clear", "a new season, a new sky")
	Story.run(["weather:rain"]); Game.day += 1; _wait(); check(Game.weather == "rain", "the story's rain lasts over night")
	Game.save(); Game.reset(); Game.load_save(); _wait(); check(Game.weather == "rain", "and over a saved game")
	Story.run(["weather:clear"]); Game.day += 1; _wait(); check(Game.weather == "clear", "until the story ends it")

func test_a_kite_needs_the_wind_or_you() -> void:
	for start in 8:
		check(_fly(start * 4.1, false) == "fell", "in a lull a kite sinks"); check(_fly(start * 4.1, true) == "stands", "whoever pulls in a lull gets it up, whenever he begins")

func _fly(t: float, helps: bool) -> String:
	var kite := Kiting.new(); var end := ""
	for i in 60 * 90:
		var wind := Kiting.gust(t + i / 60.0)
		if helps and wind < 0.4: kite.pull()
		end = kite.step(1.0 / 60.0, wind, helps and wind > 0.5, false)
		if end: break
	return end

func test_the_year_turns() -> void:
	var trees := world.get_node("Trees"); var grass: ShaderMaterial = world.get_node("Plants/Grass").material
	check(not Season.snow_at(-170, -800) and Season.snow_at(-520, -820), "in autumn there is snow on the pass and none on the pasture")
	Game.set_flag("season", "winter")
	check(Ground.surface(-170, -800) == "snow", "snow under the feet at the pasture"); check(world.get_node("Sky").season == Season.rows.winter and trees.bare > 0.1 and grass.get_shader_parameter("size") < 1.0, "winter: bare trees, low grass")
	check(Season.snow_at(-170, -800) and not Season.snow_at(-116, 46), "snow on the pasture, none in the village")
	Game.set_flag("season", "monsoon"); check(not Season.snow_at(-170, -800) and trees.bare == 0.0, "and gone in the monsoon")
	Game.set_flag("season", "tihar"); Game.save(); Game.reset(); Game.loaded.emit(); check(world.get_node("Season").shown == "autumn", "a new story begins in autumn")
	Game.load_save(); check(world.get_node("Season").shown == "tihar", "a saved one where it was")

## One shape stored differently needs a shader of its own, and the road stutters when the first of its kind comes near.
func test_all_shapes_of_a_forest_are_stored_alike() -> void:
	for file: String in ["trees", "stones"]:
		var model := (load("res://art/nature/%s.glb" % file) as PackedScene).instantiate(); var ways := {}
		for one: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false): ways[one.mesh.surface_get_format(0)] = one.name
		check(ways.size() == 1, "%s in one format, not %s" % [file, ways]); model.free()
