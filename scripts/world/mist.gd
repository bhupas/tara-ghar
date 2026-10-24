@tool
extends MeshInstance3D
## Strands of mist that lie on the river, the lake and the low fields on cool mornings.

func _ready() -> void:
	var dice := RandomNumberGenerator.new(); dice.seed = 11; var all := []; var world := Land.world
	for i in range(0, (world.river as Array).size(), 11):
		var p: Array = world.river[i]
		if absf(p[2]) < 940.0: all.append(_strand(Vector3(p[0] + dice.randf_range(-30, 30), p[1] + dice.randf_range(5, 13), p[2]), dice))
	for i in 5: all.append(_strand(Vector3(world.lake[0] + dice.randf_range(-40, 40), world.lake[1] + dice.randf_range(3, 9), world.lake[2] + dice.randf_range(-30, 30)), dice))
	for i in 34:
		var x := dice.randf_range(-430, 380); var z := dice.randf_range(-420, 620)
		all.append(_strand(Vector3(x, Land.heights[(int(z) + 1024) * 2048 + int(x) + 1024] + dice.randf_range(8, 20), z), dice))
	mesh = Quads.mesh(all)
	material_override.set_shader_parameter("height_map", Land.picture)

func _strand(at: Vector3, dice: RandomNumberGenerator) -> Array:
	return [at, Vector2(dice.randf_range(38, 80), dice.randf_range(6, 12)), Color(dice.randf(), 0, 0)]

func _process(_delta: float) -> void: visible = float(material_override.get_shader_parameter("mist")) > 0.004
