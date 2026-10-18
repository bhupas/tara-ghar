@tool
extends MeshInstance3D
## Three rings of mountains beyond the edge of the map: two ridges and the white peaks. Seen through the gorge and over the low parts of the rim.

func _ready() -> void:
	var dice := RandomNumberGenerator.new(); dice.seed = 21; var tool := SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: Array in [[1600.0, 330.0, 44, 0.62], [2300.0, 640.0, 38, 0.78], [3300.0, 1250.0, 32, 0.86]]:
		var n: int = ring[2]; var spurs := []; var crests := []; var lows := []
		for i in n:
			var a := TAU * (i + dice.randf_range(-0.3, 0.3)) / n; var h: float = ring[1] * dice.randf_range(0.70, 1.22); var gap := TAU / n
			var place := func(turn: float, height: float, nearer: float) -> Vector3: return Vector3(sin(a + turn * gap) * (ring[0] - nearer), height, -cos(a + turn * gap) * (ring[0] - nearer))
			crests.append([place.call(-0.27, h * dice.randf_range(0.62, 0.78), 0.0), place.call(-0.14, h * dice.randf_range(0.72, 0.84), h * 0.06), place.call(0.0, h, 0.0), place.call(0.12, h * dice.randf_range(0.76, 0.88), 0.0), place.call(0.28, h * dice.randf_range(0.58, 0.72), h * 0.05)])
			lows.append(place.call(0.5, h * dice.randf_range(0.40, 0.52), 0.0)); spurs.append(place.call(dice.randf_range(-0.1, 0.1), -60.0, h * 0.85))
		for i in n:
			var line: Array = [lows[i - 1]] + crests[i] + [lows[i]]
			for k in line.size() - 1: _face(tool, line[k], line[k + 1], spurs[i], ring[3])
			_face(tool, lows[i], spurs[(i + 1) % n], spurs[i], ring[3])
	tool.generate_normals(); mesh = tool.commit()

func _face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, air: float) -> void:
	tool.set_smooth_group(-1)
	for p: Vector3 in ([a, b, c] if (b - a).cross(c - a).dot(a + b + c) > 0.0 else [a, c, b]): tool.set_color(Color(air, maxf(p.y, 0.0) / 2000.0, 0)); tool.add_vertex(p)
