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

# ---- flying: scripts/village/flying.gd, without pictures

const HILL := Vector2(-643.0, 70.0)

func _take_off() -> Flying:
	var air := Flying.new(); air.start(Ground.on(HILL.x, HILL.y), -PI / 2)          # to the east, down the slope
	return air

## Flies on until something happens or the time is up. steer gives turn and push. Every step of the way must be a calm one.
func _glide(air: Flying, steer: Callable, seconds: float) -> String:
	var t := 0.0
	while t < seconds:
		var was := air.at; var wish: Vector2 = steer.call(t); var happened := air.step(1.0 / 30.0, wish.x, wish.y); t += 1.0 / 30.0
		var low := air.at.y - Ground.height(air.at.x, air.at.z)
		if low < -0.01 or absf(air.at.y - was.y) * 30.0 > 7.0 or air.at.distance_to(was) * 30.0 > 15.0 or absf(air.at.x) > 990.0 or absf(air.at.z) > 990.0:
			check(false, "a calm step at %s, %.1f m over the ground, %.1f m/s up" % [air.at, low, (air.at.y - was.y) * 30.0]); return "wrong"
		if happened: return happened
	return ""

func _soft(air: Flying, what: String) -> void:
	check(air.lands(air.at.x, air.at.z) and Ground.water_depth(air.at.x, air.at.z) == 0.0, "%s: on good ground at %s" % [what, air.at])
	check(air.rise > -1.3 and air.speed < 6.0, "%s: softly, not %.1f down and %.1f on" % [what, air.rise, air.speed])

func test_you_run_and_fly_and_come_down_by_yourself() -> void:
	var air := _take_off()
	check(_glide(air, func(_t: float) -> Vector2: return Vector2.ZERO, 5.0) == "" and not air.flying and air.at.distance_to(Ground.on(HILL.x, HILL.y)) < 0.1, "nothing happens until you run")
	check(_glide(air, func(_t: float) -> Vector2: return Vector2(0, 1), 6.0) == "up", "after a few steps the hill is gone")
	check(_glide(air, func(_t: float) -> Vector2: return Vector2.ZERO, 300.0) == "down", "it lands by itself"); _soft(air, "from the hill")
	check(air.at.distance_to(Ground.on(HILL.x, HILL.y)) > 300.0, "and well down in the valley, at %s" % air.at)

func test_faster_is_lower_and_braking_is_slower() -> void:
	var far := {}
	for push: float in [-1.0, 0.0, 1.0]:
		var air := Flying.new(); air.fly(Vector3(-200, 330, 60), -PI / 2); air.sun = 0.0
		_glide(air, func(_t: float) -> Vector2: return Vector2(0, push), 12.0); far[push] = Vector2(air.at.x + 200.0, 330.0 - air.at.y)
	check(far[-1.0].x < far[0.0].x and far[0.0].x < far[1.0].x, "forward is faster: %s" % far)
	check(far[1.0].y > far[0.0].y * 1.5, "and lower: %s" % far)

func test_braking_brings_you_down_when_you_have_had_enough() -> void:
	var air := Flying.new(); air.warm = PackedVector2Array([Vector2(-240, 250)]); air.fly(Vector3(-240, 0, 250), 0.6); air.at.y = Ground.height(-240, 250) + 110.0
	check(_glide(air, func(_t: float) -> Vector2: return Vector2(0.6, -1), 75.0) == "down", "from 110 m, even in warm air, in about a minute: still %.0f m up" % (air.at.y - Ground.height(air.at.x, air.at.z))); _soft(air, "braking")

func test_warm_air_and_the_slope_carry_you() -> void:
	var air := Flying.new(); air.warm = PackedVector2Array([Vector2(-400, 80)]); air.fly(Vector3(-400, 215, 105), -PI / 2)
	check(_glide(air, func(_t: float) -> Vector2: return Vector2(-0.8, 0), 60.0) == "" and air.at.y > 250.0, "circles in warm air go up: %.0f" % air.at.y)
	check(_glide(air, func(_t: float) -> Vector2: return Vector2(-0.8, 0), 200.0) == "" and air.at.y < Flying.TOP + 5.0, "but not for ever: %.0f" % air.at.y)
	air = Flying.new(); air.fly(Vector3(-400, 215, 105), -PI / 2); _glide(air, func(_t: float) -> Vector2: return Vector2(-0.8, 0), 20.0); check(air.at.y < 210.0, "without it they go down: %.0f" % air.at.y)
	air = _take_off(); _glide(air, func(_t: float) -> Vector2: return Vector2(0, 1), 6.0); var high := air.at.y
	_glide(air, func(t: float) -> Vector2: return Vector2(1.0 if t < 4.0 else 0.0, 0), 14.0); check(air.at.y > high - 3.0, "along the hillside you stay up: %.0f from %.0f" % [air.at.y, high])

