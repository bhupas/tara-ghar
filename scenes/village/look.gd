extends Node3D
## Only for looking at village and farm before the world phase is merged: a sky, a sun and rough ground around the camera.

func _ready() -> void:
	if Game.has_flag("grown"):        # a picture of the beds in full growth: flags=grown
		var crops := ["mustard", "chilli", "radish", "potato", "pumpkin", "maize", "mustard", "maize"]
		for i in 8: Game.set_flag("bed_%d" % (i + 1), {"step": "growing", "crop": crops[i], "watered": i % 3 != 0, "grown": 1.0 if i != 6 else 0.5, "at": 0.0, "wet": 9.0})
	# for measuring what each part costs: flags=no_village,no_farm
	if Game.has_flag("no_village"): $Village.free()
	if Game.has_flag("no_farm"): $Farm.free()
	for i in 3: await get_tree().process_frame
	var camera := get_viewport().get_camera_3d()
	var at := camera.global_position.snappedf(1.0) if camera else Vector3.ZERO
	for size: Array in [[150, 1.0, 0.0], [130, 6.0, 140.0]]: add_child(_ground(at, size[0], size[1], size[2]))
	var h := Game.hour
	var high := sin((h - 6.0) / 12.0 * PI)
	var night := smoothstep(0.12, -0.12, high)
	# the hours of docs/style.md, roughly: near air, far air, sky top, sunlight
	var row := func(a: String) -> Array: return Array(a.split(" ")).map(func(c: String) -> Color: return Color(c))
	var day: Array = row.call("7fb0b4 a9cfd8 4fa3bd fff1dc"); var low: Array = row.call("a8788c f0a070 6d4a72 ffb070"); var dark: Array = row.call("123040 1c4452 081a2a 7fa0d8"); var rain: Array = row.call("7d9490 9fb0ac 7a918f c8d0cc")
	var now: Array = []
	for i in 4: now.append((rain[i] if Game.weather == "rain" else low[i].lerp(day[i], smoothstep(0.15, 0.6, high))).lerp(dark[i], night))
	var sun := Vector3(sin((12.0 - h) / 12.0 * PI) * 0.9, maxf(high, 0.0) * 0.75 + 0.2, 0.42).normalized()
	for key: String in ["air_near", "air_far", "air_sun"]: RenderingServer.global_shader_parameter_set(key, now[{"air_near": 0, "air_far": 1, "air_sun": 3 if night < 0.5 else 1}[key]])
	RenderingServer.global_shader_parameter_set("sun_dir", sun)
	RenderingServer.global_shader_parameter_set("air_thick", 3.0 if Game.weather == "rain" else 1.0)
	RenderingServer.global_shader_parameter_set("night", night)
	RenderingServer.global_shader_parameter_set("wet", 1.0 if Game.weather == "rain" else 0.0)
	$Sun.look_at_from_position(sun, Vector3.ZERO)
	$Sun.light_energy = lerpf(0.25 if Game.weather == "rain" else 1.5, 0.18, night)
	$Sun.light_color = now[3]
	var e: Environment = $Sky.environment
	var s: ProceduralSkyMaterial = e.sky.sky_material
	s.sky_top_color = now[2]; s.sky_horizon_color = now[1]; s.ground_horizon_color = now[1]; s.ground_bottom_color = now[0]
	e.ambient_light_energy = 0.75 if night < 0.5 else 1.1

func _ground(at: Vector3, half: int, step: float, hole: float) -> MeshInstance3D:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var index := PackedInt32Array(); var w := half * 2 + 1
	for j in w:
		for i in w:
			var x := at.x + (i - half) * step; var z := at.z + (j - half) * step; var k := Ground.kind(x, z)
			var far := maxf(absf(x - at.x), absf(z - at.z))
			v.append(Vector3(x, Ground.height(x, z) - (0.6 if step > 1.0 else 0.0) + (-4.0 if far < hole else 0.0), z)); n.append(Ground.normal(x, z))
			var grass := Color(0.11, 0.19, 0.055).lerp(Color(0.24, 0.27, 0.07), k.r).lerp(Color(0.05, 0.10, 0.045), k.b)
			c.append(grass.lerp(Color(0.27, 0.17, 0.10) if k.g > 0.7 else Color(0.25, 0.19, 0.13), clampf(k.g * 2.0, 0, 1)).lerp(Color(0.05, 0.12, 0.13), clampf(Ground.water_depth(x, z) * 3.0, 0, 1)))
			if i < w - 1 and j < w - 1: var a := j * w + i; index.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX] = v; arrays[Mesh.ARRAY_NORMAL] = n; arrays[Mesh.ARRAY_COLOR] = c; arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = "shader_type spatial;\n#include \"res://shaders/air.gdshaderinc\"\nvoid fragment() { ALBEDO = COLOR.rgb; ROUGHNESS = 1.0; FOG = air(VERTEX, INV_VIEW_MATRIX); }"; mesh.surface_set_material(0, m)
	var node := MeshInstance3D.new(); node.mesh = mesh; node.name = "Ground"
	return node
