@tool
extends Node3D
## Sun, moon, sky, coloured air and weather, all from Game.hour and Game.weather. The palettes are those of docs/style.md.
## Writes the shader globals night, wet, wind, sun_dir and air_*.

## hour: sky above, sky in the middle, air far (= the horizon), air near, air towards the sun, light, its strength, colour of the shade, its strength
const HOURS := {
	0.0: ["071526", "0c2636", "153a48", "102e3b", "1d4759", "9fc4ff", 0.12, "2f5f86", 0.73],
	4.8: ["071526", "0c2636", "153a48", "102e3b", "1d4759", "9fc4ff", 0.12, "2f5f86", 0.73],
	6.3: ["6f8bb0", "bda6c9", "f8cba6", "a994bd", "ffe0ac", "ffdf9f", 0.54, "8f8cc0", 1.08],
	8.0: ["5f9fc2", "b9cfd6", "f9e0bf", "a5aecb", "ffeac0", "ffe6b4", 1.04, "8a97cc", 1.16],
	10.5: ["2c93b4", "86cdd4", "e6efdd", "7fb9c4", "fff4d2", "fff2da", 1.29, "8199d4", 1.19],
	14.5: ["2c93b4", "8ccdd0", "ecefd6", "86b9c0", "fff2c8", "fff0d2", 1.29, "8199d4", 1.19],
	16.4: ["4c7fae", "c9b7b4", "fbd195", "b295a8", "ffe08e", "ffcf86", 1.33, "8687c4", 1.16],
	17.4: ["6a4a86", "e07b6a", "fba65c", "b06a86", "ffd873", "ffa659", 1.38, "8272b8", 1.12],
	18.4: ["4f3474", "d65f63", "f88a4c", "96527f", "ffc25c", "ff8344", 1.04, "7462ac", 1.01],
	19.3: ["1f2152", "6d3a7c", "d8604f", "5a3f7e", "f58a55", "e07f94", 0.21, "5a5a9c", 0.88],
	20.4: ["0a1a34", "142e4e", "1f3d56", "17334b", "284a60", "9fc4ff", 0.07, "35608c", 0.73],
	21.5: ["071526", "0c2636", "153a48", "102e3b", "1d4759", "9fc4ff", 0.12, "2f5f86", 0.73]}
## weather: its own sky and air, how much of them, light left, cloud cover, thickness of the air, wind
const WEATHER := {
	"clear": ["6f8f94", "8fa8a6", "a9bcb4", "748f89", "a9bcb4", 0.0, 1.0, 0.0, 0.5, 0.28],
	"mist": ["cfc8b8", "e9e0cc", "f2ebda", "d8d2c6", "fff3d8", 0.72, 0.45, 0.55, 5.5, 0.12],
	"overcast": ["6f8f94", "93aaa8", "b3c3ba", "7d9a94", "c0ccbf", 0.72, 0.30, 0.85, 1.0, 0.5],
	"rain": ["5a7a7e", "7a9592", "9bb0a8", "67857f", "9bb0a8", 0.92, 0.10, 1.0, 2.2, 0.62]}
const TURNING := 25.0           ## seconds for the weather to change
@export var materials: Array[ShaderMaterial] = []     ## the world's own materials, which need the finer details below
@export_range(0, 24, 0.1) var editor_hour := 17.4
var season: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/seasons.json")).autumn          ## the light of the season, scripts/world/season.gd
var gust := 1.0                         ## the wind on Kite hill while you fly a kite (scripts/village/kite.gd)
var _now: Array = []            ## the weather as it is now, somewhere between two rows of WEATHER
var _wet := 0.0
var _shade := 75.0             ## metres the shadows of the sun reach
var _rain := 0.0
var _here := -1.0
var _since := 1.0               ## seconds since the sky was painted; ten times a second is more often than anybody can see
@onready var sun: DirectionalLight3D = $Sun
@onready var env: Environment = $Environment.environment

func _ready() -> void:
	for m in materials: m.set_shader_parameter("horizon_map", preload("res://art/nature/horizon.png"))
	add_to_group("quality")
	set_quality(1 if Engine.is_editor_hint() else Settings.level())
	if not Engine.is_editor_hint(): Game.loaded.connect(jump)
	jump()