func test_nobody_gets_hurt() -> void:
	var dice := RandomNumberGenerator.new(); dice.seed = 44
	for i in 60:
		var from := Vector2(dice.randf_range(-800, 800), dice.randf_range(-800, 800)); var air := Flying.new(); air.fly(Ground.on(from.x, from.y) + Vector3.UP * dice.randf_range(20.0, 120.0), dice.randf_range(-PI, PI))
		if air.at.y > Flying.TOP: continue
		var a := dice.randf_range(-1, 1); var b := dice.randf_range(0.05, 0.5); var push := dice.randf_range(-1, 1)
		var happened := _glide(air, func(t: float) -> Vector2: return Vector2(clampf(a + sin(t * b), -1, 1), push), 600.0)
		if happened == "": happened = _glide(air, func(_t: float) -> Vector2: return Vector2(0, -1), 200.0)          # still up after ten minutes: braking brings you down
		check(happened == "down", "flight %d from %s lands (%s at %s)" % [i, from, happened, air.at])
		if happened == "down": _soft(air, "flight %d" % i)

func test_water_and_rock_carry_you_on() -> void:
	var lake: Array = Ground.world.lake; var river: Array = Ground.world.river[330]; var cliffs: Array = Ground.world.places.cliffs
	for spot: Array in [[lake[0], lake[2], "the lake"], [river[0], river[2], "the river"], [cliffs[0], cliffs[2], "the cliffs"]]:
		var air := Flying.new(); air.fly(Ground.on(spot[0], spot[1]) + Vector3.UP * 14.0, 0.7)
		check(_glide(air, func(_t: float) -> Vector2: return Vector2(0, -1), 200.0) == "down", "from %s to dry ground" % spot[2]); _soft(air, spot[2])

## No cabin of the ropeway comes near the ground, a tree, a roof or whoever is on the road.
func test_the_ropeway_touches_nothing() -> void:
	var village: Node3D = load("res://scenes/village.tscn").instantiate(); add_child(village); await get_tree().process_frame; var way: Path3D = village.get_node("Ropeway/Way"); var trees: Node3D = world.get_node("Trees"); var tops: Array[AABB] = []
	var from: Vector3 = village.get_node("Ropeway/Hut_east").position; var to: Vector3 = village.get_node("Ropeway/Hut_west").position; var ends := [Vector2(from.x, from.z), Vector2(to.x, to.z)]
	for square: Array in trees._groups[0].values(): for group: Array in square: for n in range(group[1] * 16, (group[1] + group[2]) * 16, 16):
		var spot := Vector2(trees._rows[n + 3], trees._rows[n + 11])
		if spot.distance_to(Geometry2D.get_closest_point_to_segment(spot, ends[0], ends[1])) < 9.0: tops.append(AABB(Vector3(spot.x - 3.0, 0, spot.y - 3.0), Vector3(6, trees._rows[n + 7] + trees._shapes[0][group[0]].get_aabb().end.y * trees._rows[n + 13], 6)))
	check(tops.size() > 50, "the ropeway crosses the woods, not %d trees" % tops.size())
	for part: MeshInstance3D in village.find_children("Far*", "MeshInstance3D", true, false): if not village.get_node("Ropeway").is_ancestor_of(part): tops.append(part.global_transform * part.get_aabb())
	for s in range(0, int(way.curve.get_baked_length()), 2):
		var at := way.to_global(way.curve.sample_baked(s)); var foot := at.y - 5.0; var over := foot - Ground.height(at.x, at.z)
		check(over > 3.0, "%.1f m over the ground at %s" % [over, at])
		for box in tops: if at.x > box.position.x - 1.7 and at.x < box.end.x + 1.7 and at.z > box.position.z - 1.7 and at.z < box.end.z + 1.7: check(foot > box.end.y + 2.0, "%.1f m over a tree or a roof at %s" % [foot - box.end.y, at])
		for road: Array in Ground.world.roads.values(): for p: Array in road: if Vector2(p[0] - at.x, p[2] - at.z).length() < 7.0: check(foot > p[1] + 9.0, "%.1f m over the road at %s" % [foot - p[1], at])
	village.free()
