@tool
extends Node3D
## Shows tens of thousands of trees or stones that tools/nature.py planted. Near squares get the full shape, far ones ever simpler shapes,
## and each shape slowly bends into the next one before it is swapped (plant.gdshader), so you do not see it.
## Squares are 32 m wide. Only the squares near you exist for the near levels; the far level always covers the whole valley.

@export var file := "trees"                          ## art/nature/<file>.bin, .cells and .glb
@export var kinds: PackedStringArray = []
@export var levels: Array[ShaderMaterial] = []       ## one material per detail level, nearest first
@export var reach: PackedFloat32Array = []           ## metres each level goes to; 0 means everywhere
@export var squares: PackedInt32Array = []           ## how many 32 m squares side by side one group of each level covers; the first is 1
@export var shadow: ShaderMaterial                   ## draws nothing, only throws shadows, using the shapes of shadow_level
@export var shadow_level := 2
@export var shadow_reach := 80.0
@export var thickness: PackedFloat32Array = []       ## collision radius of each kind at size 1; 0 lets you walk through
@export var tall := 6.0                              ## height of the collision shape; 0 makes it a ball
@export var smallest := 0.0                          ## things smaller than this never block you
const AHEAD := 14.0                                  ## metres a square is made before it can be seen
var bare := 0.0:                                     ## share of the leafy trees that stand without leaves (scripts/world/season.gd)
	set(share):
		if share != bare: bare = share; _clear()
var _rows: PackedFloat32Array
var _groups: Array[Dictionary] = []                  ## per level: Vector2i -> Array of [kind, first, count]
var _live: Array[Dictionary] = []                    ## per level: Vector2i -> Array of RIDs
var _todo: Array = []
var _shapes: Array = []
var _bodies: Array[CollisionShape3D] = []
var _holds: PackedInt32Array = []                    ## the row each body stands for now; -1 is free
var _at := Vector2(INF, INF)
var _stood := Vector2(INF, INF)
var _scale := 1.0

func _ready() -> void:
	add_to_group("quality")
	_rows = FileAccess.get_file_as_bytes("res://art/nature/%s.bin" % file).to_float32_array()
	var cells := FileAccess.get_file_as_bytes("res://art/nature/%s.cells" % file).to_int32_array()
	var model := (load("res://art/nature/%s.glb" % file) as PackedScene).instantiate()
	var all := levels.duplicate()
	if shadow: all.append(shadow)
	for k in all.size():
		var row := []
		for kind in kinds: row.append((model.get_node("%s_%d" % [kind, shadow_level if k == levels.size() else k]) as MeshInstance3D).mesh)
		_shapes.append(row); _live.append({}); _groups.append({})
		var wide := _wide(k)
		for i in range(0, cells.size(), 5):
			var key := Vector2i(floori(float(cells[i]) / wide), floori(float(cells[i + 1]) / wide))
			if key not in _groups[k]: _groups[k][key] = []
			_groups[k][key].append([cells[i + 2], cells[i + 3], cells[i + 4]])
	model.free()
	set_quality(1 if Engine.is_editor_hint() else Settings.values.quality)
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new(); body.name = "Body"; body.collision_mask = 0; add_child(body)
		for i in 48:
			var one := CollisionShape3D.new(); one.disabled = true
			one.shape = CylinderShape3D.new() if tall > 0.0 else SphereShape3D.new()
			body.add_child(one); _bodies.append(one); _holds.append(-1)

func _wide(level: int) -> int: return 1 if level >= levels.size() else squares[level]

## 0 low, 1 medium, 2 high
func set_quality(quality: int) -> void:
	_scale = [1.0, 1.35, 1.65][quality]
	var from := -1.0
	for k in levels.size():
		var to := reach[k] * _scale
		levels[k].set_shader_parameter("from", from); levels[k].set_shader_parameter("to", to if to > 0.0 else 1e6)
		if k + 1 < levels.size(): levels[k].set_shader_parameter("melt", lerpf(maxf(from, 0.0), to, 0.35))
		from = to
	if shadow: shadow.set_shader_parameter("to", shadow_reach)
	_at = Vector2(INF, INF)

func _process(_delta: float) -> void:
	var camera := Land.camera(self)
	if camera == null: return
	var at := Vector2(camera.global_position.x, camera.global_position.z)
	if at.distance_squared_to(_stood) > 2.0 and _bodies: _stand(at)
	if at.distance_squared_to(_at) > 36.0:
		var first := _at.x == INF
		_at = at; _choose()
		if first: _work(1000000)
	if _todo: _work(700)

