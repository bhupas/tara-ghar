class_name Season
extends Node
## The time of the year: colours, snow, flowers, rice, and the weather that comes by itself. data/seasons.json holds one row for each.
## The story turns the year with the flag "season" while the screen is dark. The painted maps are made anew once; afterwards a season costs nothing.

const TREES := {"leaves": [0, 1, 2], "oak": [3], "pine": [4, 5], "rhododendron": [6], "bamboo": [7]}          ## which trees (TREES in tools/nature.py) take which colour
const SIZE := 2048
static var rows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/seasons.json"))
static var _ways: Image                 ## the ways of the season you see, 2 m a pixel; null while it is autumn

@export var maker: Shader = preload("res://shaders/world/season.gdshader")
var shown := "autumn"
var _hour := -1.0
var _wait := 0.0
var _own := false                       ## it is this script that changes the weather
@onready var sky: Node3D = $"../Sky"
@onready var ground: ShaderMaterial = $"../Ground".material
@onready var autumn := {"colour_map": ground.get_shader_parameter("colour_map"), "way_map": ground.get_shader_parameter("way_map")}

static func now() -> String: return Game.flags.get("season", "autumn")

## Does snow lie here now? For feet and tyres.
static func snow_at(x: float, z: float) -> bool:
	if _ways == null: return Ground.kind(x, z).a > 0.5 if now() == "autumn" else Ground.height(x, z) > rows[now()].snow
	var blue := _ways.get_pixel(clampi(int(x + 1024.0) / 2, 0, 1023), clampi(int(z + 1024.0) / 2, 0, 1023)).b
	return blue > 0.05 and blue < 0.3

## The weather a day has by itself: the same day always has the same.
static func weather_at(season: String, day: int, hour: float) -> String:
	var row: Dictionary = rows[season]
	var dice := func(what: String) -> float: return rand_from_seed(hash(what) + day)[0] / 4294967295.0
	if hour > 4.0 and hour < 9.0 and dice.call("mist") < row.mist: return "mist"
	if dice.call("shower") >= row.showers: return "clear"
	var from := lerpf(9.0, 18.5, dice.call("from")); var to: float = from + lerpf(1.5, 3.5, dice.call("long"))
	return "rain" if hour >= from and hour < to else "overcast" if hour >= from - 0.8 and hour < to + 0.6 else "clear"

func _ready() -> void:
	Ground.snow_lies = snow_at
	Game.flag_set.connect(func(flag: String, _v: Variant) -> void: if flag == "season": Game.flags.erase("story_sky"); turn())
	Game.loaded.connect(turn)
	Game.weather_changed.connect(func(weather: String) -> void: if not _own: Game.flags.story_sky = [weather, Game.day])
	turn()

func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0: return
	_wait = 0.5
	_weather()
	if Game.weather == "rain" and Game.hour > 16.5 and rows[shown].showers > 0.5 and randf() < 0.5 / 25.0:
		var ear := Land.camera(self)
		if ear: Sound.play("thunder_far", ear.global_position + Vector3(randf_range(-90, 90), 40, randf_range(-90, 90)))

## What the story said last stays: rain until the story ends it, a clear sky for the rest of that day.
func _weather() -> void:
	var slept := absf(Game.hour - _hour) > 0.5 and _hour >= 0.0; _hour = Game.hour
	var story: Array = Game.flags.get("story_sky", ["clear", 0])
	if story[0] != "clear" or int(story[1]) == Game.day: return
	var weather := weather_at(shown, Game.day, Game.hour)
	if weather == Game.weather: return
	_own = true; Game.weather = weather; _own = false
	if slept: sky.jump()          # you wake up in it

## Show the season the story is in.
func turn() -> void:
	_hour = -1.0
	if now() != shown:
		shown = now(); _paint(rows[shown])
	_weather(); sky.jump()

func _paint(row: Dictionary) -> void:
	sky.season = row
	var grass := _linear(row.grass); ground.set_shader_parameter("verge", Vector3(0.42, 0.37, 0.11).lerp(Vector3(grass.x, grass.y, grass.z) * 1.2, grass.w))
	for paint: ShaderMaterial in $"../Trees".levels + $"../Stones".levels: paint.set_shader_parameter("snow", row.snow + 120.0 * row.blown)
	var leaves := PackedVector4Array(); leaves.resize(9)
	for what: String in TREES: for kind: int in TREES[what]: leaves[kind] = _linear(row[what])
	for paint: ShaderMaterial in $"../Trees".levels:
		paint.set_shader_parameter("leaves", leaves); paint.set_shader_parameter("petals", row.petals); paint.set_shader_parameter("blossom", _linear(row.blossom))
	$"../Trees".bare = row.bare
	var plants := $"../Plants"
	plants.get_node("Grass").material.set_shader_parameter("size", row.tall)
	for one: Node in plants.get_children():
		var paint: ShaderMaterial = one.material
		paint.set_shader_parameter("leaf", _linear(row.leaves if one.name == "Bushes" else row.grass))
		paint.set_shader_parameter("rows", row.water)
	for what: String in ["Flowers", "Violets"]:
		var some: ShaderMaterial = plants.get_node(what).material; var f: Array = row[what.to_lower()]
		some.set_shader_parameter("likes", Vector4(f[1], f[1] * (0.15 if what == "Flowers" else 2.0), 0.0, f[0])); some.set_shader_parameter("patches", Vector2(f[2], 1.0)); some.set_shader_parameter("size", f[3])
		some.set_shader_parameter("petal_a", Color(f[4])); some.set_shader_parameter("petal_b", Color(f[5])); some.set_shader_parameter("top", f[6] if f.size() > 6 else 9999.0)
	_maps(row)

static func _linear(row: Array) -> Vector4:
	var c := Color(row[0]).srgb_to_linear()
	return Vector4(c.r, c.g, c.b, row[1])

## Two pictures of the whole valley, painted by the graphics chip in a few frames.
func _maps(row: Dictionary) -> void:
	var made := autumn.duplicate(); _ways = null
	if row.fields and DisplayServer.get_name() != "headless":
		var view := SubViewport.new(); view.size = Vector2i(SIZE, SIZE); view.disable_3d = true; view.transparent_bg = true
		var sheet := ColorRect.new(); sheet.size = view.size; var paint := ShaderMaterial.new(); paint.shader = maker; sheet.material = paint
		var fields := PackedVector4Array(row.fields.map(_linear))
		var said := autumn.merged({"kinds_map": ground.get_shader_parameter("kinds_map"), "bump_map": ground.get_shader_parameter("bump_map"), "noise": ground.get_shader_parameter("noise"),
			"crops_map": load("res://art/nature/crops.png"), "height_map": Land.picture, "grass": _linear(row.grass), "snow": row.snow, "blown": row.blown, "fields": fields, "water": row.water})
		for what: String in said: paint.set_shader_parameter(what, said[what])
		view.add_child(sheet); add_child(view)
		for what: String in made:
			paint.set_shader_parameter("ways", what == "way_map")
			view.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			var picture := view.get_texture().get_image()
			if what == "colour_map": picture.generate_mipmaps()
			made[what] = ImageTexture.create_from_image(picture)
			if what == "way_map": picture.resize(SIZE / 2, SIZE / 2, Image.INTERPOLATE_NEAREST); _ways = picture
		view.queue_free()
		if row != rows[now()]: return          # it has turned again in the meantime
	for paint: ShaderMaterial in sky.materials:
		for what: String in made: if paint.get_shader_parameter(what): paint.set_shader_parameter(what, made[what])