## Shadows with a clean edge suit the painted look and are the cheapest kind.
func set_quality(quality: int) -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if quality == 2 else RenderingServer.SHADOW_QUALITY_HARD)
	_shade = 45.0 if quality < 0 else 75.0

## Show the present weather at once: at the start and after loading a saved game.
func jump() -> void:
	_now = _read(WEATHER[_weather()])
	_rain = 1.0 if _weather() == "rain" else 0.0; _wet = _rain; _here = -1.0; _since = 1.0
	if _wet > 0.0: RenderingServer.global_shader_parameter_set("wet", _wet)

func _weather() -> String: return "clear" if Engine.is_editor_hint() else Game.weather
func _hour() -> float: return editor_hour if Engine.is_editor_hint() else Game.hour
static func _read(row: Array) -> Array: return row.map(func(v: Variant) -> Variant: return Color(v).srgb_to_linear() if v is String else v)
static func _mix(a: Array, b: Array, t: float) -> Array: return range(a.size()).map(func(i: int) -> Variant: return lerp(a[i], b[i], t))

static func way_to(compass: float, height: float) -> Vector3:
	var a := deg_to_rad(compass); var h := deg_to_rad(height)
	return Vector3(sin(a) * cos(h), sin(h), -cos(a) * cos(h))

## Compass and height of the sun in degrees. A winter sun: it stays in the south and sets in the river gorge, the only low gap in the walls.
static func sun_at(hour: float) -> Vector2:
	var t := (hour - 5.5) / 13.5
	if t > 0.0 and t < 1.0: return Vector2(100.0 + 122.0 * t, 60.0 * pow(sin(PI * t), 0.75))
	return Vector2(222.0 if hour > 12.0 else 100.0, -10.0 * minf(minf(fposmod(hour - 19.0, 24.0), fposmod(5.5 - hour, 24.0)), 2.0))

## The palette at this hour: a mix of the row before and the row after.
static func palette(hour: float) -> Array:
	var keys := HOURS.keys()
	var k := 0
	while k < keys.size() - 1 and hour >= keys[k + 1]: k += 1
	if k == keys.size() - 1: return _read(HOURS[keys[k]])
	return _mix(_read(HOURS[keys[k]]), _read(HOURS[keys[k + 1]]), smoothstep(keys[k], keys[k + 1], hour))

