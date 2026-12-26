extends RefCounted
## Makes a place cheap. Everything in it that never moves becomes one piece, scenes/village/places/<place>.scn, with at most five meshes:
##   Small  the things and details, gone 40 m away        Rough  simple shapes of walls, wood and trees from there to 80 m
##   Body   houses and stalls, up to 80 m                 Far    one very simple shape of the whole place, from 80 m on
##   Shade  what throws the shadow: the simple shape, a little smaller, so that nothing shades itself
## and one solid shape. What can move, change or be used stays in the scene as it was.

const DIR := "res://scenes/village/places/"
const SAME := {"plaster": "paint", "cloth": "paint", "earth": "paint", "slate": "paint", "tile": "paint", "floor": "wood", "paving": "stone", "brass": "metal"}        ## so alike that one material will do; the colour is in the mesh
const SMALL := 40.0
const SLOW := 12.0           ## metres before and after it in which the small things fade: over less you would see the leaves come on a tree
const FAR := {"Stupa": 150.0, "Temple": 120.0, "Star_telescope": 150.0, "Great_boulder": 150.0, "Old_fort": 120.0}        ## landmarks keep their real shape longer
const WIDE := 14.0           ## things further apart than this become pieces of their own

static func clean() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for file in DirAccess.get_files_at(DIR): DirAccess.remove_absolute(DIR + file)

## where a node of the unfinished scene stands (it is not in the tree yet, so there is no global_transform)
static func spot(node: Node) -> Transform3D:
	return spot(node.get_parent()) * node.transform if node is Node3D else Transform3D.IDENTITY

## the models under a node that never change; washing and mats come and go together
static func find(node: Node, into: Array[Node3D]) -> void:
	for child in node.get_children():
		if not child is Node3D or child.get_script() or not child.visible or child.is_in_group("kitchen_smoke"): continue
		if child.scene_file_path.ends_with(".glb"): into.append(child)
		find(child, into)

