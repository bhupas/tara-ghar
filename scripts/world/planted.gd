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
const AHEAD := 14.0                                  ## metres a square, or a single tree of a near level, is there before it can be seen
var bare := 0.0:                                     ## share of the leafy trees that stand without leaves (scripts/world/season.gd)
	set(share):
		if share != bare: bare = share; _clear()
var _rows: PackedFloat32Array
var _groups: Array[Dictionary] = []                  ## per level: Vector2i -> Array of [kind, first, count, corner of the 32 m square they stand in]
var _live: Array[Dictionary] = []                    ## per level: Vector2i -> Array of RIDs
var _todo: Array = []
var _shapes: Array = []
var _last: Array[Mesh] = []                          ## the simplest shapes of all, for the squares of the last level that lie far off. The last level bends into them by itself
var _far := {}                                       ## square of the last level -> [how far off it lies: 0, 1 or 2, how many trees of each of its kinds stay]
const KEPT := 0.45                                   ## as in plant.gdshader
var _bodies: Array[CollisionShape3D] = []
var _holds: PackedInt32Array = []                    ## the row each body stands for now; -1 is free
var _at := Vector2(INF, INF)
var _stood := Vector2(INF, INF)
var _scale := 1.0
var _shade := 80.0
var _all_bent := INF                                 ## metres from which a far tree has its simplest shape
var _thin := INF                                     ## and from which only the first part of them stands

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
			if k < levels.size() and reach[k] == 0.0 and not kinds[cells[i + 2]].begins_with("broad"): key = Vector2i(key.x & ~1, key.y & ~1)          # far off the rarer kinds stand in squares twice as wide: fewer things to draw
			if key not in _groups[k]: _groups[k][key] = []
			_groups[k][key].append([cells[i + 2], cells[i + 3], cells[i + 4], Vector2(cells[i], cells[i + 1]) * 32.0])
	for kind in kinds: if model.has_node("%s_%d" % [kind, levels.size()]): _last.append((model.get_node("%s_%d" % [kind, levels.size()]) as MeshInstance3D).mesh)
	model.free()
	set_quality(1 if Engine.is_editor_hint() else Settings.level())
	if not Engine.is_editor_hint():
		var body := StaticBody3D.new(); body.name = "Body"; body.collision_mask = 0; add_child(body)
		for i in 48:
			var one := CollisionShape3D.new(); one.disabled = true
			one.shape = CylinderShape3D.new() if tall > 0.0 else SphereShape3D.new()
			body.add_child(one); _bodies.append(one); _holds.append(-1)

func _wide(level: int) -> int: return 1 if level >= levels.size() else squares[level]
## All levels but the last hold only the trees they can show from here, picked one by one whenever you have moved a little.
func _picks(level: int) -> bool: return level == levels.size() or reach[level] > 0.0

## -1 phones, 0 low, 1 medium, 2 high (Settings.level)
func set_quality(quality: int) -> void:
	_scale = [1.0, 1.35, 1.65, 0.75][quality]; _shade = shadow_reach * (0.6 if quality < 0 else 1.0)
	var from := -1.0
	for k in levels.size():
		var to := reach[k] * _scale
		levels[k].set_shader_parameter("from", from); levels[k].set_shader_parameter("to", to if to > 0.0 else 1e6)
		if k + 1 < levels.size(): levels[k].set_shader_parameter("melt", lerpf(maxf(from, 0.0), to, 0.1 if k else 0.4))          # nearly all the way, so that it goes slowly; but what stands beside you stays as it is
		if to == 0.0 and _last:
			levels[k].set_shader_parameter("melt", from); levels[k].set_shader_parameter("melted", from * 1.9)
			_all_bent = from * 1.9; _thin = from * 3.4; levels[k].set_shader_parameter("thins", Vector2(from * 2.0, _thin))
		from = to
	if shadow: shadow.set_shader_parameter("to", _shade)
	_at = Vector2(INF, INF)

func _process(delta: float) -> void:
	var camera := Land.camera(self)
	if camera == null: return
	var at := Vector2(camera.global_position.x, camera.global_position.z)
	if at.distance_squared_to(_stood) > 2.0 and _bodies: _stand(at)
	if at.distance_squared_to(_at) > 36.0:
		var first := _at.x == INF
		_at = at; _choose()
		if first: _work(1000000)
	if _todo: _work(int(minf(delta, 0.05) * 50000.0))          # a twentieth of the time, so that a slow phone keeps up as well

func _choose() -> void:
	_todo.clear()
	for k in _live.size():
		var r := (_shade if k == levels.size() else reach[k] * _scale) + AHEAD
		var size := 32.0 * _wide(k)
		for key: Vector2i in _live[k].keys():
			if r > AHEAD and _away(key, size) > r + 10.0:
				for rid: RID in _live[k][key]: RenderingServer.free_rid(rid)
				_live[k].erase(key)
		if r <= AHEAD:
			for key: Vector2i in _far: _look_far(key, size)
			if _live[k].size() < _groups[k].size():
				for key: Vector2i in _groups[k]:
					if key not in _live[k]: _todo.append([_away(key, size), k, key])
			continue
		var from := Vector2i(((_at - Vector2(r, r)) / size).floor()); var to := Vector2i(((_at + Vector2(r, r)) / size).floor())
		for j in range(from.y, to.y + 1):          # only the squares round you: walking through all of them took 15 ms
			for i in range(from.x, to.x + 1):
				var key := Vector2i(i, j)
				if key in _groups[k] and (key not in _live[k] or _picks(k)):
					var away := _away(key, size)
					if away < r: _todo.append([away, k, key])
	_todo.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])

