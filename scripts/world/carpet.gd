@tool
extends Node3D
## One kind of small plant, laid round the camera in square tiles. Where it grows and how it looks is decided in carpet.gdshader.

@export var plant := "grass"                 ## the shape in art/nature/plants.glb
@export var material: ShaderMaterial
@export var per_metre := 9.0                 ## plants on a square metre, close to you
@export var reach := 40.0                    ## metres
@export var tile := 12.0
const THIN := [1.0, 0.45, 0.16]              ## part of the plants a tile keeps at each step away
const STEPS := [0.0, 0.36, 0.66]             ## where those steps begin, as part of the reach
var _many: Array[RID] = []
var _live := {}                              ## tile -> [RID, step]
var _far := 40.0
var _at := Vector2i(1 << 30, 0)
var _meshes: Array[Mesh] = []

func _ready() -> void:
	add_to_group("quality")
	var model := (load("res://art/nature/plants.glb") as PackedScene).instantiate()
	for k in 2: _meshes.append((model.get_node("%s_%d" % [plant, k]) as MeshInstance3D).mesh)
	model.free()
	material.set_shader_parameter("height_map", Land.picture)
	set_quality(1 if Engine.is_editor_hint() else Settings.values.quality)

func set_quality(quality: int) -> void:
	_clear()
	_far = reach * [0.7, 1.0, 1.5][quality]
	material.set_shader_parameter("reach", _far)
	var count := int(tile * tile * per_metre)
	var rows := PackedFloat32Array(); rows.resize(count * 16)
	for i in count:
		# a sequence that is spread evenly wherever you cut it off, so far tiles can simply stop earlier
		var x := fposmod(0.5 + i * 0.7548776662, 1.0) * tile; var z := fposmod(0.5 + i * 0.5698402910, 1.0) * tile
		var turn := i * 2.39996; var c := cos(turn); var s := sin(turn); var n := i * 16
		rows[n] = c; rows[n + 2] = s; rows[n + 3] = x; rows[n + 5] = 1.0; rows[n + 8] = -s; rows[n + 10] = c; rows[n + 11] = z
		rows[n + 12] = float(i) / count
	for k in 3:
		var many := RenderingServer.multimesh_create(); var part := int(count * THIN[k])
		RenderingServer.multimesh_allocate_data(many, part, RenderingServer.MULTIMESH_TRANSFORM_3D, false, true)
		RenderingServer.multimesh_set_mesh(many, _meshes[mini(k, 1)].get_rid())
		RenderingServer.multimesh_set_buffer(many, rows.slice(0, part * 16))
		_many.append(many)

func _process(_delta: float) -> void:
	var camera := Land.camera(self)
	if camera == null: return
	var at := Vector2(camera.global_position.x, camera.global_position.z)
	var here := Vector2i((at / 3.0).floor())
	if here == _at: return
	_at = here
	var wanted := {}; var r := ceili(_far / tile) + 1; var middle := Vector2i((at / tile).floor())
	for j in range(-r, r + 1):
		for i in range(-r, r + 1):
			var key := middle + Vector2i(i, j)
			var away := at.distance_to(at.clamp(Vector2(key) * tile, Vector2(key + Vector2i.ONE) * tile)) - 4.3
			if away > _far: continue
			wanted[key] = 2 if away > _far * STEPS[2] else 1 if away > _far * STEPS[1] else 0
	for key: Vector2i in _live.keys():
		if key not in wanted: RenderingServer.free_rid(_live[key][0]); _live.erase(key)
	for key: Vector2i in wanted:
		if key in _live:
			if _live[key][1] != wanted[key]: RenderingServer.instance_set_base(_live[key][0], _many[wanted[key]]); _live[key][1] = wanted[key]
			continue
		var one := RenderingServer.instance_create2(_many[wanted[key]], get_world_3d().scenario)
		RenderingServer.instance_set_transform(one, Transform3D(Basis.IDENTITY, Vector3(key.x * tile, 0, key.y * tile)))
		var low := INF; var high := -INF
		for q in 25:
			var y := Land.heights[clampi(int((key.y + (q / 5) * 0.25) * tile) + 1024, 0, 2047) * 2048 + clampi(int((key.x + (q % 5) * 0.25) * tile) + 1024, 0, 2047)]
			low = minf(low, y); high = maxf(high, y)
		RenderingServer.instance_set_custom_aabb(one, AABB(Vector3(-1, low - 3, -1), Vector3(tile + 2, high - low + 7, tile + 2)))
		RenderingServer.instance_geometry_set_material_override(one, material.get_rid())
		RenderingServer.instance_geometry_set_cast_shadows_setting(one, RenderingServer.SHADOW_CASTING_SETTING_OFF)
		_live[key] = [one, wanted[key]]

func _clear() -> void:
	for one: Array in _live.values(): RenderingServer.free_rid(one[0])
	for many in _many: RenderingServer.free_rid(many)
	_live.clear(); _many.clear(); _at = Vector2i(1 << 30, 0)

func _exit_tree() -> void: _clear()