static func bake(place: Node3D, top: Node3D) -> void:
	var things: Array[Node3D] = []; find(place, things)
	var heaps: Array[Array] = []; var turn := Basis(Vector3.UP, spot(place).basis.get_euler().y)
	for thing in things:
		var home: Array = []
		for heap in heaps: if home.is_empty() and spot(heap[0]).origin.distance_to(spot(thing).origin) < WIDE: home = heap
		if home.is_empty(): heaps.append([thing])
		else: home.append(thing)
	var frames := heaps.map(func(heap: Array) -> Transform3D: return Transform3D(turn, spot(heap[0]).origin)); var roots := []
	for i in heaps.size(): roots.append(_heap(heaps[i], frames[i], FAR.get(str(place.name), 80.0)))
	for thing in things:        # a seat on a bench, a name on a gate stay
		for child in thing.get_children():
			if child.owner != top or child in things: continue
			var at := spot(child); var whole := child.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.owner == top)
			child.owner = null; thing.remove_child(child); place.add_child(child, true); child.owner = top; child.transform = spot(place).affine_inverse() * at
			for n: Node in whole: n.owner = top
	for thing in things: if is_instance_valid(thing): thing.free()
	for i in roots.size():
		var file := DIR + (str(place.name) + ("_%d" % (i + 1) if i else "")).to_lower() + ".scn"; var packed := PackedScene.new(); packed.pack(roots[i]); roots[i].free()
		if ResourceSaver.save(packed, file, ResourceSaver.FLAG_COMPRESS) != OK: printerr("not saved: ", file)
		var piece: Node3D = (ResourceLoader.load(file, "", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		piece.name = "Built"; place.add_child(piece, true); piece.owner = top; piece.transform = spot(place).affine_inverse() * frames[i]
	for node in place.get_children(): if node.get_class() == "Node3D" and node.get_script() == null and node.get_child_count() == 0: node.free()

## one heap of things as a solid body with its meshes
static func _heap(things: Array, frame: Transform3D, far: float) -> StaticBody3D:
	var parts := {"Small": [], "Body": [], "Rough": [], "Far": [], "Shade": [], "Day": []}; var solid := PackedVector3Array(); var home := frame.affine_inverse()
	for thing: Node3D in things:
		var shade := false; var early := []; var simple := []; var big := []; var little := []
		for mesh: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
			if mesh.owner != thing or mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
			var at := home * spot(mesh); var item := [mesh.mesh, at]; var size := mesh.mesh.get_aabb().size * at.basis.get_scale(); var end := mesh.visibility_range_end; var begin := mesh.visibility_range_begin
			if thing.is_in_group("out_by_day"): parts.Day.append(item)
			elif begin > 0.0: (early if begin < 100.0 else simple).append(item)
			else:
				(little if end > 0.0 and end <= (75.0 if mesh.cast_shadow else 90.0) or size[size.max_axis_index()] < 3.0 else big).append(item)
				shade = shade or mesh.cast_shadow != 0
		if big and simple.is_empty(): simple = _simple(big, 0.6)
		parts.Small += little; parts.Body += big
		for item: Array in early:
			if item[0].get_faces().size() < 100: parts.Body.append([item[0], _smaller(item[0], item[1])]); simple.append(item)        # a plain box may as well be there from the start, inside the real thing
			else: parts.Rough.append(item); simple += _simple([item], 1.0)
		parts.Far += simple
		if shade: for item: Array in simple if simple else _simple(little, 0.4): parts.Shade.append([item[0], _smaller(item[0], item[1])])
		for body in thing.find_children("*", "CollisionShape3D", true, false): if body.owner == thing: solid.append_array(home * spot(body) * (body.shape as ConcavePolygonShape3D).get_faces())
	var root := StaticBody3D.new(); root.name = "Built"; root.collision_mask = 0
	if solid:
		var shape := CollisionShape3D.new(); shape.name = "Solid"; shape.shape = ConcavePolygonShape3D.new(); shape.shape.set_faces(solid); root.add_child(shape); shape.owner = root
	var box := AABB(); var seen: Array[MeshInstance3D] = []
	for part: String in parts:
		var sides := 0
		for item: Array in parts[part]: sides += item[0].get_faces().size() / 3
		if sides < (20 if part in ["Far", "Shade"] else 1): continue
		var node := MeshInstance3D.new(); node.name = part; root.add_child(node); node.owner = root
		if part == "Day":
			node.position = parts.Day[0][1].origin; node.add_to_group("out_by_day", true)
			for item: Array in parts.Day: item[1].origin -= node.position
		node.mesh = merged(parts[part], part == "Shade", part in ["Small", "Body", "Day"])
		if part != "Day": box = node.mesh.get_aabb() if seen.is_empty() else box.merge(node.mesh.get_aabb())
		seen.append(node)
	var more := maxf(0.0, maxf(box.size.x, box.size.z) / 2.0 - 10.0)        # distance is counted from the middle of the piece
	for node in seen:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if node.name == "Shade" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if node.name != "Day": node.custom_aabb = box        # the same middle for all, or there would be a gap where one takes over from the other
		if node.name != "Far":
			node.visibility_range_end = {"Small": maxf(SMALL, far / 2.0), "Day": 60.0}.get(str(node.name), far) + more; node.visibility_range_end_margin = SLOW if node.name == "Small" else 5.0; node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if node.name in ["Small", "Body"]: node.lod_bias = 0.4        # a piece is as near as its nearest corner, so it may become simpler sooner
		if node.name in ["Rough", "Far"]:        # there just before the other begins to fade
			node.visibility_range_begin = (SMALL - SLOW + 5.0 if node.name == "Rough" else far) + more - 6.0; node.visibility_range_begin_margin = 0.5
	return root

static func _smaller(mesh: Mesh, at: Transform3D) -> Transform3D:
	var box := mesh.get_aabb(); var foot := box.get_center() - Vector3(0, box.size.y / 2.0, 0)
	return at * Transform3D(Basis.IDENTITY, foot) * Transform3D(Basis.from_scale(Vector3(0.95, 0.95, 0.95)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -foot)

static func material(old: Material, plain: bool) -> Material:
	var file: String = "paint" if plain else SAME.get(old.resource_name, old.resource_name)
	for folder: String in ["art/materials", "art/models/village"]: if ResourceLoader.exists("res://%s/%s.tres" % [folder, file]): return load("res://%s/%s.tres" % [folder, file])
	return old

## meshes with their places -> one mesh, one surface for each material
static func merged(list: Array, plain := false, lods := false) -> ArrayMesh:
	var meshes: Array[ImporterMesh] = []; var spots: Array[Transform3D] = []
	for item: Array in list:
		var one := ImporterMesh.new(); var mesh: Mesh = item[0]
		for i in mesh.get_surface_count():
			var old := mesh.surface_get_arrays(i); var a := []; a.resize(Mesh.ARRAY_MAX)
			if plain and mesh.surface_get_material(i).resource_path.contains("window"): continue
			for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX]: a[k] = old[k]
			var m := material(mesh.surface_get_material(i), plain)
			one.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m, m.resource_path.get_file().get_basename(), Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		if one.get_surface_count(): meshes.append(one); spots.append(item[1])
	var all := ImporterMesh.merge_importer_meshes(meshes, spots, true)
	if lods: all.generate_lods(25.0, 60.0, [])
	return all.get_mesh()

## a very simple shape: corners near each other melt together, and what became flat is gone
static func _simple(list: Array, cell: float) -> Array:
	var where := {}; var tint := {}; var count := {}; var faces := {}; var leaf := 0; var all := 0
	for item: Array in list:
		for i in (item[0] as Mesh).get_surface_count():
			var a: Array = item[0].surface_get_arrays(i); var at: Transform3D = item[1]; var points: PackedVector3Array = at * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array); var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var colours: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var kind: String = item[0].surface_get_material(i).resource_name; all += index.size(); if kind == "leaf": leaf += index.size()
			if kind in ["glass", "glow", "water", "smoke"]: continue
			var keys: Array[Vector3i] = []
			for v in points.size():
				var key := Vector3i((points[v] / cell).round()); keys.append(key)
				where[key] = where.get(key, Vector3.ZERO) + points[v]; tint[key] = tint.get(key, Color(0, 0, 0, 0)) + colours[v]; count[key] = count.get(key, 0) + 1
			for t in range(0, index.size(), 3):
				var k := [keys[index[t]], keys[index[t + 1]], keys[index[t + 2]]]
				if k[0] == k[1] or k[1] == k[2] or k[0] == k[2]: continue
				var least: int = k.find(k.min()); faces[[k[least], k[(least + 1) % 3], k[(least + 2) % 3]]] = true        # the same corners the other way round are the other side
	if faces.is_empty(): return []
	var a := []; a.resize(Mesh.ARRAY_MAX); var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var index := PackedInt32Array()
	for f: Array in faces:
		var corner: Array = f.map(func(k: Vector3i) -> Vector3: return where[k] / count[k]); var normal: Vector3 = (corner[2] - corner[0]).cross(corner[1] - corner[0]).normalized()
		for j in 3: v.append(corner[j]); n.append(normal); c.append(tint[f[j]] / count[f[j]]); index.append(index.size())
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(0, load("res://art/models/village/leaf.tres" if leaf * 2 > all else "res://art/materials/paint.tres"))
	return [[mesh, Transform3D.IDENTITY]]