## A square far off gets the simplest shapes, one still further off only the trees that are left there. Nobody sees the change: every tree looks like that by then.
func _look_far(key: Vector2i, size: float) -> void:
	var away := _away(key, size * 2.0); var now := int(away > _all_bent) + int(away > _thin); var one: Array = _far[key]          # twice the size: the rarer kinds stand in squares that wide
	if one[0] == now: return
	one[0] = now; var rids: Array = _live[levels.size() - 1][key]
	for i in one[1].size():                            # both are ready: changing the shape of one would make the graphics chip hand its data back
		RenderingServer.instance_set_base(rids[i * 3], rids[i * 3 + (2 if now else 1)])
		RenderingServer.multimesh_set_visible_instances(rids[i * 3 + 2], one[1][i] if now == 2 else -1)

func _away(key: Vector2i, size: float) -> float:
	return _at.distance_to(_at.clamp(Vector2(key) * size, Vector2(key + Vector2i.ONE) * size))

## Make squares for this many millionths of a second, nearest first, so riding fast never causes a hitch.
func _work(time: int) -> void:
	var until := Time.get_ticks_usec() + time
	while _todo and Time.get_ticks_usec() < until:
		var job: Array = _todo.pop_back(); var k: int = job[1]; var rids := []; var by_kind := {}
		var picks := _picks(k); var nearest := -INF if k == 0 or k == levels.size() else reach[k - 1] * _scale - AHEAD; var farthest := (_shade if k == levels.size() else reach[k] * _scale) + AHEAD
		for rid: RID in _live[k].get(job[2], []): RenderingServer.free_rid(rid)
		for group: Array in _groups[k][job[2]]:
			var close := 0.0; var off := 0.0          # the nearest and the farthest point of the square they stand in
			if picks:
				close = _at.distance_to(_at.clamp(group[3], group[3] + Vector2(32, 32))); off = ((_at - group[3] - Vector2(16, 16)).abs() + Vector2(16, 16)).length()
				if close > farthest or off < nearest: continue
			var rows := _rows.slice(group[1] * 16, (group[1] + group[2]) * 16)
			if picks and (close < nearest or off > farthest):
				var all := rows; rows = PackedFloat32Array()
				for n in range(0, all.size(), 16):
					var away := _at.distance_to(Vector2(all[n + 3], all[n + 11]))
					if away > nearest and away < farthest: rows.append_array(all.slice(n, n + 16))
				if rows.is_empty(): continue
			if bare == 0.0 or not kinds[group[0]].begins_with("broad"):
				if group[0] not in by_kind: by_kind[group[0]] = PackedFloat32Array()
				by_kind[group[0]].append_array(rows)
				continue
			for n in range(0, rows.size(), 16):
				var kind: int = kinds.find("dead") if fposmod(rows[n + 12] * 7.3, 1.0) < bare else group[0]
				if kind not in by_kind: by_kind[kind] = PackedFloat32Array()
				by_kind[kind].append_array(rows.slice(n, n + 16))
		var far := k == levels.size() - 1 and not _last.is_empty()
		if far: _far[job[2]] = [0, []]
		for kind: int in by_kind:
			var rows: PackedFloat32Array = by_kind[kind]
			if far:                                    # those that stay come first
				var stay := PackedFloat32Array(); var go := PackedFloat32Array()
				for n in range(0, rows.size(), 16): (stay if fposmod(rows[n + 12] * 13.7, 1.0) < KEPT else go).append_array(rows.slice(n, n + 16))
				_far[job[2]][1].append(stay.size() / 16); rows = stay; rows.append_array(go)
			var many := _many(rows, _shapes[k][kind])
			var one := RenderingServer.instance_create2(many, get_world_3d().scenario)
			var ghost := k == levels.size()
			RenderingServer.instance_geometry_set_material_override(one, (shadow if ghost else levels[k]).get_rid())
			RenderingServer.instance_geometry_set_cast_shadows_setting(one, RenderingServer.SHADOW_CASTING_SETTING_SHADOWS_ONLY if ghost else RenderingServer.SHADOW_CASTING_SETTING_OFF)
			rids.append(one); rids.append(many)
			if far: rids.append(_many(rows, _last[kind]))
		_live[k][job[2]] = rids
		if far: _look_far(job[2], 32.0 * _wide(k))

func _many(rows: PackedFloat32Array, shape: Mesh) -> RID:
	var many := RenderingServer.multimesh_create()
	RenderingServer.multimesh_allocate_data(many, rows.size() / 16, RenderingServer.MULTIMESH_TRANSFORM_3D, false, true)
	RenderingServer.multimesh_set_mesh(many, shape.get_rid())
	RenderingServer.multimesh_set_buffer(many, rows)
	return many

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
	_far.clear()
	_at = Vector2(INF, INF)
