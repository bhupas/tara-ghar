@tool
extends Node3D
## Sun, moon, sky, haze and weather, all from Game.hour and Game.weather. Also writes the shader globals night, wet, wind and snow.

## One row for each height of the sun in degrees; everything between two rows is mixed. Colours are linear light.
## sun colour * strength, sky overhead, sky at the horizon, glow round the sun, haze, light from the sky, haze per metre
const LIGHT := [
	[-14.0, Vector3(0, 0, 0), Vector3(0.0035, 0.006, 0.016), Vector3(0.010, 0.016, 0.032), Vector3(0, 0, 0), Vector3(0.008, 0.013, 0.026), 1.2, 0.00026],
	[-6.0, Vector3(0, 0, 0), Vector3(0.016, 0.030, 0.085), Vector3(0.12, 0.09, 0.12), Vector3(0.20, 0.07, 0.04), Vector3(0.050, 0.052, 0.085), 1.2, 0.00032],
	[1.0, Vector3(0.9, 0.30, 0.10), Vector3(0.050, 0.105, 0.26), Vector3(0.52, 0.30, 0.22), Vector3(0.95, 0.36, 0.10), Vector3(0.24, 0.17, 0.17), 1.2, 0.00034],
	[14.0, Vector3(2.7, 1.42, 0.58), Vector3(0.095, 0.20, 0.42), Vector3(0.66, 0.52, 0.40), Vector3(1.0, 0.55, 0.20), Vector3(0.44, 0.38, 0.34), 1.2, 0.00030],
	[32.0, Vector3(3.5, 2.25, 1.15), Vector3(0.105, 0.235, 0.50), Vector3(0.60, 0.60, 0.56), Vector3(0.80, 0.55, 0.28), Vector3(0.46, 0.50, 0.52), 1.15, 0.00026],
	[62.0, Vector3(3.7, 3.25, 2.55), Vector3(0.095, 0.235, 0.56), Vector3(0.52, 0.63, 0.74), Vector3(0.35, 0.32, 0.25), Vector3(0.46, 0.56, 0.66), 1.1, 0.00022]]
## cloud cover, haze times, ground mist, wind
const WEATHER := {"clear": [0.12, 1.0, 0.25, 0.28], "mist": [0.35, 3.2, 1.0, 0.12], "overcast": [0.88, 1.8, 0.35, 0.5], "rain": [1.0, 4.2, 0.55, 0.62]}
const TURNING := 30.0           ## seconds for the weather to change
@export var materials: Array[ShaderMaterial] = []     ## everything that must know where the sun is
@export_range(0, 24, 0.1) var editor_hour := 17.4
var _now: Array = [0.12, 1.0, 0.25, 0.28]
var _wet := 0.0
var _rain := 0.0
var _painted := [-1.0, -1.0]     ## hour and cloud that the soft sky light was last made for
var _wait := 0.0
var _here := -1.0
@onready var sun: DirectionalLight3D = $Sun
@onready var env: Environment = $Environment.environment

func _ready() -> void:
	for m in materials: m.set_shader_parameter("horizon_map", preload("res://art/nature/horizon.png"))
	RenderingServer.global_shader_parameter_set("snow", 0.0)
	if not Engine.is_editor_hint(): Game.loaded.connect(_jump)
	_jump()

## Show the present weather at once: at the start and after loading a saved game.
func _jump() -> void:
	_now = WEATHER[_weather()].duplicate()
	_rain = 1.0 if _weather() == "rain" else 0.0; _wet = _rain
	if _wet > 0.0: RenderingServer.global_shader_parameter_set("wet", _wet)
	_painted = [-1.0, -1.0]; _wait = 0.0; _here = -1.0

func _weather() -> String: return "clear" if Engine.is_editor_hint() else Game.weather
func _hour() -> float: return editor_hour if Engine.is_editor_hint() else Game.hour

static func way_to(compass: float, height: float) -> Vector3:
	var a := deg_to_rad(compass); var h := deg_to_rad(height)
	return Vector3(sin(a) * cos(h), sin(h), -cos(a) * cos(h))

## Compass and height of the sun in degrees. A winter sun: it stays in the south and sets in the river gorge, the only low gap in the walls.
static func sun_at(hour: float) -> Vector2:
	var t := (hour - 5.5) / 13.5
	if t > 0.0 and t < 1.0: return Vector2(100.0 + 118.0 * t, 62.0 * pow(sin(PI * t), 0.7))
	return Vector2(218.0 if hour > 12.0 else 100.0, -10.0 * minf(minf(fposmod(hour - 19.0, 24.0), fposmod(5.5 - hour, 24.0)), 2.0))

func _process(delta: float) -> void:
	var target: Array = WEATHER[_weather()]
	for i in 4: _now[i] = move_toward(_now[i], target[i], delta / TURNING * (3.2 if i == 1 else 1.0))
	var raining := _weather() == "rain"
	_rain = move_toward(_rain, 1.0 if raining and _now[0] > 0.8 else 0.0, delta / 14.0)
	var before := _wet
	_wet = move_toward(_wet, 1.0 if _rain > 0.3 else 0.0, delta / (45.0 if _rain > 0.3 else 300.0))
	if _wet != before: RenderingServer.global_shader_parameter_set("wet", _wet)
	RenderingServer.global_shader_parameter_set("wind", _now[3] * (0.85 + 0.3 * sin(Time.get_ticks_msec() * 0.00021)))
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.1
		_paint()

