@tool
extends Node3D
## Lays the water into the valley from data/world.json: the river in pieces of 60 m, two streams, the pond and the lake.

@export var material: ShaderMaterial

func _ready() -> void:
	material.set_shader_parameter("height_map", Land.picture)
	var world := Land.world
	var river := []
	for p: Array in world.river: river.append([Vector3(p[0], p[1], p[2]), float(p[3]) + 5.0])
	for start in range(0, river.size() - 1, 20): _ribbon("River %d" % (start / 20 + 1), river.slice(start, start + 21), river, start, 1.0)
	for k in (world.streams as Array).size():
		var line := []
		for p: Array in world.streams[k]: line.append([Vector3(p[0], p[1], p[2]), 2.6])
		for start in range(0, line.size() - 1, 40): _ribbon("Stream %d %d" % [k + 1, start / 40 + 1], line.slice(start, start + 41), line, start, 0.5)
	_disc("Pond", world.pond, 1.35)
	_disc("Lake", world.lake, 1.45)

func _ribbon(title: String, part: Array, whole: Array, start: int, kind: float) -> void:
	var tool := SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := 8 if kind == 1.0 else 3
	for j in part.size():
		var before: Vector3 = whole[maxi(start + j - 1, 0)][0]; var after: Vector3 = whole[mini(start + j + 1, whole.size() - 1)][0]
		var go := after - before; var flat := Vector2(go.x, go.z); var down := flat.normalized()
		# the river is described at even steps of z, so its cross-sections run straight along x: they never fold in a bend
		var side := Vector3(1, 0, 0) if kind == 1.0 else Vector3(-down.y, 0, down.x)
		var wide: float = part[j][1]; var lean := absf(down.y) if kind == 1.0 else 1.0
		for i in across + 1:
			var d := (float(i) / across * 2.0 - 1.0) * wide
			var at: Vector3 = part[j][0] + side * d / maxf(lean, 0.3)
			tool.set_color(Color(down.x * 0.5 + 0.5, down.y * 0.5 + 0.5, clampf(-go.y / maxf(flat.length(), 0.1) / 4.0, 0.0, 1.0)))
			tool.set_uv(Vector2((at.z + 1024.0) / 2048.0, d / 32.0 + 0.5)); tool.set_uv2(Vector2(kind, 0)); tool.set_normal(Vector3.UP); tool.add_vertex(at)
	for j in part.size() - 1:
		for i in across:
			var a := j * (across + 1) + i; var b := a + across + 1
			for q: int in ([a, a + 1, b, a + 1, b + 1, b] if kind == 1.0 else [a, b, a + 1, a + 1, b, b + 1]): tool.add_index(q)
	_put(title, tool.commit())

func _disc(title: String, at: Array, over: float) -> void:
	var tool := SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_color(Color(0.5, 1.0, 0)); tool.set_normal(Vector3.UP); tool.set_uv2(Vector2.ZERO)
	for i in 24:
		for q in [Vector2.ZERO, Vector2.from_angle(TAU * i / 24.0), Vector2.from_angle(TAU * (i + 1) / 24.0)]:
			tool.set_uv(Vector2.ZERO); tool.add_vertex(Vector3(at[0] + q.x * at[3] * over, at[1], at[2] + q.y * at[4] * over))
	_put(title, tool.commit())

func _put(title: String, mesh: Mesh) -> void:
	var one := MeshInstance3D.new(); one.name = title; one.mesh = mesh; one.material_override = material
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(one)