func _choose() -> void:
	_todo.clear()
	for k in _live.size():
		var r := (shadow_reach if k == levels.size() else reach[k] * _scale) + AHEAD
		var size := 32.0 * _wide(k)
		for key: Vector2i in _live[k].keys():
			if r > AHEAD and _away(key, size) > r + 10.0:
				for rid: RID in _live[k][key]: RenderingServer.free_rid(rid)
				_live[k].erase(key)
		if r <= AHEAD:
			if _live[k].size() < _groups[k].size():
				for key: Vector2i in _groups[k]:
					if key not in _live[k]: _todo.append([_away(key, size), k, key])
			continue
		var from := Vector2i(((_at - Vector2(r, r)) / size).floor()); var to := Vector2i(((_at + Vector2(r, r)) / size).floor())
		for j in range(from.y, to.y + 1):          # only the squares round you: walking through all of them took 15 ms
			for i in range(from.x, to.x + 1):
				var key := Vector2i(i, j)
				if key in _groups[k] and key not in _live[k]:
					var away := _away(key, size)
					if away < r: _todo.append([away, k, key])
	_todo.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])

func _away(key: Vector2i, size: float) -> float:
	return _at.distance_to(_at.clamp(Vector2(key) * size, Vector2(key + Vector2i.ONE) * size))

## Make squares for this many millionths of a second, nearest first, so riding fast never causes a hitch.
func _work(time: int) -> void:
	var until := Time.get_ticks_usec() + time
	while _todo and Time.get_ticks_usec() < until:
		var job: Array = _todo.pop_back(); var k: int = job[1]; var rids := []; var by_kind := {}
		for group: Array in _groups[k][job[2]]:
			var rows := _rows.slice(group[1] * 16, (group[1] + group[2]) * 16)
			if bare == 0.0 or not kinds[group[0]].begins_with("broad"):
				if group[0] not in by_kind: by_kind[group[0]] = PackedFloat32Array()
				by_kind[group[0]].append_array(rows)
				continue
			for n in range(0, rows.size(), 16):
				var kind: int = kinds.find("dead") if fposmod(rows[n + 12] * 7.3, 1.0) < bare else group[0]
				if kind not in by_kind: by_kind[kind] = PackedFloat32Array()
				by_kind[kind].append_array(rows.slice(n, n + 16))
		for kind: int in by_kind:
			var rows: PackedFloat32Array = by_kind[kind]
			var many := RenderingServer.multimesh_create()
			RenderingServer.multimesh_allocate_data(many, rows.size() / 16, RenderingServer.MULTIMESH_TRANSFORM_3D, false, true)
			RenderingServer.multimesh_set_mesh(many, (_shapes[k][kind] as Mesh).get_rid())
			RenderingServer.multimesh_set_buffer(many, rows)
			var one := RenderingServer.instance_create2(many, get_world_3d().scenario)
			var ghost := k == levels.size()
			RenderingServer.instance_geometry_set_material_override(one, (shadow if ghost else levels[k]).get_rid())
			RenderingServer.instance_geometry_set_cast_shadows_setting(one, RenderingServer.SHADOW_CASTING_SETTING_SHADOWS_ONLY if ghost else RenderingServer.SHADOW_CASTING_SETTING_OFF)
			rids.append(one); rids.append(many)
		_live[k][job[2]] = rids

## Move the solid trunks and boulders to the ones nearest to you.
func _stand(at: Vector2) -> void:
	_stood = at
	var found := []
	var here := Vector2i(floori(at.x / 32.0), floori(at.y / 32.0))
	for j in range(-1, 2):
		for i in range(-1, 2):
			for group: Array in _groups[0].get(here + Vector2i(i, j), []):
				if thickness[group[0]] <= 0.0: continue
				for n in range(group[1] * 16, (group[1] + group[2]) * 16, 16):
					var d := at.distance_squared_to(Vector2(_rows[n + 3], _rows[n + 11]))
					if d < 625.0 and _rows[n + 13] > smallest: found.append([d, n, thickness[group[0]]])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var wanted := {}
	for one: Array in found.slice(0, _bodies.size()): wanted[one[1]] = one[2]
	var free: Array[int] = []
	for i in _bodies.size():          # a body that already stands right stays where it is
		if not wanted.erase(_holds[i]): free.append(i)
	for i in free:
		var n: int = wanted.keys()[0] if wanted else -1
		if n == _holds[i]: continue
		_holds[i] = n; _bodies[i].disabled = n < 0
		if n < 0: continue
		var size := _rows[n + 13]
		_bodies[i].shape.radius = wanted[n] * size; wanted.erase(n)
		if tall > 0.0: _bodies[i].shape.height = tall
		_bodies[i].global_position = Vector3(_rows[n + 3], _rows[n + 7] + (tall * 0.5 if tall > 0.0 else 0.0), _rows[n + 11])

func _exit_tree() -> void: _clear()

func _clear() -> void:
	for level in _live:
		for rids: Array in level.values():
			for rid: RID in rids: RenderingServer.free_rid(rid)
		level.clear()
	_at = Vector2(INF, INF)
