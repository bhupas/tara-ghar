extends Node3D
## Only for looking at village and farm before the world phase is merged: a sky, a sun and rough ground around the camera.

func _ready() -> void:
	for i in 3: await get_tree().process_frame
	var camera := get_viewport().get_camera_3d()
	var at := camera.global_position.snappedf(1.0) if camera else Vector3.ZERO
	for size: Array in [[150, 1.0, 0.0], [130, 6.0, 140.0]]: add_child(_ground(at, size[0], size[1], size[2]))
	var h := Game.hour
	var high := sin((h - 6.0) / 12.0 * PI)
	var night := smoothstep(0.12, -0.12, high)
	RenderingServer.global_shader_parameter_set("night", night)
	RenderingServer.global_shader_parameter_set("wet", 1.0 if Game.weather == "rain" else 0.0)
	$Sun.rotation = Vector3(-maxf(asin(clampf(high, -1, 1)) * 0.75, 0.12), (12.0 - h) / 12.0 * PI * 0.9 + 0.4, 0)
	$Sun.light_energy = lerpf(0.5 if Game.weather == "rain" else 3.4, 0.12, night)
	$Sun.light_color = Color(0.6, 0.7, 1.0) if night > 0.5 else Color(1.0, 0.74, 0.5).lerp(Color(1.0, 0.95, 0.86), clampf(high * 1.6, 0, 1))
	var e: Environment = $Sky.environment
	var s: ProceduralSkyMaterial = e.sky.sky_material
	var dim := 1.0 - 0.985 * night
	s.sky_top_color = Color(0.20, 0.36, 0.66) * dim + Color(0.004, 0.007, 0.02); s.sky_horizon_color = Color(0.72, 0.76, 0.82) * dim + Color(0.006, 0.01, 0.024)
	s.ground_horizon_color = s.sky_horizon_color; s.ground_bottom_color = Color(0.25, 0.25, 0.2) * dim
	e.fog_light_color = s.sky_horizon_color; e.ambient_light_energy = 1.0

func _ground(at: Vector3, half: int, step: float, hole: float) -> MeshInstance3D:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var index := PackedInt32Array(); var w := half * 2 + 1
	for j in w:
		for i in w:
			var x := at.x + (i - half) * step; var z := at.z + (j - half) * step; var k := Ground.kind(x, z)
			var far := maxf(absf(x - at.x), absf(z - at.z))
			v.append(Vector3(x, Ground.height(x, z) - (0.6 if step > 1.0 else 0.0) + (-4.0 if far < hole else 0.0), z)); n.append(Ground.normal(x, z))
			var grass := Color(0.085, 0.13, 0.035).lerp(Color(0.17, 0.21, 0.05), k.r).lerp(Color(0.05, 0.075, 0.025), k.b)
			c.append(grass.lerp(Color(0.27, 0.17, 0.10) if k.g > 0.7 else Color(0.25, 0.19, 0.13), clampf(k.g * 2.0, 0, 1)).lerp(Color(0.05, 0.12, 0.13), clampf(Ground.water_depth(x, z) * 3.0, 0, 1)))
			if i < w - 1 and j < w - 1: var a := j * w + i; index.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX] = v; arrays[Mesh.ARRAY_NORMAL] = n; arrays[Mesh.ARRAY_COLOR] = c; arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = 1.0; mesh.surface_set_material(0, m)
	var node := MeshInstance3D.new(); node.mesh = mesh; node.name = "Ground"
	return node
