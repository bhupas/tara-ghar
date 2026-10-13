@tool
extends Node3D
## The ground you see: square patches of 16 x 16 cells, small near the camera and twice as big each step further away.
## Corners slide into place in ground.gdshader before a patch is swapped, so nothing cracks or pops.

const CELLS := 16
const TOP := 7                     ## 2^7 * 16 = 2048 m
@export var material: ShaderMaterial
@export var reach := 64.0          ## metres that 1 m cells are used for
var _mesh := ArrayMesh.new()
var _live := {}                    ## patch -> RID
var _low: Array[PackedFloat32Array] = []
var _high: Array[PackedFloat32Array] = []
var _at := Vector2(INF, INF)

func _ready() -> void:
	var v := PackedVector3Array(); var t := PackedInt32Array()
	for j in CELLS + 1:
		for i in CELLS + 1:
			v.append(Vector3(i, 0, j))
	for j in CELLS:
		for i in CELLS:
			var a := j * (CELLS + 1) + i
			t.append_array([a, a + 1, a + CELLS + 1, a + 1, a + CELLS + 2, a + CELLS + 1])
	var parts := []; parts.resize(Mesh.ARRAY_MAX); parts[Mesh.ARRAY_VERTEX] = v; parts[Mesh.ARRAY_INDEX] = t
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	_mesh.surface_set_material(0, material)
	material.set_shader_parameter("height_map", Land.picture)
	material.set_shader_parameter("reach", reach)
	_measure()
	if not Engine.is_editor_hint():
		var shape := HeightMapShape3D.new()
		shape.map_width = 2048; shape.map_depth = 2048; shape.map_data = Land.heights
		$Body/Shape.shape = shape

## Lowest and highest point of every patch of every size, so the engine can skip what is out of view.
func _measure() -> void:
	var n := 2048 / CELLS
	var low := PackedFloat32Array(); var high := PackedFloat32Array(); low.resize(n * n); high.resize(n * n)
	for j in n:
		for i in n:
			var a := INF; var b := -INF
			for q in range(0, 17, 4):
				for p in range(0, 17, 4):
					var y := Land.heights[mini(j * CELLS + q, 2047) * 2048 + mini(i * CELLS + p, 2047)]
					a = minf(a, y); b = maxf(b, y)
			low[j * n + i] = a - 6.0; high[j * n + i] = b + 6.0
	_low = [low]; _high = [high]
	while n > 1:
		n /= 2
		var l := PackedFloat32Array(); var h := PackedFloat32Array(); l.resize(n * n); h.resize(n * n)
		for j in n:
			for i in n:
				var a := (j * 2) * n * 2 + i * 2; var b := a + n * 2
				l[j * n + i] = minf(minf(low[a], low[a + 1]), minf(low[b], low[b + 1]))
				h[j * n + i] = maxf(maxf(high[a], high[a + 1]), maxf(high[b], high[b + 1]))
		low = l; high = h; _low.append(l); _high.append(h)

func _process(_delta: float) -> void:
	var camera := Land.camera(self)
	if camera == null: return
	var at := Vector2(camera.global_position.x, camera.global_position.z)
	if at.distance_squared_to(_at) < 1.0: return
	_at = at
	var wanted := {}
	_split(TOP, 0, 0, wanted)
	for key: Vector3i in _live.keys():
		if key not in wanted:
			RenderingServer.free_rid(_live[key]); _live.erase(key)
	for key: Vector3i in wanted:
		if key not in _live: _live[key] = _show(key)

func _split(level: int, i: int, j: int, wanted: Dictionary) -> void:
	var size := float(CELLS << level)
	var corner := Vector2(i, j) * size - Vector2(1024, 1024)
	if level > 0 and _at.distance_to(_at.clamp(corner, corner + Vector2(size, size))) < reach * (1 << (level - 1)):
		for q in 4: _split(level - 1, i * 2 + q % 2, j * 2 + q / 2, wanted)
	else:
		wanted[Vector3i(level, i, j)] = true

func _show(key: Vector3i) -> RID:
	var cell := float(1 << key.x); var size := CELLS * cell; var k := key.z * ((2048 / CELLS) >> key.x) + key.y
	var one := RenderingServer.instance_create2(_mesh.get_rid(), get_world_3d().scenario)
	RenderingServer.instance_set_transform(one, Transform3D(Basis.from_scale(Vector3(cell, 1, cell)), Vector3(key.y * size - 1024.0, 0, key.z * size - 1024.0)))
	RenderingServer.instance_set_custom_aabb(one, AABB(Vector3(0, _low[key.x][k], 0), Vector3(CELLS, _high[key.x][k] - _low[key.x][k], CELLS)))
	RenderingServer.instance_geometry_set_cast_shadows_setting(one, RenderingServer.SHADOW_CASTING_SETTING_OFF)
	return one

func _exit_tree() -> void:
	for one: RID in _live.values(): RenderingServer.free_rid(one)
	_live.clear(); _at = Vector2(INF, INF)