func _process(passed: float) -> void:
	_since += passed
	if _since < 0.1: return
	var delta := minf(_since, 0.2); _since = 0.0
	_now = _mix(_now, _read(WEATHER[_weather()]), 1.0 - exp(-delta * 4.0 / TURNING))
	var raining: bool = _weather() == "rain" and _now[7] > 0.8
	_rain = move_toward(_rain, 1.0 if raining else 0.0, delta / 14.0)
	var before := _wet
	_wet = move_toward(_wet, 1.0 if _rain > 0.3 else 0.0, delta / (45.0 if _rain > 0.3 else 300.0))
	var tell := RenderingServer.global_shader_parameter_set
	if _wet != before: tell.call("wet", _wet)
	tell.call("wind", _now[9] * gust * (0.85 + 0.3 * sin(Time.get_ticks_msec() * 0.00021)))

	var hour := _hour(); var row := palette(hour); var s := sun_at(hour); var cloud: float = maxf(_now[7], season.clouds)
	var night := smoothstep(0.0, -9.0, s.y)
	# weather paints over the hour, but never makes the night brighter
	var over: float = _now[5]; var lit := lerpf(1.0, 0.10, night) * lerpf(1.0, 0.75, smoothstep(12.0, 0.0, s.y))
	for i in 5: row[i] = (row[i] as Color).lerp(_now[i] * lit, over)
	row[7] = (row[7] as Color).lerp((_now[3] as Color) * 1.25, over * 0.6 * (1.0 - night))
	row[5] = (row[5] as Color) * Color(season.sun[0]).srgb_to_linear()
	var light: float = row[6] * _now[6] * season.sun[1]; var thick: float = _now[8] * season.air * lerpf(1.0, season.morning, smoothstep(9.0, 6.5, hour) * smoothstep(4.5, 6.0, hour))
	# one light: the sun by day, the moon by night. It is dimmed while a mountain hides it from where you stand
	var h := fposmod(hour - 18.6, 24.0) / 11.2
	var sun_way := way_to(s.x, s.y); var moon_way := way_to(120.0 + 110.0 * h, 22.0 + 34.0 * sin(PI * clampf(h, 0.0, 1.0)))
	var by_moon := s.y < -4.0; var way := moon_way if by_moon else sun_way
	light *= smoothstep(-4.0, -9.0, s.y) if by_moon else smoothstep(-4.0, 2.0, s.y)
	var here := _sun_here(way)
	_here = here if _here < 0.0 or Engine.is_editor_hint() else lerpf(_here, here, 1.0 - exp(-delta * 1.2))
	sun.light_energy = maxf(light * _here, 0.0001)
	sun.directional_shadow_max_distance = _shade if sun.light_energy > 0.02 else 1.0      # a shadow nobody can see is not drawn; it stays on, so no shader has to be built anew
	sun.light_color = (row[5] as Color).linear_to_srgb()
	sun.look_at_from_position(Vector3.ZERO, -way, Vector3.UP)
	env.ambient_light_color = (row[7] as Color).linear_to_srgb()
	env.ambient_light_energy = row[8] * lerpf(1.0, 1.15, over * (1.0 - night))
	tell.call("night", night); tell.call("sun_dir", sun_way if not by_moon else moon_way); tell.call("air_thick", thick)
	tell.call("air_far", (row[2] as Color).linear_to_srgb()); tell.call("air_near", (row[3] as Color).linear_to_srgb()); tell.call("air_sun", (row[4] as Color).linear_to_srgb())

	var compass := fposmod(rad_to_deg(atan2(way.x, -way.z)), 360.0); var at := [105.0, 150.0, 190.0, 215.0]; var side := Vector4.ZERO
	if compass <= at[0]: side.x = 1.0
	elif compass >= at[3]: side.w = 1.0
	else:
		for i in 3:
			if compass >= at[i] and compass <= at[i + 1]: side[i + 1] = inverse_lerp(at[i], at[i + 1], compass); side[i] = 1.0 - side[i + 1]
	var pale := (row[2] as Color).lerp(row[4], 0.35).lerp(Color(1, 1, 1) * (0.05 if night > 0.5 else 0.8), 0.18 * (1.0 - over)); var shade := (row[1] as Color).lerp(row[0], 0.35).lerp(row[3], 0.3)
	var said := {"horizon_mix": side, "sun_line": Vector2(way.y, 1.0 / _here), "sky_top": (row[0] as Color).linear_to_srgb(), "sky_mid": (row[1] as Color).linear_to_srgb(), "cloudy": cloud,
		"moon_dir": moon_way, "cloud_lit": pale.linear_to_srgb(), "cloud_dark": shade.linear_to_srgb(), "rain": _rain, "mist": maxf(_now[8] - 1.0, 0.0) / 4.5 * (1.0 - cloud * _rain) + 0.5 * smoothstep(9.2, 7.0, hour) * smoothstep(4.8, 6.2, hour)}
	for m in materials:
		for what: String in said: m.set_shader_parameter(what, said[what])

## How much of the sun reaches the camera over the mountains. Never quite 0, because the world's own shaders divide by it.
func _sun_here(way: Vector3) -> float:
	var camera := Land.camera(self)
	if camera == null: return 1.0
	var p := camera.global_position; var step := Vector2(way.x, way.z).normalized(); var rise := way.y / maxf(Vector2(way.x, way.z).length(), 0.01); var worst := INF
	var d := 40.0
	while d < 1900.0:
		var x := int(p.x + step.x * d) + 1024; var z := int(p.z + step.y * d) + 1024
		if x < 0 or z < 0 or x > 2047 or z > 2047: break
		worst = minf(worst, (p.y + rise * d - Land.heights[z * 2048 + x]) / d); d *= 1.06
	return clampf(smoothstep(-0.02, 0.05, worst), 0.04, 1.0)
