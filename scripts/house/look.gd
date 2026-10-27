extends Node3D
## Only for looking at the house by itself: a plain sky and sun that follow Game.hour.

func _ready() -> void:
	var up := sin((Game.hour - 6.0) / 12.0 * PI)
	var day := clampf(up * 3.0, 0.0, 1.0)
	var low := 1.0 - clampf(up * 1.6, 0.0, 1.0)
	$Sun.rotation_degrees = Vector3(-maxf(rad_to_deg(asin(clampf(up, -1.0, 1.0))) * 0.75, 6.0), 90.0 - (Game.hour - 12.0) * 15.0 - 90.0, 0.0)
	$Sun.light_energy = 1.7 * day
	$Sun.light_color = Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.55, 0.28), low)
	$Sun.visible = day > 0.0
	var env: Environment = $Sky.environment
	var sky: ProceduralSkyMaterial = env.sky.sky_material
	var night := 1.0 - clampf(up * 2.5 + 0.55, 0.0, 1.0)
	sky.sky_top_color = Color(0.25, 0.42, 0.68).lerp(Color(0.010, 0.014, 0.035), night)
	sky.sky_horizon_color = Color(0.72, 0.76, 0.8).lerp(Color(0.95, 0.55, 0.32), low * (1.0 - night)).lerp(Color(0.02, 0.025, 0.05), night)
	sky.ground_horizon_color = sky.sky_horizon_color
	var row: Array = preload("res://scripts/world/sky.gd").palette(Game.hour)      # the same shade as in the valley
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = (row[7] as Color).linear_to_srgb()
	env.ambient_light_energy = row[8]
	RenderingServer.global_shader_parameter_set("night", night)
	var dusk := low * (1.0 - night)
	RenderingServer.global_shader_parameter_set("air_near", Color(0.45, 0.62, 0.66).lerp(Color(0.80, 0.45, 0.42), dusk).lerp(Color(0.05, 0.10, 0.17), night))
	RenderingServer.global_shader_parameter_set("air_far", Color(0.72, 0.84, 0.90).lerp(Color(0.98, 0.62, 0.38), dusk).lerp(Color(0.08, 0.15, 0.24), night))
	RenderingServer.global_shader_parameter_set("sun_dir", $Sun.global_basis.z)