func _paint() -> void:
	var hour := _hour()
	var s := sun_at(hour)
	var k := 0
	while k < LIGHT.size() - 2 and s.y > LIGHT[k + 1][0]: k += 1
	var f := clampf(inverse_lerp(LIGHT[k][0], LIGHT[k + 1][0], s.y), 0.0, 1.0)
	var row := []
	for i in range(1, 8): row.append(lerp(LIGHT[k][i], LIGHT[k + 1][i], f))
	var night := smoothstep(0.0, -10.0, s.y)
	var cloud: float = _now[0]; var dull := smoothstep(0.3, 1.0, cloud)
	var sun_way := way_to(s.x, s.y)
	var h := fposmod(hour - 18.5, 24.0) / 11.5
	var moon_way := way_to(105.0 + 150.0 * h, 14.0 + 40.0 * sin(PI * clampf(h, 0.0, 1.0)))
	# clouds take the colour out of the sky
	var grey := func(c: Vector3, amount: float) -> Vector3: return c.lerp(Vector3.ONE * (c.x * 0.3 + c.y * 0.5 + c.z * 0.2), amount)
	var top: Vector3 = grey.call(row[1], dull * 0.85) * lerpf(1.0, 0.95, dull)
	var low: Vector3 = grey.call(row[2], dull * 0.85) * lerpf(1.0, 0.62, dull)
	var glow: Vector3 = row[3] * (1.0 - dull * 0.9)
	var haze: Vector3 = grey.call(row[4], dull * 0.8) * lerpf(1.0, 0.62, dull)
	# one light: the sun by day, the moon by night. It is dimmed while a mountain hides it from where you stand
	var by_moon := s.y < -5.0
	var way := moon_way if by_moon else sun_way
	var light: Vector3 = Vector3(0.10, 0.15, 0.27) * smoothstep(-5.0, -10.0, s.y) * smoothstep(1.0, 0.93, h) if by_moon else row[0]
	light *= 1.0 - dull * 0.93
	var here := _sun_here(way)
	_here = here if _here < 0.0 else lerpf(_here, here, 0.12); here = _here       # step out of a mountain's shadow slowly
	var strength := maxf(maxf(light.x, light.y), light.z)
	sun.light_energy = maxf(strength * here, 0.0001) ; sun.visible = strength > 0.001
	sun.light_color = Color(light.x / maxf(strength, 0.0001), light.y / maxf(strength, 0.0001), light.z / maxf(strength, 0.0001)).linear_to_srgb()
	sun.look_at_from_position(Vector3.ZERO, -way, Vector3.UP if absf(way.y) < 0.99 else Vector3.RIGHT)
	var compass := fposmod(rad_to_deg(atan2(way.x, -way.z)), 360.0)
	var at := [105.0, 150.0, 190.0, 215.0]; var mix_ := Vector4.ZERO
	if compass <= 105.0: mix_.x = 1.0
	elif compass >= 215.0: mix_.w = 1.0
	else:
		for i in 3:
			if compass >= at[i] and compass <= at[i + 1]:
				var g := inverse_lerp(at[i], at[i + 1], compass); mix_[i] = 1.0 - g; mix_[i + 1] = g
	var clouds_lit: Vector3 = (row[0] * 0.20 + row[2] * 0.55 + Vector3(0.006, 0.008, 0.012)) if not by_moon else Vector3(0.016, 0.021, 0.034)
	var said := {"horizon_mix": mix_, "sun_line": Vector2(way.y, 1.0 / here), "sky_top": top, "sky_low": low, "sky_glow": glow, "sun_dir": sun_way, "cloudy": dull, "night": night,
		"moon_dir": moon_way, "sun_colour": row[0] * 0.5, "cloud_lit": grey.call(clouds_lit, dull) * lerpf(1.0, 0.62, dull), "cloud_dark": grey.call(row[1] * 0.9 + row[2] * 0.30, 0.3 + dull * 0.6) * lerpf(1.0, 0.72, dull), "haze": haze, "mist": _now[2], "rain": _rain}
	for m in materials:
		for name_: String in said: m.set_shader_parameter(name_, said[name_])
	_soft_light(said, row, s, haze)
	env.ambient_light_energy = row[5] * lerpf(1.0, 0.95, dull)
	env.fog_light_color = Color(haze.x, haze.y, haze.z).linear_to_srgb()
	env.fog_density = row[6] * _now[1]
	RenderingServer.global_shader_parameter_set("night", night)

## The light the whole sky sends down. The engine blurs it again after every change, so only change it when it shows.
func _soft_light(said: Dictionary, row: Array, s: Vector2, haze: Vector3) -> void:
	if absf(_hour() - _painted[0]) < 0.04 and absf(_now[0] - _painted[1]) < 0.03: return
	_painted = [_hour(), _now[0]]
	var dome := env.sky.sky_material as ShaderMaterial
	for name_: String in ["sky_top", "sky_low", "sky_glow", "sun_dir", "cloudy"]: dome.set_shader_parameter(name_, said[name_])
	dome.set_shader_parameter("ground_glow", (row[0] * maxf(sin(deg_to_rad(maxf(s.y, 0.0))), 0.0) * Vector3(0.05, 0.055, 0.03) + haze * 0.18))

## How much of the sun reaches the camera over the mountains, never quite 0 because the world's own shaders divide by it.
func _sun_here(way: Vector3) -> float:
	var camera := Land.camera(self)
	if camera == null: return 1.0
	var p := camera.global_position; var step := Vector2(way.x, way.z).normalized(); var rise := way.y / maxf(Vector2(way.x, way.z).length(), 0.01); var worst := INF
	var d := 40.0
	while d < 1900.0:
		var x := int(p.x + step.x * d) + 1024; var z := int(p.z + step.y * d) + 1024
		if x < 0 or z < 0 or x > 2047 or z > 2047: break
		worst = minf(worst, (p.y + rise * d - Land.heights[z * 2048 + x]) / d); d *= 1.04
	return clampf(smoothstep(-0.02, 0.05, worst), 0.04, 1.0)
