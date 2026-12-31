extends Node
## Puts the models of art/models/village/ into scenes/village.tscn and scenes/farm.tscn, at the places in data/world.json.
## Running it again writes both scenes anew, so move things by hand only after the last run, or change them here.

const MODELS := "res://art/models/village/%s.glb"
const Bake := preload("res://tools/village_bake.gd")
const Shown := preload("res://scripts/village/shown.gd")
const Village := preload("res://scripts/village/village.gd")
var world: Dictionary = Ground.world
var top: Node3D
var clear: PackedStringArray
var lamps: PackedStringArray = []
var ways: PackedVector2Array        ## all points of roads and footpaths

func _ready() -> void:
	Bake.clean()
	village()
	keep_clear()
	var pieces := top.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.get_script() == Shown and n.get_children().filter(func(c: Node) -> bool: return c.scene_file_path.ends_with(".glb")).size() > 1)
	for piece in pieces: Bake.bake(piece, top)        # what comes and goes is a piece of its own
	for place in top.get_node("Homes").get_children() + top.get_children(): if not place.name in ["Homes", "Ropeway", "Wind_wheel"]: Bake.bake(place, top)
	keep("village")
	farm()
	keep_clear()
	Bake.bake(top, top)
	keep("farm")
	lamps.sort(); FileAccess.open("res://data/lamps.json", FileAccess.WRITE).store_string("[\n" + ",\n".join(lamps) + "\n]\n")
	FileAccess.open("res://data/clear.json", FileAccess.WRITE).store_string("[\n" + ",\n".join(clear) + "\n]\n")
	get_tree().quit()

## Where no grass or bush may grow: every solid thing wider than a post, as x, z, yaw, half width, half depth. World reads data/clear.json.
func keep_clear() -> void:
	for one: Lamp in top.find_children("*", "Lamp", true, false):          # no tree may stand between a lamp and the star seat (tools/nature.py)
		var at := place_of(one).origin
		if one.id: lamps.append("[%3d, %.1f, %.1f, %.1f]" % [one.id, at.x, at.y, at.z])
	for shape: CollisionShape3D in top.find_children("*", "CollisionShape3D", true, false):
		var bed: bool = shape.get_parent() is Interactable
		if (bed and not shape.get_parent().name.begins_with("bed_")) or top.get_node("Bridges" if top.has_node("Bridges") else "Fence").is_ancestor_of(shape): continue
		var box := AABB(); var points: PackedVector3Array = shape.shape.get_faces() if shape.shape is ConcavePolygonShape3D else PackedVector3Array([-shape.shape.size / 2, shape.shape.size / 2])
		for i in points.size(): box = AABB(points[i], Vector3.ZERO) if i == 0 else box.expand(points[i])
		var to := place_of(shape)
		if minf(box.size.x, box.size.z) < 0.9: continue
		var at := to * box.get_center()
		if at.y > 420.0: continue        # nothing grows in the snow, and the bare ring round a thing would show
		clear.append("[%.2f, %.2f, %.3f, %.2f, %.2f]" % [at.x, at.z, to.basis.get_euler().y, box.size.x / 2 * to.basis.get_scale().x, box.size.z / 2 * to.basis.get_scale().z])

## Where something stands in the valley; it is not in the scene tree yet, so it cannot say so itself.
func place_of(node: Node) -> Transform3D:
	var to := Transform3D.IDENTITY
	while node != top: to = node.transform * to; node = node.get_parent()
	return to

func keep(file: String) -> void:
	var packed := PackedScene.new()
	print(file, " pack ", packed.pack(top), " save ", ResourceSaver.save(packed, "res://scenes/%s.tscn" % file), " nodes ", top.find_children("*", "", true, false).size())
	top.free()

func add(node: Node, title: String, parent: Node = null) -> Node:
	node.name = title
	(parent if parent else top).add_child(node, true)
	node.owner = top
	return node

func group(title: String, at := Vector3.ZERO, yaw := 0.0, parent: Node = null) -> Node3D:
	var node: Node3D = add(Node3D.new(), title, parent)
	node.position = at; node.rotation.y = yaw
	return node

func model(file: String, title: String, at: Vector3, yaw := 0.0, parent: Node = null, size := 1.0) -> Node3D:
	var node: Node3D = add((load(MODELS % file) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE), title, parent)
	node.position = at; node.rotation.y = yaw; node.scale = Vector3.ONE * size
	return node

func thing(id: String, prompt: String, at: Vector3, size: Vector3, parent: Node = null, script := "res://scripts/interactable.gd") -> Interactable:
	var node: Interactable = load(script).new()
	node.id = id; node.prompt = prompt
	add(node, id, parent)
	node.position = at
	var shape := CollisionShape3D.new(); shape.shape = BoxShape3D.new(); shape.shape.size = size
	add(shape, "Shape", node)
	return node

## a place to sit; the eyes look along yaw (0 is north)
func seat(id: String, at: Vector3, yaw: float, parent: Node = null, size := Vector3(0.9, 0.5, 0.5)) -> Interactable:
	var node := thing(id, "Sit", at, size, parent)
	node.add_to_group("seats", true)
	var eyes: Marker3D = add(Marker3D.new(), "Eyes", node)
	eyes.position = Vector3(0, 0.78, 0); eyes.rotation.y = yaw
	return node

func lamp(number: int, at: Vector3, parent: Node = null, reach := 8.0, energy := 1.6) -> void:
	var node: Lamp = add(load("res://scenes/lamp.tscn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE), "Lamp_%d" % number, parent)
	node.id = number; node.position = at; node.reach = reach; node.energy = energy; node.flame = number > 0 and number < 106          # the last three are machines and stars

## a lantern with its lamp inside. kind: stone, post
func lantern(number: int, kind: String, at: Vector3, yaw := 0.0, parent: Node = null) -> void:
	var node := model("lantern_" + kind, "Lantern_%d" % number, at, yaw, parent)
	lamp(number, node.transform * (Vector3(0, 1.08, 0) if kind == "stone" else Vector3(0, 1.93, 0.48)), parent, 9.0)

## on the ground, given as metres to the right and to the front of a place
func ground(place: Node3D, x: float, z: float) -> Vector3:
	var p := place.transform * Vector3(x, 0, z)
	return place.transform.affine_inverse() * Ground.on(p.x, p.z)

func indoors(at: Vector3, size: Vector3, parent: Node) -> void:
	var area := Area3D.new(); area.collision_layer = 0; area.collision_mask = 8; area.add_to_group("indoors", true)
	add(area, "Indoors", parent); area.position = at
	var shape := CollisionShape3D.new(); shape.shape = BoxShape3D.new(); shape.shape.size = size
	add(shape, "Shape", area)

## rules: what scripts/village/shown.gd asks for
func shown(node: Node3D, rules: Dictionary) -> Node3D:
	node.set_script(Shown)
	for key: String in rules: node.set(key, rules[key])
	return node

func village() -> void:
	top = Node3D.new(); top.name = "Village"; top.set_script(load("res://scripts/village/village.gd"))
	var homes := group("Homes")
	for line: Array in world.paths + world.roads.values():
		for p: Array in line: ways.append(Vector2(p[0], p[2]))
	for home: Dictionary in world.homes:
		if ResourceLoader.exists(MODELS % ("home_" + home.id)): yard(home, homes)
	between_the_two(homes); paws()
	signposts(); paw_boards()
	tea_shop(); chautari(); footpaths(); market(); lane(); bridges()
	model("rock_2", "Kitlers_stone", Vector3(world.cat_stone[0], world.cat_stone[1], world.cat_stone[2]), 0.4)
	forge(); mill(); school(); water_spout(); temple()
	repairs(); roadside_chautari(); stupa(); telescope(); mine(); high_places(); forest_places(); south_places(); gardens(); lake(); star_machines(); mend_village(); tales(); trails(); roadside(); ropeway(); wind_wheel(); roofs()

## The ropeway over the valley: a round hut at each end, pylons between them, and cabins that glide round for ever. x, z in one straight line from east to west.
## Hut and pylons can be moved by hand, but the rope and its way are made here. world_test.gd measures that nothing comes near it.
const ROPEWAY := [Vector2(255.0, 20.0), Vector2(214.1, 10.5), Vector2(-43.0, -49.4), Vector2(-168.7, -78.7), Vector2(-218.3, -90.3), Vector2(-259.2, -99.8)]
const GAUGE := 2.3        ## metres from the middle to each rope: as in tools/village_retro.py
func ropeway() -> void:
	var place := group("Ropeway"); var ends: Vector2 = (ROPEWAY[-1] - ROPEWAY[0]).normalized(); var yaw := atan2(ends.x, ends.y); var holds: Array[Vector3] = []; var line: Array[Vector3] = []
	for i in ROPEWAY.size():
		var at := Ground.on(ROPEWAY[i].x, ROPEWAY[i].y); var end: bool = i in [0, ROPEWAY.size() - 1]
		model("rope_station" if end else "rope_pylon", ("Hut_east" if i == 0 else "Hut_west") if end else "Pylon_%d" % i, at, yaw + (PI if i else 0.0), place); holds.append(at + Vector3.UP * (9.0 if end else 26.0))
	for i in holds.size() - 1:        # it hangs a little between two pylons, the more the further apart they are
		var long := holds[i].distance_to(holds[i + 1]); var steps := ceili(long / 6.0)
		for k in steps: var t := k / float(steps); line.append(holds[i].lerp(holds[i + 1], t) + Vector3.DOWN * long * long / 1800.0 * t * (1.0 - t))
	line.append(holds[-1])
	var way: Path3D = add(Path3D.new(), "Way", place); way.curve = Curve3D.new(); way.curve.bake_interval = 0.5; var side := Vector3(ends.y, 0, -ends.x) * GAUGE; var on_ := Vector3(ends.x, 0, ends.y) * GAUGE
	for p in line: way.curve.add_point(p + side)
	for k in range(1, 8): way.curve.add_point(line[-1] + side * cos(k * PI / 8.0) + on_ * sin(k * PI / 8.0))
	line.reverse()
	for p in line: way.curve.add_point(p - side)
	for k in range(1, 9): way.curve.add_point(line[-1] - side * cos(k * PI / 8.0) - on_ * sin(k * PI / 8.0))
	var points := PackedVector3Array(); var along := PackedVector3Array(); var edges := PackedVector2Array(); var n := way.curve.point_count
	for i in n - 1:
		var a := way.curve.get_point_position(i); var b := way.curve.get_point_position(i + 1); var ahead := (b - a).normalized()
		for corner: Array in [[a, -1], [a, 1], [b, 1], [a, -1], [b, 1], [b, -1]]: points.append(corner[0]); along.append(ahead); edges.append(Vector2(corner[1], 0))
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = points; a[Mesh.ARRAY_NORMAL] = along; a[Mesh.ARRAY_TEX_UV] = edges
	var rope: MeshInstance3D = add(MeshInstance3D.new(), "Rope", place); rope.mesh = ArrayMesh.new(); rope.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); rope.mesh.surface_set_material(0, load("res://art/models/village/rope.tres")); rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var round_ := {}
	for i in 5: var cabin: PathFollow3D = add(PathFollow3D.new(), "Cabin_%d" % (i + 1), way); cabin.rotation_mode = PathFollow3D.ROTATION_Y; piece_of("rope_cabin", "Shape", Vector3.ZERO, cabin, 1.2); round_["Way/Cabin_%d:progress_ratio" % (i + 1)] = Vector2(i, i + 5) / 5.0
	for_ever(round_, way.curve.get_baked_length() / 2.4, place)

## the wheel on the rise between the lane and the market, seen from both and from the road; it turns once in a quarter of a minute
func wind_wheel() -> void:
	var place := group("Wind_wheel", Ground.on(-134.0, 88.0), 1.6); model("wind_tower", "Tower", Vector3.ZERO, 0.0, place); piece_of("wind_wheel", "Wheel", Vector3(0, 11.2, 1.1), place); for_ever({"Wheel:rotation:z": Vector2(0, -TAU)}, 16.0, place)

## what listens to the stars and drinks the sun on the roofs: home, thing, metres to the right and to the front of the middle of the house, turn
const ROOFS := [["tea", "roof_dish", 2.6, -2.6, 0.5], ["rajan", "roof_dish", -2.0, 0.25, 0.4], ["n2", "roof_dish", 2.6, 0.25, -0.5], ["n4", "roof_dish", -2.8, 0.25, 0.3], ["mill", "roof_dish", 2.2, 0.25, -0.6],
	["school", "roof_orbs", -3.6, 0.0, 0.0], ["gopal", "roof_orbs", 1.2, 0.0, 0.3], ["n1", "roof_orbs", 2.4, 0.0, 0.0], ["n7", "roof_orbs", -2.4, 0.0, 0.0],
	["forge", "roof_panels", 0.0, 1.5, 0.0], ["hari", "roof_panels", 0.6, 1.5, 0.0], ["sarita", "roof_panels", -1.6, 1.5, 0.0], ["n5", "roof_panels", 1.6, 1.5, 0.0], ["n8", "roof_panels", -1.4, 1.5, 0.0]]
func roofs() -> void:
	for row: Array in ROOFS:
		var place: Node3D = top.get_node("Tea_shop" if row[0] == "tea" else "Homes/Home_" + row[0]); var house: Node3D = place.get_node("Shop" if row[0] == "tea" else "House"); var faces := PackedVector3Array()
		for part: MeshInstance3D in house.find_children("House*", "MeshInstance3D", true, false) + house.find_children("Shop*", "MeshInstance3D", true, false): faces.append_array(part.transform * part.mesh.get_faces())
		var high := func(x: float, z: float) -> float:        # the tiles there, from above
			var best := -INF
			for i in range(0, faces.size(), 3): var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, 50, z), Vector3.DOWN, faces[i], faces[i + 1], faces[i + 2]); if hit: best = maxf(best, hit.y)
			return best
		var at := Vector3(row[2], high.call(row[2], row[3]), row[3]); var thing_ := model(row[1], row[1].capitalize().replace(" ", "_"), at, row[4], place)
		if row[1] == "roof_panels":        # as the slope lies under its corners
			var a: float = high.call(at.x - 1.5, at.z - 0.6); var b: float = high.call(at.x + 1.5, at.z - 0.6); var c: float = high.call(at.x - 1.5, at.z + 0.6); var d: float = high.call(at.x + 1.5, at.z + 0.6)
			var right := Vector3(3.0, (b + d - a - c) / 2.0, 0).normalized(); var down := Vector3(0, (c + d - a - b) / 2.0, 1.2).normalized(); thing_.transform = Transform3D(Basis(right, down.cross(right).normalized(), down).orthonormalized(), Vector3(at.x, (a + b + c + d) / 4.0, at.z))

## the one mesh of a model, without the model round it
func piece_of(file: String, title: String, at: Vector3, parent: Node, size := 1.0) -> void:
	var whole: Node = load(MODELS % file).instantiate(); var part: MeshInstance3D = whole.find_children("*", "MeshInstance3D", true, false)[0]
	var node: MeshInstance3D = add(MeshInstance3D.new(), title, parent); node.mesh = part.mesh; node.cast_shadow = part.cast_shadow; node.position = at; node.scale = Vector3.ONE * size; whole.free()

## what moves evenly and never stops needs no script: values that run from x to y in so many seconds, again and again
func for_ever(values: Dictionary, seconds: float, place: Node3D) -> void:
	var turns := Animation.new(); turns.length = seconds; turns.loop_mode = Animation.LOOP_LINEAR
	for what: String in values: var track := turns.add_track(Animation.TYPE_VALUE); turns.track_set_path(track, what); turns.track_insert_key(track, 0.0, values[what].x); turns.track_insert_key(track, seconds, values[what].y)
	var list := AnimationLibrary.new(); list.add_animation("for_ever", turns); var player: AnimationPlayer = add(AnimationPlayer.new(), "Moves", place); player.add_animation_library("", list); player.autoplay = "for_ever"

## kitchen smoke over a roof; village.gd shows it at 6 and 18 h
var smoke_mesh: Mesh
func smoke(at: Vector3, parent: Node) -> void:
	if smoke_mesh == null:
		var whole: Node = load(MODELS % "kitchen_smoke").instantiate(); smoke_mesh = whole.find_children("*", "MeshInstance3D", true, false)[0].mesh; whole.free()
	var node: MeshInstance3D = add(MeshInstance3D.new(), "Kitchen_smoke", parent); node.mesh = smoke_mesh; node.position = at; node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 140.0; node.visibility_range_end_margin = 5.0; node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF; node.add_to_group("kitchen_smoke", true)

## how far the nearest road or footpath is
func way_from(p: Vector3) -> float:
	var best := INF
	for w in ways: best = minf(best, w.distance_squared_to(Vector2(p.x, p.z)))
	return sqrt(best)

## the lamps of the neighbours, two each, in the order of PLAN.md
const FIRST_LAMP := {"hari": 26, "dolma": 28, "bir": 30, "sarita": 32, "gopal": 44, "ram": 46, "hajurba": 48, "anju": 50, "rajan": 52, "kamala": 54}
const CHILD_LAMP := {"hajurba": 34, "dolma": 36, "gopal": 38}        ## Asha, Pema and Nima live with them
const SHIFT := {"n3": Vector3(-4.5, 0, 2.5), "forge": Vector3(-2.5, 0, 2.0), "school": Vector3(-3.0, 0, 1.3)}        ## off a footpath, off the road, and room for a school yard
const DOORS := {"bir": Vector3(0, 1.35, 2.6), "hajurba": Vector3(0, 1.35, 2.8), "hari": Vector3(0, 1.35, 2.7), "dolma": Vector3(0, 1.35, 2.8), "sarita": Vector3(-1.2, 1.35, 2.8), "gopal": Vector3(0, 1.35, 2.8)}        ## to knock on; the story says when
const WORK := ["forge", "mill", "school"]        ## their yards are full of work already
const WING := ["hari", "anju", "n1", "high1", "high3", "n7"]

func yard(home: Dictionary, homes: Node3D) -> void:
	var move: Vector3 = SHIFT.get(home.id, Vector3.ZERO)
	var place := group("Home_" + home.id, Vector3(home.x, home.y, home.z) + move, home.yaw, homes)
	var into := [place]          # where the things of the yard go
	if home.id in Shown.FAMILIES:
		var from: int = Shown.FAMILIES[home.id]; var empty := shown(group("Empty_" + home.id, Vector3.ZERO, 0.0, place), {"from_lamps": from, "until": true, "unseen": true})
		into[0] = shown(group("Family_" + home.id, Vector3.ZERO, 0.0, place), {"from_lamps": from, "unseen": true})
		model("home_" + home.id, "House", Vector3.ZERO, 0.0, empty); model("home_" + home.id + "_back", "House", Vector3.ZERO, 0.0, into[0])
	else: model("home_" + home.id, "House", Vector3.ZERO, 0.0, place)
	var random := RandomNumberGenerator.new(); random.seed = hash(home.id)
	var s := 1.0 if random.randf() < 0.5 else -1.0
	if home.id in WING: s = -1.0 if home.id in ["hari", "n1", "high3"] else 1.0        # the shed stands on side s
	# a thing in the yard, if the ground there is level enough and no path runs through it
	var put := func(file: String, x: float, z: float, yaw := 0.0, free := 1.4, by_day := false) -> bool:
		var at := ground(place, x, z)
		if home.id in WORK and (absf(x) > 4.5 or home.id == "school"): return false
		if absf(at.y) > 1.1 or way_from(place.transform * at) < free: return false
		if file == "yard_wall" and minf(way_from(place.transform * (at + Vector3(2, 0, 0).rotated(Vector3.UP, yaw))), way_from(place.transform * (at - Vector3(2, 0, 0).rotated(Vector3.UP, yaw)))) < 1.3: return false        # nor its ends
		var node := model(file, file.capitalize().replace(" ", "_"), at, yaw, into[0], random.randf_range(0.94, 1.08))
		if by_day: node.add_to_group("out_by_day", true)
		return true
	for i in 4:
		var x: float = [-7.6, -3.5, 3.5, 7.6][i]
		if random.randf() < 0.8 and home.id != "dolma": put.call("yard_wall", x, 9.6, random.randf_range(-0.03, 0.03), 1.9)
	for z: float in [7.6, 3.4]: put.call("yard_wall", -9.8 * s, z, PI / 2, 2.2)
	put.call("banana", -6.8 * s, -4.4); put.call("rock_%d" % random.randi_range(1, 2), 6.6 * s, 8.4, random.randf() * 6.0)
	if home.id in Shown.FAMILIES:
		into[0] = place.get_node("Empty_" + home.id)
		for i in 6: put.call("bed_weeds" if i % 2 else "rock_1", random.randf_range(-7, 7), random.randf_range(6, 9), random.randf() * 6.0)
		into[0] = place.get_node("Family_" + home.id); var i := 0
		for crop: String in ["mustard", "radish", "potato"]:
			for x in 4: put.call("crop_" + crop, (-6.4 + 0.7 * x) * s, 7.2 + 0.75 * i, 0.0, 1.4)
			i += 1
	var own := []
	for number: int in [FIRST_LAMP.get(home.owner, -1), CHILD_LAMP.get(home.owner, -1)]: if number > 0: own.append_array([number, number + 1])
	var awake := {"lamps": own} if own else {"from_lamps": Village.turn(place.name)}
	var yard_of: Node3D = into[0]; var cared := shown(group("Cared_for_" + home.id, Vector3.ZERO, 0.0, yard_of), awake)
	model("care_" + home.id + ("_back" if home.id in Shown.FAMILIES else ""), "Flowers", Vector3.ZERO, 0.0, cared)
	if not home.id in Shown.FAMILIES and home.id != "school": shown(model("yard_unswept", "Unswept", ground(place, 0.4, 7.0), 0.0, place), awake.merged({"until": true}))
	if home.id in Shown.FAMILIES: thing("door_" + {"empty1": "aunt", "empty2": "basketwoman", "empty3": "terracer"}[home.id], "", Vector3(0, 1.35, 2.7), Vector3(1.2, 1.9, 0.5), yard_of)
	if home.owner in DOORS: thing("door_" + home.owner, "", DOORS[home.owner], Vector3(1.2, 1.9, 0.5), place)
	put.call("tulsi", -2.6 * s, 7.4)
	put.call("woodpile", -5.7 * s, 0.4, PI / 2 * -s)
	put.call("haystack", -8.0 * s, -1.6, random.randf() * 6.0, 2.2)
	into[0] = cared
	put.call("mat_chilli" if random.randf() < 0.4 else "mat_grain", 3.4 * s, 7.4, random.randf_range(-0.3, 0.3), 1.6, true)
	put.call("laundry", 7.4 * s, 6.0, random.randf_range(0.5, 1.0) * s, 3.0, true)        # neither pole on a footpath
	into[0] = yard_of
	put.call("pots", 1.9 * s, 5.6, random.randf() * 6.0, 1.0)
	put.call("doko", -4.2 * s, 5.5, random.randf() * 6.0, 1.0)
	match random.randi_range(0, 2):
		0: put.call("maize_rack", -7.4 * s, 6.4, 0.3 * s, 2.0)
		1: put.call("buffalo_shed", 9.0 * s, -0.6, -PI / 2 * s, 3.2) if home.id not in WING + ["hajurba"] else put.call("tree_orange", -7.4 * s, 5.6, 0.0, 2.2)
		2: put.call("tree_orange", -7.2 * s, 5.4, 0.0, 2.2)
	var low: bool = home.floors == 1
	smoke(Vector3(1.6 * s, 4.6 if low else 6.6, -0.3), yard_of)
	if home.owner in FIRST_LAMP:
		lantern(FIRST_LAMP[home.owner], "stone", ground(place, 1.75, 5.9 if home.id in WORK + ["dolma"] else 8.9), 0.0, place)
		model("lantern_hanging", "Lantern_at_the_door", Vector3(-1.05, 2.36, 3.7), 0.0, place, 1.2)
		lamp(FIRST_LAMP[home.owner] + 1, Vector3(-1.05, 1.98, 3.7), place, 6.0)
	if home.owner in CHILD_LAMP:
		lantern(CHILD_LAMP[home.owner], "post", ground(place, -5.4 * s, 6.6), 0.6, place)
		model("lantern_hanging", "Lantern_of_the_child", Vector3(2.5, 2.36, 3.7), 0.0, place, 0.9)
		lamp(CHILD_LAMP[home.owner] + 1, Vector3(2.5, 2.07, 3.7), place, 5.0)

## the wall between Hari and Dolma, with a gate that nobody uses, and lamp 58 on it
func between_the_two(homes: Node3D) -> void:
	var at := Vector2(-161.0, 116.2); var along := Vector2(-0.0625, 0.998); var turn := atan2(-along.y, along.x); var place := group("Wall_of_the_two_families", Vector3.ZERO, 0.0, homes)        # where the footpath crosses it; along runs south
	var i := 0
	for far: float in [-3.1, 5.9, 9.95, 14.0, 18.05]:
		var p := at + along * far; i += 1; model("yard_wall", "Wall_%d" % i, Ground.on(p.x, p.y) + Vector3.UP * 0.25, turn, place, 1.02)
	var post := model("wall_gate", "Gate_posts", Ground.on(at.x, at.y), turn, place)
	var gate := thing("wall_gate", "", post.transform * Vector3(-0.64, 0, 0.25), Vector3(1.3, 1.7, 0.5), place, "res://scripts/house/moves.gd"); gate.rotation.y = turn; gate.get_node("Shape").position = Vector3(0.64, 0.9, -0.1)
	gate.flag = "wall_open"; gate.turn = Vector3(0, -155, 0); gate.seconds = 2.2; gate.prompt_back = ""; model("wall_gate_leaf", "Leaf", Vector3.ZERO, 0.0, gate)
	var light := group("Light_when_open", post.transform * Vector3(0, 1.92, 0.4), 0.0, place); gate.shows = light; model("lantern_hanging", "Lantern", Vector3.ZERO, 0.0, light, 1.1); lamp(0, Vector3(0, -0.34, 0), light, 7.0, 2.4)
	var sit := at + along * 2.15; model("shared_bench", "Bench_for_two", Vector3(sit.x - 0.35, Ground.height(sit.x - 0.9, sit.y), sit.y), turn + PI, place)
	var last := at + along * 3.55; lantern(58, "stone", Ground.on(last.x, last.y), 0.0, place)

## prints of a cat from the chautari past the water spout to a warm stone; they are there while paw_trail is set, the stones always
func paws() -> void:
	var place := group("Paw_trail"); var up: Array = world.paths[2]; var steps: Array = world.paths[3]
	var stops: Array[Vector2] = [Vector2(-119.2, 42.4), Vector2(-144.6, 41.3), Vector2(-173.2, 48.8), Vector2(-207.8, 45.0), Vector2(-191.0, 21.0)]        # beside the ways, never on them
	var ways_between := [range(3, 14).map(func(i: int) -> Vector2: return Vector2(up[i][0] - 0.25, up[i][2] - 0.95)), [Vector2(-149.6, 40.2)] + range(0, 6).map(func(i: int) -> Vector2: return Vector2(steps[i][0] + 0.75, steps[i][2] - 0.6)), [Vector2(-181.0, 47.6), Vector2(-190.0, 46.4)], []]
	for i in 5:
		var here := Ground.on(stops[i].x, stops[i].y); var warm := i == 4; var on_to: Vector2 = stops[mini(i + 1, 4)] - stops[mini(i, 3)]; var yaw := atan2(on_to.x, on_to.y)
		model("warm_stone" if warm else "paw_stone", "Stone_%d" % (i + 1), here, PI / 2 if warm else yaw + 0.4 * i, place)
		var paw := thing("paw_%d" % (i + 1), "", here, Vector3(3.2, 1.0, 3.2) if warm else Vector3(1.7, 1.0, 1.7), place, "res://scripts/village/take.gd"); paw.only_while = "paw_trail"; paw.get_node("Shape").position.y = 0.45
		var prints: Array[Transform3D] = []; var turn := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 1.5); var top_ := 0.36 if warm else 0.24
		for k in 4: prints.append(Transform3D(turn, Vector3(0, top_, 0) + turn * Vector3(0.05 * (1 if k % 2 else -1), 0, -0.24 + 0.16 * k)))
		if i < 4: for print_ in prints_along(([stops[i]] + ways_between[i] + [stops[i + 1]]).map(func(p: Vector2) -> Array: return [p.x, p.y]), 1.0, 1.0): prints.append(Transform3D(print_.basis, print_.origin - here))
		many("paw_print", "Prints", prints, paw)

## one print every 0.4 m, left and right of a line of points: [x, z] on the ground or [x, z, y] on something built; null is a jump
func prints_along(line: Array, from: float, until: float) -> Array[Transform3D]:
	var prints: Array[Transform3D] = []; var left := 0.2; var foot := 1.0; var first := Vector2(line[0][0], line[0][1]); var last := Vector2(line[-1][0], line[-1][1])
	for j in line.size() - 1:
		if line[j] == null or line[j + 1] == null: left = 0.2; continue
		var a := Vector2(line[j][0], line[j][1]); var b := Vector2(line[j + 1][0], line[j + 1][1]); var long := a.distance_to(b); var ahead := (b - a) / long
		while left < long:
			var p := a + ahead * left + Vector2(-ahead.y, ahead.x) * 0.07 * foot; var t := left / long; foot = -foot; left += 0.4
			if p.distance_to(first) < from or p.distance_to(last) < until: continue
			var built: bool = line[j].size() == 3; var up_ := Vector3.UP if built else Ground.normal(p.x, p.y); var right := up_.cross(Vector3(ahead.x, 0, ahead.y)).normalized(); var at := Vector3(p.x, lerpf(line[j][2], line[j + 1][2], t), p.y) if built else Ground.on(p.x, p.y)
			prints.append(Transform3D(Basis(right, up_, right.cross(up_)).scaled(Vector3.ONE * 1.5), at + up_ * 0.03))
		left -= long
	return prints

## where Kitler walked before he came home, and what he keeps there: scripts/village/trails.gd
func trails() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/trails.json")); var place := group("Paw_trails"); place.set_script(load("res://scripts/village/trails.gd"))
	for n: String in data:
		var line: Array = data[n].line; var end: Array = line[-1]; var steps := prints_along(line, 0.0, 0.7); many("paw_print", "Prints_" + n, steps, place); var prints: MultiMeshInstance3D = place.get_node("Prints_" + n); prints.material_override = load("res://art/models/village/print.tres")
		var box := AABB(steps[0].origin, Vector3.ZERO); for step in steps: box = box.expand(step.origin)
		prints.visibility_range_end = box.size.length() / 2 + 30.0
		if not data[n].has("secret"): continue
		var before: Array = line[-2]; var secret := thing("trail_" + n, "Look", Vector3(end[0], end[2], end[1]) if end.size() == 3 else Ground.on(end[0], end[1]), Vector3(1.2, 0.8, 1.2), place); var up_ := Ground.normal(end[0], end[1]) if end.size() == 2 else Vector3.UP; secret.basis = Basis(Quaternion(Vector3.UP, up_)) * Basis(Vector3.UP, atan2(before[0] - end[0], before[1] - end[1])); secret.get_node("Shape").position.y = 0.35
		many("secret_" + data[n].secret, "Secret", [Transform3D.IDENTITY], secret)
		if end.size() == 2 and secret.position.y < 420.0: clear.append("[%.2f, %.2f, 0, 0.3, 0.3]" % end)        # he has trodden the grass down

## wooden signposts where footpaths leave the road
func signposts() -> void:
	var signs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/signs.json")); var place := group("Signposts"); var posts := {}
	for k: String in signs.by_path:
		var line: Array = world.paths[int(k)]; var near := Vector2(line[0][0], line[0][2]); var on := Vector2(line[3][0], line[3][2]); var spot := ""
		for id: String in posts:
			if posts[id].at.distance_to(near) < 14.0: spot = id
		if spot == "": spot = signs.by_path[k]; posts[spot] = {"at": near, "arms": [], "along": (on - near).normalized()}
		posts[spot].arms.append([on, signs.by_path[k]])
	for c: Dictionary in signs.crossings:
		var at := Vector2(c.at[0], c.at[1]); var arms := []
		for arm: Array in c.arms: arms.append([Vector2(arm[0], arm[1]), arm[2]])
		for id: String in posts.keys(): if posts[id].at.distance_to(at) < 14.0 and posts[id].arms.size() == 1 and arms.any(func(arm: Array) -> bool: return arm[1] == posts[id].arms[0][1]): posts.erase(id)        # the crossing says it already
		posts["crossing_%d_%d" % c.at] = {"at": at, "arms": arms, "along": Vector2(1, 0).rotated(hash(arms[0][1]) % 6)}
	for id: String in posts:
		var at: Vector2 = posts[id].at; var best := at; var room := 0.0
		for i in 16:        # beside the road, not on it
			var p := at + Vector2(3.4, 0).rotated(TAU * i / 16.0); var free := way_from(Vector3(p.x, 0, p.y)) - 0.1 * absf(Ground.height(p.x, p.y) - Ground.height(at.x, at.y))
			if free > room: room = free; best = p
		var post := model("signpost", "To_" + id, Ground.on(best.x, best.y), 0.0, place); var i := 0
		for arm: Array in posts[id].arms:
			var d: Vector2 = arm[0] - at; var board := model("signpost_arm", "Arm_%d" % (i + 1), Vector3(0, 1.95 - 0.33 * i, 0), atan2(-d.y, d.x), post, 1.15); i += 1
			for back in 2:
				var text: Label3D = add(Label3D.new(), "Words_%d" % (back + 1), board)
				text.text = signs.places[arm[1]]; text.font_size = 64; text.pixel_size = 0.0021; text.outline_size = 0; text.modulate = Color(0.93, 0.87, 0.72); text.double_sided = false
				text.position = Vector3(0.5, 0.02, -0.045 if back else 0.045); text.rotation.y = PI * back; text.visibility_range_end = 30.0; text.width = 420; text.autowrap_mode = TextServer.AUTOWRAP_OFF

## Small boards along the first ride, by whoever wrote the letter: [metres down the road, side, words]
func paw_boards() -> void:
	var place := group("Paw_boards"); var road: Array = world.roads.arrival; var gone := 0.0; var next := 0; var signs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/signs.json")).paw
	for i in road.size() - 1:
		var a := Vector2(road[i][0], road[i][2]); var b := Vector2(road[i + 1][0], road[i + 1][2]); gone += a.distance_to(b)
		if next == signs.size() or gone < signs[next][0]: continue
		var way := (b - a).normalized(); var side: float = signs[next][1]; var at := b + Vector2(-way.y, way.x) * side * 3.4; next += 1
		var board := model("paw_board", "Board_%d" % next, Ground.on(at.x, at.y), atan2(-way.x, -way.y) + side * 0.3, place, 1.75)
		var text: Label3D = add(Label3D.new(), "Words", board); text.text = signs[next - 1][2]; text.font = load("res://art/fonts/Kalam-Regular.ttf"); text.font_size = 96; text.pixel_size = 0.00205; text.outline_size = 0; text.line_spacing = -38.0
		text.modulate = Color(0.95, 0.90, 0.76); text.double_sided = false; text.position = Vector3(-0.14, 0.86, 0.04); text.rotation.z = 0.03; text.visibility_range_end = 60.0

func tea_shop() -> void:
	var home: Dictionary = world.homes[0]
	var shop := group("Tea_shop", Vector3(home.x - 3.0, home.y, home.z), PI / 2)        # the front stays off the road
	model("tea_shop", "Shop", Vector3.ZERO, 0.0, shop)
	var wood := model("tea_wood", "Dry_wood", Vector3(3.75, 0.4, 0.75), PI / 2, shop); shown(wood, {"flag": "maya_has_wood"})
	thing("maya_wood", "Stack the logs", Vector3(3.75, 0.8, 0.75), Vector3(0.8, 1.1, 1.4), shop)
	seat("tea_seat", Vector3(1.0, 0.72, -1.2), 0.0, shop, Vector3(1.7, 0.4, 0.45)).get_node("Eyes").rotation.y = 0.0
	seat("tea_bench", Vector3(2.75, 0.72, 1.15), PI, shop, Vector3(2.2, 0.4, 0.45))
	seat("tea_bench_2", Vector3(-3.0, 0.72, 1.15), PI, shop, Vector3(1.9, 0.4, 0.45))
	model("lantern_hanging", "Lantern", Vector3(-0.3, 2.62, -1.6), 0.0, shop)
	lamp(2, Vector3(-0.3, 2.28, -1.6), shop, 9.0, 2.2)
	var fire := shown(group("Fire", Vector3(-2.6, 0.34, -3.05), 0.0, shop), {"lamps": [2]}); flames(Vector3.ZERO, 0.24, fire)
	smoke(Vector3(-2.6, 5.9, -3.6), shop)
	indoors(Vector3(0, 1.6, -2.5), Vector3(8.4, 2.6, 5.0), shop)
	lantern(25, "post", Vector3(-4.9, 0.0, 1.2), 0.3, shop)
	# the tables outside, beside the lane where you see who drinks tea; the lane is at its +z
	var out := group("Tables_outside", Ground.on(-119.0, 32.5), 1.855)
	model("tea_awning", "Cloth_and_tables", Vector3.ZERO, 0.0, out); model("marigolds", "Marigolds", Vector3(-2.75, 0, 1.35), 0.4, out)
	seat("tables_seat", Vector3(-1.0, 0.5, -0.8), PI, out, Vector3(0.9, 0.3, 0.45)); seat("tables_seat_2", Vector3(1.0, 0.5, 0.9), 0.0, out, Vector3(0.9, 0.3, 0.45))
	var glow := shown(group("Light", Vector3(0.0, 2.02, 0.05), 0.0, out), {"lamps": [2]}); hanging(0, Vector3.ZERO, glow, 7.0, 1.0)
	shown(model("care_tea", "Flowers", Vector3.ZERO, 0.0, shop), {"lamps": [2, 25]}); thing("door_maya", "", Vector3(4.6, 1.25, -2.4), Vector3(0.5, 1.9, 1.2), shop)

func chautari() -> void:
	var at: Array = world.places.chautari
	var place := group("Chautari", Vector3(at[0] - 2.9, at[1], at[2] + 1.0), PI / 2)
	model("chautari", "Platform", Vector3.ZERO, 0.0, place)
	model("tree_pipal", "Pipal_and_banyan", Vector3(0, 0.8, 0), 0.4, place)
	seat("chautari_seat", Vector3(1.7, 0.6, 1.9), PI + 0.5, place, Vector3(1.2, 0.5, 0.9))
	seat("chautari_seat_2", Vector3(-1.7, 0.6, 1.9), PI - 0.5, place, Vector3(1.2, 0.5, 0.9))
	model("stone_bench", "Bench", ground(place, -4.6, 1.6), 1.1, place)
	lantern(70, "stone", ground(place, 3.6, 1.2), 0.0, place)

## loose stones beside a footpath, from its point first on
func loose_stones(id: String, place: Node3D, line: Array, first: int, count := 6) -> void:
	for i in count:
		var a: Array = line[first + i]; var b: Array = line[first + 1 + i]
		var here := Vector3(a[0], 0, a[2]).lerp(Vector3(b[0], 0, b[2]), 0.5)
		var ahead := Vector3(b[0] - a[0], 0, b[2] - a[2]).normalized(); var side := Vector3(-ahead.z, 0, ahead.x) * (0.28 if i % 2 else -0.28)
		var spot := Ground.on(here.x + side.x, here.z + side.z)
		var stone := thing(id + "_%d" % (i + 1), "", spot, Vector3(1.0, 0.6, 0.9), place, "res://scripts/village/path_stone.gd")
		stone.set_meta("place", spot)
		var out := Ground.on(spot.x + side.x * 4.2, spot.z + side.z * 4.2)
		stone.aside = out - spot + Vector3(0, 0.08, 0); stone.tilt = Vector3(0.25 - 0.1 * (i % 3), 0.9 + i, 0.3 * (1 if i % 2 else -1))
		model("path_stone_%d" % (i + 1), "Stone", Vector3.ZERO, 0.0, stone)
		clear.append("[%.2f, %.2f, %.3f, 1.05, 0.9]" % [here.x, here.z, atan2(-ahead.z, ahead.x)])        # no other slabs here

## the way from the chautari down to the forge, and the one up to the homes
func footpaths() -> void:
	var place := group("Lower_footpath"); var line: Array = world.paths[1]
	loose_stones("path_stone", place, line, 2); loose_stones("upper_stone", group("Upper_footpath"), world.paths[2], 5)
	var l: Array = line[7]; lantern(4, "stone", Ground.on(l[0] + 1.7, l[2] - 0.5), 0.0, place)

func market() -> void:
	var at: Array = world.places.market
	var place := group("Market", Vector3(at[0], at[1], at[2]))
	# a loose ring round the shade tree, open to the two footpaths (west, and north between greens and cloth)
	var stalls := {"sell": [-4.4, -4.3, 0.7], "seeds": [-5.6, 3.5, 1.9], "animals": [-1.4, 6.9, 2.9], "greens": [-1.1, -5.9, 0.05], "cloth": [5.7, -4.1, -0.75], "pots": [7.3, 0.0, -1.55], "fruit": [3.3, 6.7, -2.8], "snacks": [7.4, 4.6, -2.05]}
	var stands := {}
	for kind: String in stalls:
		var s: Array = stalls[kind]; var stand := group("Stall_" + kind, Vector3(s[0], 0, s[1]), s[2], place); stands[kind] = stand
		if kind in Shown.STALLS:
			shown(stand, {"from_lamps": Shown.STALLS[kind], "unseen": true})
			shown(model("stall_frame", "Bare_frame_" + kind, stand.position, stand.rotation.y, place), {"from_lamps": Shown.STALLS[kind], "until": true, "unseen": true})
		model("stall_" + kind, "Built_up", Vector3.ZERO, 0.0, stand)
		if kind != "animals": shown(model("stall_cover", "Night_cover_" + kind, Vector3(0, 0, 0.1), 0.0, stand, 1.0), {"hours": Vector2(18.5, 6.0)})
	var stall := func(kind: String, title: String) -> Node3D: return stands[kind] if kind in Shown.STALLS else group(title, stands[kind].position, stands[kind].rotation.y, place)
	var sell: Node3D = stall.call("sell", "Selling")
	thing("market_sell", "Sell", Vector3(1.1, 1.4, 0.9), Vector3(1.4, 1.4, 1.0), sell)
	var sold := group("Sold", Vector3.ZERO, 0.0, sell); var i := 0
	for crop: String in ["potato", "mustard", "radish", "chilli", "maize", "pumpkin"]:
		model("pile_" + crop, crop, Vector3(-1.2 + 0.62 * (i % 3), 0.75, 0.42 - 0.42 * (i / 3)), i * 1.3, sold, 0.85).visible = false
		i += 1
	thing("market_seeds", "Buy", Vector3(0, 0.6, 0.8), Vector3(2.8, 1.2, 0.9), stall.call("seeds", "Seeds"))
	thing("market_animals", "Buy an animal", Vector3(0.2, 0.7, 1.0), Vector3(2.6, 1.4, 1.2), stall.call("animals", "Animals"))
	var greens: Node3D = stall.call("greens", "Greens_goods"); i = 0
	for kind: String in ["onion", "cauliflower", "tomato", "mustard", "radish", "potato", "ginger", "onion"]:
		model("pile_" + kind, kind, Vector3(-1.3 + 0.85 * (i % 4), 0.03 if i < 4 else 0.42, 0.55 if i < 4 else -0.45), i * 1.7, greens, 1.15); i += 1
	var fruit: Node3D = stall.call("fruit", "Fruit_goods"); i = 0
	for kind: String in ["orange", "lemon", "orange", "pumpkin", "orange", "chilli", "lemon", "maize"]:
		model("pile_" + kind, kind, Vector3(-1.05 + 0.7 * (i % 4), 0.62 if i < 4 else 0.38, -0.05 if i < 4 else 0.55), i * 1.1, fruit); i += 1
	model("tree_shade", "Shade_tree", Vector3(2.2, 0, 1.4), 1.0, place)
	model("seat_ring", "Seat_round_the_tree", Vector3(2.2, 0, 1.4), PI + 0.4, place, 0.66)
	model("weighing_post", "Weighing_post", Vector3(5.9, 0, 7.6), 0.3, place, 0.85)
	var board := model("notice_board", "Notice_board", Vector3(-8.6, 0, -2.2), 1.25, place)
	thing("market_board", "Read", board.position + Vector3(0, 1.3, 0), Vector3(1.4, 1.6, 1.4), place)
	model("doko", "Doko", Vector3(-3.3, 0, -6.6), 0.0, place); model("doko", "Doko_2", Vector3(8.6, 0, 2.3), 2.0, place); model("doko", "Doko_3", Vector3(-7.4, 0, 3.6), 1.0, place, 1.1)
	model("pots", "Water_pots", Vector3(-6.9, 0, -4.4), 0.8, place); model("mat_chilli", "Chilli_mat", Vector3(-3.6, 0.02, 5.4), 0.5, place).add_to_group("out_by_day", true); model("mat_grain", "Grain_mat", Vector3(9.2, 0.02, -2.6), -0.3, place).add_to_group("out_by_day", true)
	model("woodpile", "Firewood_to_sell", Vector3(-7.4, 0, 6.8), 2.2, place)
	model("flag_line_10m", "Flags", Vector3(-2.4, 3.7, -6.6), 0.25, place)
	var early := shown(group("Before_the_fire", Vector3.ZERO, 0.0, place), {"from_lamps": Shown.FIRE, "until": true})        # until there is a fire the goods lie there till dusk
	shown(model("market_middle", "Goods_in_the_middle", Vector3.ZERO, 0.0, early), {"hours": Vector2(6.2, 18.5)})
	shown(model("market_middle", "Goods_in_the_middle", Vector3.ZERO, 0.0, place), {"hours": Vector2(6.2, 17.5), "from_lamps": Shown.FIRE})
	model("market_edge", "Behind_the_stalls", Vector3.ZERO, 0.0, place); model("kiosk", "Tea_kiosk", ground(place, -10.5, 4.2), 3.0, place)
	# the evening fire takes the place of the goods
	var hearth := Vector3(-1.5, 0, 0.2); var fire := shown(group("Evening_fire", hearth, 0.0, place), {"from_lamps": Shown.FIRE, "hours": Vector2(17.5, 20.5)})
	for file: String in ["fire_ring", "fire_seats"]: model(file, file.capitalize().replace(" ", "_"), Vector3.ZERO, 0.0, fire)
	flames(Vector3(0, 0.08, 0), 0.85, fire); lamp(0, Vector3(0, 0.9, 0), fire, 12.0, 4.0); steady_smoke(Vector3(0, 1.0, 0), fire)
	var round_it := group("Places_at_the_fire", hearth, 0.0, place)
	for n in 8:
		var q := n * PI / 4 + 0.39; var spot: Marker3D = add(Marker3D.new(), "evening_fire_%d" % (n + 1), round_it); spot.position = Vector3(sin(q), 0, cos(q)) * 2.0; spot.rotation.y = q
		if n == 5: seat("fire_seat", spot.position + Vector3.UP * 0.3, q, fire, Vector3(0.6, 0.6, 0.6))        # nobody else sits on the sixth: it is kept free for you

## bamboo poles from the tea shop to the market, left and right of the lane in turn, and from 16 lamps on flags and small lights from one to the next
func lane() -> void:
	var place := group("Lane"); var line := PackedVector2Array(); var tops: Array[Vector3] = []; var side := 1.0; var next := 0.0
	for p: Array in world.roads.valley: if p[2] > 27.0 and p[2] < 121.0 and p[0] < -60.0: line.append(Vector2(p[0], p[2]))
	line.reverse()
	for p: Array in world.paths[33]: line.append(Vector2(p[0], p[2]))
	for i in range(1, line.size() - 1):
		next -= line[i].distance_to(line[i - 1])
		if next > 0.0: continue
		var ahead := (line[i + 1] - line[i - 1]).normalized(); var out := 4.4 if line[i].x < -93.0 and line[i].y < 120.0 else 2.4; var at := line[i] + Vector2(-ahead.y, ahead.x) * side * out
		while way_from(Vector3(at.x, 0, at.y)) < 1.6: at += Vector2(-ahead.y, ahead.x) * side * 0.3
		next = 10.5; side = -side; tops.append(Ground.on(at.x, at.y) + Vector3.UP * 5.2)
		model("lane_pole", "Pole_%d" % tops.size(), tops[-1] - Vector3.UP * 5.2, i, place)
	for i in tops.size() - 1:
		var along := (tops[i + 1] - tops[i]) / 12.0; var across := along.cross(Vector3.UP).normalized()
		var string := model("lane_string", "String_%d" % (i + 1), Vector3.ZERO, 0.0, place); string.transform = Transform3D(along, across.cross(along).normalized(), across, (tops[i] + tops[i + 1]) / 2.0); shown(string, {"from_lamps": Shown.LANE})

## three of the painted flames of the stove at home make a fire
func flames(at: Vector3, size: float, parent: Node) -> void:
	var card := QuadMesh.new(); card.size = Vector2(1, 1.3); card.center_offset.y = 0.65; card.material = load("res://art/models/house/flame.tres")
	for part: Array in [["Flame_1", Vector3.ZERO, 1.0], ["Flame_2", Vector3(-0.26, -0.03, 0.12), 0.7], ["Flame_3", Vector3(0.24, -0.03, -0.1), 0.6]]:
		var node: MeshInstance3D = add(MeshInstance3D.new(), part[0], parent); node.mesh = card; node.position = at + part[1] * size; node.scale = Vector3.ONE * part[2] * size
		node.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0); node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.visibility_range_end = 90.0; node.visibility_range_end_margin = 5.0; node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

## smoke all day long, not only when the kitchens cook
func steady_smoke(at: Vector3, parent: Node) -> void:
	smoke(at, parent); var up: MeshInstance3D = parent.get_node("Kitchen_smoke"); up.name = "Smoke"; up.remove_from_group("kitchen_smoke")
	up.material_override = load("res://art/models/village/smoke.tres").duplicate(); up.material_override.set_shader_parameter("strength", 0.8)

func bridges() -> void:
	var place := group("Bridges")
	for id: String in ["bridge", "small_bridge", "south_bridge", "north_bridge"]:
		var a: Array = world.bridges[id][0]; var b: Array = world.bridges[id][1]
		var yaw := atan2(a[2] - b[2], b[0] - a[0])
		model("bridge_" + (id.get_slice("_", 0) if "_" in id else "hanging"), id.capitalize().replace(" ", "_"), Vector3(a[0], a[1], a[2]), yaw, place)

## a lantern on a hook, with its lamp
func hanging(number: int, at: Vector3, parent: Node, reach := 6.0, size := 1.2) -> void:
	model("lantern_hanging", "Lantern_%d" % number, at, 0.0, parent, size)
	lamp(number, at - Vector3(0, 0.32 * size, 0), parent, reach)

## Bir's open smithy beside his home; the lower footpath ends under its roof
func forge() -> void:
	var place := group("Forge", Vector3(-109.5, 57.8, 67.3), 1.36)
	model("forge", "Smithy", Vector3.ZERO, 0.0, place)
	var hearth := Vector3(-1.2, 0.9, -1.42)
	shown(model("forge_cold", "Cold", hearth, 0.0, place), {"flag": "!forge_lit"})
	var lit := group("Lit", hearth, 0.0, place); shown(lit, {"flag": "forge_lit"})
	flames(Vector3(0, 0.02, 0), 0.62, lit); steady_smoke(Vector3(0, 4.6, -0.4), lit); lamp(0, Vector3(0, 0.5, 0.2), lit, 7.0, 1.8)
	thing("forge_fire", "", Vector3(-1.2, 1.15, -1.0), Vector3(1.8, 0.9, 1.1), place)
	hanging(71, Vector3(0.3, 2.5, 0.9), place, 9.0)

## the wheel stands north of the miller's home, the water comes from the slope behind it
func mill() -> void:
	var home: Node3D = top.get_node("Homes/Home_mill")
	var place := group("Mill", home.transform * Vector3(5.5, 0, 0), home.rotation.y)
	model("mill_channel", "Channel", Vector3.ZERO, 0.0, place)
	var wheel := model("mill_wheel", "Wheel", Vector3(0, 1.55, 0), -PI / 2, place); wheel.set_script(load("res://scripts/village/wheel.gd"))
	shown(model("mill_fall", "Falling_water", Vector3.ZERO, 0.0, place), {"lamps": [63]})
	model("mill_stones", "Millstones", Vector3(-9.0, 0, 6.4), 0.5, place)
	lantern(63, "stone", ground(place, 1.9, 6.2), 0.0, place); lantern(64, "post", Vector3(-1.7, 0, 3.4), 0.6, place); lantern(65, "stone", Vector3(-7.0, 0, 7.4), 0.0, place)

func school() -> void:
	var place := group("School_yard", top.get_node("Homes/Home_school").position, 1.983)
	model("school_board", "Blackboard", Vector3(-4.0, 0, 6.2), 0.0, place)
	for i in 6: model("school_desk", "Desk_%d" % (i + 1), Vector3(-4.8 + 1.6 * (i % 2), 0, 7.9 + 1.35 * (i / 2)), 0.05 * (i % 3 - 1), place)
	model("school_pole", "Flag_pole", Vector3(3.2, 0, 9.4), 0.0, place)
	model("school_bell", "Bell", Vector3(5.4, 0, 6.0), -0.4, place)
	shown(model("school_slates", "Mended_roof", Vector3(2.4, 3.85, 1.4), 0.0, place), {"flag": "school_roof"})        # MENDED in village_homes.py
	model("school_ladder", "Ladder", Vector3(2.4, 0, 6.15), 0.0, place); thing("school_ladder", "", Vector3(2.4, 1.2, 5.9), Vector3(1.1, 2.4, 1.1), place)
	model("slate_pile", "Slate_pile", Vector3(6.8, 0, 8.6), -0.35, place)
	for i in 4:
		var slate := thing("slate_%d" % (i + 1), "", Vector3(6.8, 0, 8.6) + Vector3(-0.78 + 0.52 * i, 0, 0.3).rotated(Vector3.UP, -0.35), Vector3(0.5, 0.8, 0.5), place, "res://scripts/village/take.gd"); slate.rotation.y = -0.35
		slate.get_node("Shape").position.y = 0.4; model("slate", "Slate", Vector3.ZERO, 0.0, slate).rotation = Vector3(-0.32, 0.05 * (i % 3 - 1), 0)
	hanging(66, Vector3(-4.4, 2.3, 4.0), place); hanging(67, Vector3(0.6, 2.3, 4.0), place); lantern(68, "stone", Vector3(0.4, 0, 9.4), 0.0, place)

func water_spout() -> void:
	var at: Array = world.places.water_spout
	var place := group("Water_spout", Vector3(at[0] - 5.0, at[1], at[2]), PI / 2)
	model("water_spout", "Stone_spouts", Vector3.ZERO, 0.0, place)
	lantern(69, "stone", Vector3(4.7, 0, 2.6), 0.0, place)

func temple() -> void:
	var at: Array = world.places.temple
	var place := group("Temple", Vector3(at[0] - 3.5, at[1], at[2]), 1.25)
	model("temple", "Pagoda", Vector3.ZERO, 0.0, place)
	var bell := group("Great_bell", Vector3(-4.6, 2.25, 6.2), 0.3, place)        # its tongue hangs there once you have brought it
	shown(model("bell_tongue", "Tongue", Vector3.ZERO, 0.0, bell), {"flag": "bell_rung"}); thing("great_bell", "", Vector3(0, -0.75, 0), Vector3(1.1, 1.3, 1.6), bell)
	lantern(73, "stone", Vector3(-2.7, 0, 7.4), 0.0, place)

## ---- the far places ----

## a group at a place of world.json, moved by x and z metres, standing on the ground
func far_place(id: String, title: String, x := 0.0, z := 0.0, yaw := 0.0) -> Node3D:
	var at: Array = world.places[id]
	return group(title, Ground.on(at[0] + x, at[2] + z), yaw)

## one thing on the ground of a place, given as metres to the right and to the front
func on(place: Node3D, file: String, title: String, x: float, z: float, yaw := 0.0, size := 1.0) -> Node3D:
	return model(file, title, ground(place, x, z), yaw, place, size)

func stupa() -> void:
	var place := far_place("stupa", "Stupa", 0, 0, 0.93)
	model("stupa", "Dome", Vector3.ZERO, 0.0, place)
	lantern(88, "stone", ground(place, 7.4, 6.6), 0.0, place); lantern(89, "stone", ground(place, -6.0, -7.6), 0.0, place)

const GLASSES := [[1, -4.1, 0.47], [-1, -3.3, 0.47], [1, -2.45, 0.62]]        ## side, how far down the tube, how far from its middle: as in tools/village_far.py
func telescope() -> void:
	var place := far_place("telescope", "Star_telescope", 7.0)        # it looks north, to where the star fell
	place.scale = Vector3.ONE * 1.3
	model("telescope", "Telescope", Vector3.ZERO, 0.0, place)
	lamp(106, Vector3(0, 1.7, 5.4), place, 12.0, 1.4)
	# the tube turns a little when it finds the empty place; its three glasses are under moss until somebody wipes them
	var tube := thing("telescope_tube", "", Vector3(0, 5.2, 0), Vector3(0.4, 0.4, 0.4), place, "res://scripts/house/moves.gd"); tube.flag = "telescope_done"; tube.turn = Vector3(6, 0, 0); tube.seconds = 6.0; tube.prompt_back = ""
	model("telescope_tube", "Tube", Vector3.ZERO, 0.0, tube); shown(model("telescope_awake", "Awake", Vector3.ZERO, 0.0, tube), {"lamps": [106]})
	for i in 3:
		var glass := thing("lens_%d" % (i + 1), "", Vector3.ZERO, Vector3(0.6, 0.6, 0.4), tube); glass.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-52)), Vector3.ZERO) * Transform3D(Basis(Vector3.UP, GLASSES[i][0] * PI / 2), Vector3(GLASSES[i][0] * GLASSES[i][2], GLASSES[i][1], 0)); glass.get_node("Shape").position.z = 0.1
		shown(model("moss_pad", "Moss", Vector3(0, 0, 0.1), 0.0, glass), {"flag": "!lens_%d" % (i + 1)})
	thing("eyepiece", "", Vector3(0, 1.6, 4.85), Vector3(1.0, 1.3, 1.1), place)

func mine() -> void:
	var place := far_place("mine", "Old_mine", 11.0, 0, -PI / 2)
	model("mine_mouth", "Mouth", Vector3.ZERO, 0.0, place); model("mine_cart", "Cart", Vector3(0, 0.02, 5.6), 0.0, place)
	lantern(84, "post", ground(place, 1.9, 2.2), 0.5, place)
	var huts := far_place("miners_huts", "Miners_huts")
	on(huts, "hut_miner_1", "Hut_1", -6.0, 5.5, 2.5); on(huts, "hut_miner_2", "Hut_2", 5.6, 5.0, -2.5); on(huts, "woodpile", "Firewood", -0.5, 7.2, PI); on(huts, "mine_cart", "Old_cart", 7.4, -1.6, 0.7)
	lantern(85, "post", ground(huts, 1.0, 1.6), 0.0, huts)
	var kiln := far_place("charcoal_kiln", "Charcoal_kiln", 0, 0, facing("charcoal_kiln"))
	model("charcoal_kiln", "Kiln", Vector3.ZERO, 0.0, kiln); on(kiln, "doko", "Doko", 3.4, 2.6)

## a stone bench you can sit on
func bench(place: Node3D, x: float, z: float, yaw: float) -> void:
	var node := on(place, "stone_bench", "Bench", x, z, yaw)
	seat("bench_" + str(place.name).to_lower(), Vector3(0, 0.6, 0), PI, node, Vector3(1.7, 0.4, 0.5))

## the same model many times: one MultiMesh for each part. Spots are in the holder's own metres.
func many(file: String, title: String, spots: Array[Transform3D], parent: Node3D) -> void:
	if spots.is_empty(): return
	var middle := spots[spots.size() / 2].origin; var whole: Node = load(MODELS % file).instantiate(); var parts := whole.find_children("*", "MeshInstance3D", true, false); var holder: Node3D = null if parts.size() == 1 else group(title, middle, 0.0, parent)
	for part: MeshInstance3D in parts:
		var mesh := MultiMesh.new(); mesh.transform_format = MultiMesh.TRANSFORM_3D; mesh.mesh = part.mesh; mesh.instance_count = spots.size(); var numbers := PackedFloat32Array()        # the buffer, because set_instance_transform is lost without a window
		for t in spots:
			var o := t.origin - middle; var b := t.basis
			numbers.append_array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z])
		mesh.buffer = numbers
		var node: MultiMeshInstance3D = add(MultiMeshInstance3D.new(), part.name if holder else title, holder if holder else parent); node.multimesh = mesh; if not holder: node.position = middle
		node.cast_shadow = part.cast_shadow
		for key: String in ["visibility_range_begin", "visibility_range_end", "visibility_range_begin_margin", "visibility_range_end_margin", "visibility_range_fade_mode"]: node.set(key, part.get(key))
	whole.free()

## the lamps of the village repairs that belong to no other place
func repairs() -> void:
	var place := group("Repairs"); var way: Array = world.paths[2]; var steps: Array = world.paths[3]; var over: Array = world.bridges.bridge; var small: Array = world.bridges.small_bridge
	lantern(57, "stone", Ground.on(way[8][0] + 1.6, way[8][2] + 1.6), 0.0, place)
	lantern(59, "stone", Ground.on(steps[18][0] + 2.0, steps[18][2]), 0.0, place)
	lantern(60, "post", Ground.on(over[0][0] + 3.0, over[0][2] + 3.6), 0.0, place); lantern(61, "stone", Ground.on(over[1][0] - 3.0, over[1][2] - 3.6), 0.0, place); lantern(62, "post", Ground.on(over[1][0] - 3.0, over[1][2] + 3.6), 0.0, place)
	lantern(75, "stone", Ground.on(small[0][0] + 2.5, small[0][2] + 3.6), 0.0, place)
	var fest := far_place("market", "Festival_ground", 3.0, 17.0)
	model("festival_pole", "Pole", Vector3.ZERO, 0.0, fest); lantern(74, "stone", ground(fest, -3.2, 0.6), 0.0, fest); lantern(100, "stone", ground(fest, 3.2, 0.6), 0.0, fest)

## where the arrival road leaves the trees: Hajurba waits here with his board
func roadside_chautari() -> void:
	var place := far_place("roadside_chautari", "Roadside_chautari", 0, 0, 2.62)
	model("tree_shade", "Tree", Vector3(0, 0, -1.5), 0.0, place); model("seat_ring", "Seat_round_the_tree", Vector3(0, 0, -1.5), 0.4, place, 0.8)
	model("baghchal", "Tiger_and_goats", Vector3(0, 0, 3.4), 0.0, place)
	seat("baghchal_seat", Vector3(0, 0.55, 2.35), PI, place, Vector3(1.0, 0.4, 0.45)); seat("baghchal_seat_2", Vector3(0, 0.55, 4.45), 0.0, place, Vector3(1.0, 0.4, 0.45))
	bench(place, -4.6, 1.0, 0.5); on(place, "flag_line_10m", "Flags", 1.0, -5.5, 0.1).position.y += 4.0

func high_places() -> void:
	var words: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/signs.json")).mani
	var mani := far_place("mani_wall", "Mani_wall", 0, 0, PI / 2); model("mani_wall", "Wall", Vector3.ZERO, 0.0, mani); bench(mani, 3.0, 6.4, PI)
	for side in 2:        # om mani padme hum, one syllable on each stone, in the old colours
		for i in 6:
			var text: Label3D = add(Label3D.new(), "Stone_%d_%d" % [side + 1, i + 1], mani); var turn := Basis(Vector3.UP, PI * side)
			text.text = words[i]; text.font_size = 160; text.pixel_size = 0.0042; text.outline_size = 0; text.double_sided = false; text.shaded = true; text.modulate = [Color(0.9, 0.88, 0.8), Color(0.35, 0.7, 0.4), Color(0.95, 0.75, 0.25), Color(0.4, 0.62, 0.95), Color(0.9, 0.35, 0.28), Color(0.72, 0.66, 0.9)][i]
			text.basis = turn * Basis(Vector3.RIGHT, -0.208); text.position = turn * Vector3(-4.05 + i * 1.62, 0.68, 0.95); text.visibility_range_end = 60.0
	var flags := far_place("prayer_flags", "Prayer_flags")
	for i in 8: on(flags, "flag_pole", "Pole_%d" % (i + 1), 7.5 * cos(i * TAU / 8.0 + 0.3), 6.5 * sin(i * TAU / 8.0 + 0.3), i * 1.3, 0.9 + 0.05 * (i % 4))
	for i in 3: on(flags, "flag_line_10m", "Line_%d" % (i + 1), -2.0 + i, -3.5 + 3.2 * i, 0.5 * i - 0.3).position.y += 4.0
	on(flags, "cairn", "Cairn", -4.0, 3.6, 0.0, 1.3); bench(flags, 5.0, 4.0, 1.2)
	var kites := far_place("kite_hill", "Kite_hill", 0, -3); bench(kites, -1.0, 0.0, PI / 2); lantern(102, "stone", ground(kites, -1.4, 2.4), 0.0, kites); on(kites, "flag_pole", "Pole", -3.0, -2.0)
	var fly := far_place("flying_hill", "Flying_hill"); bench(fly, 4.0, -3.0, PI / 2); on(fly, "flag_pole", "Pole", 7.4, 3.0); on(fly, "flag_pole", "Pole_2", 7.4, -6.0, 0.6); on(fly, "cairn", "Cairn", -4.0, 4.0)
	var pasture := far_place("pasture", "Pasture", -20, 10); on(pasture, "buffalo_shed", "Yak_shed", 0, 0, PI / 2); on(pasture, "haystack", "Haystack", -1.0, 5.0); on(pasture, "cairn", "Cairn", 8.0, -4.0); lantern(96, "stone", ground(pasture, 3.4, 2.6), 0.0, pasture); lantern(97, "stone", ground(pasture, -3.4, -17.6), 0.0, pasture)
	var top_ := far_place("pass", "The_pass")
	for i in 3: on(top_, "cairn", "Cairn_%d" % (i + 1), [-5.0, 4.6, 7.0][i], [-3.0, -4.6, 2.4][i], i * 2.0, [1.7, 1.2, 0.9][i]); on(top_, "flag_line_10m", "Line_%d" % (i + 1), -1.0 + i, -4.0 + 2.6 * i, 0.35 * i - 0.2).position.y += 4.0
	# he lies round the star in a hollow in the snow, near the edge: from the bench behind it you see both of them and the whole valley
	on(top_, "stone_bench", "Bench", 4.0, 5.6, 0.741); seat("star_view", ground(top_, 4.0, 5.6) + Vector3(0, 0.6, 0), PI + 0.741, top_, Vector3(1.7, 0.4, 0.5))
	var nest := group("Hollow", ground(top_, 5.06, 7.2), 0.0, top_); model("snow_hollow", "Snow", Vector3.ZERO, 0.0, nest, 0.55)
	shown(model("star_core", "Lonely_star", Vector3(0, 0.0, 0), 0.0, nest, 0.1), {"flag": "!he_came"}); lamp(107, Vector3(0, 0.95, 0), nest, 14.0, 0.7)
	thing("star_cat", "", Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 1.6), nest); shown(model("old_blanket", "Old_blanket", Vector3(0.05, 0, 0.04), PI + 0.741, nest, 0.4), {"flag": "star_found"})
	lantern(98, "stone", ground(top_, 6.2, -1.0), 0.0, top_); lantern(99, "stone", ground(top_, -6.5, 1.0), 0.0, top_)
	var star := far_place("crater", "Crater", -1, -1); model("star_shell", "Shell_of_the_star", Vector3.ZERO, 0.6, star, 2.0); thing("star_shell", "", Vector3(0, 1.6, 0), Vector3(5.2, 3.6, 5.2), star)
	lantern(94, "stone", ground(star, 7.4, 4.0), 0.0, star); lantern(95, "stone", ground(star, -7.0, -3.0), 0.0, star); bench(star, -5.4, 6.0, 2.5)
	var yak := far_place("yak_hut", "Yak_hut"); smoke(on(yak, "hut_yak", "Hut", -1.0, -5.4, 0.0).position + Vector3(1.6, 3.9, -0.8), yak)
	for i in 4: on(yak, "yard_wall", "Pen_%d" % (i + 1), [6.0, 8.0, 6.0, 4.0][i], [-5.6, -3.6, -1.6, -3.6][i], [0.0, PI / 2, PI, -PI / 2][i], 0.98)
	on(yak, "woodpile", "Firewood", -5.0, -3.4, PI / 2); on(yak, "flag_pole", "Pole", -7.0, 3.0); on(yak, "haystack", "Haystack", 6.0, -3.6, 0.0, 0.7); bench(yak, -3.4, 4.4, 0.0); lantern(42, "stone", ground(yak, 1.6, -1.4), 0.0, yak); lantern(43, "post", ground(yak, -3.4, -2.2), 0.0, yak)

func forest_places() -> void:
	var honey := far_place("honey_hut", "Honey_hut"); smoke(on(honey, "hut_honey", "Hut", 3.0, -4.4, -0.5).position + Vector3(1.0, 4.2, -1.0), honey)
	on(honey, "beehives", "Beehives", 6.4, 3.0, -PI / 2); on(honey, "doko", "Doko", -0.4, -2.6); on(honey, "pots", "Honey_pots", 4.6, -1.0); on(honey, "woodpile", "Firewood", -2.4, -5.6); lantern(40, "stone", ground(honey, -1.6, 1.8), 0.0, honey); lantern(41, "post", ground(honey, 0.4, -1.2), 0.0, honey)
	var cliff := far_place("cliffs", "Honey_cliffs"); model("cliff_combs", "Honeycombs", Vector3(0, -4.0, 0), 0.0, cliff, 2.4); model("cliff_way", "Way_to_the_ledge", Vector3.ZERO, 0.0, cliff); lantern(90, "stone", ground(cliff, 5.6, -1.0), 0.0, cliff); lantern(91, "stone", ground(cliff, -8.0, 0.0), 0.0, cliff)
	var wood := far_place("woodcutter", "Woodcutter"); on(wood, "hut_wood", "Hut", -1.0, -4.0); on(wood, "woodpile", "Stack", 4.4, -3.4); on(wood, "woodpile", "Stack_2", 6.6, -0.6, -PI / 2); on(wood, "woodpile", "Stack_3", -6.0, -1.0, PI / 2)
	for i in 5: on(wood, "log", "Log_%d" % (i + 1), 1.5 + 0.9 * (i % 3), 2.0 + 0.8 * (i / 2), i * 1.1, 1.3)
	var ruin := far_place("old_fort", "Old_fort", 2.0); model("old_fort", "Walls", Vector3.ZERO, 0.0, ruin); bench(ruin, 2.8, 3.6, -PI / 2)
	var rock := far_place("great_boulder", "Great_boulder", 0.0, -7.0); model("great_boulder", "Boulder", Vector3.ZERO, 0.0, rock); lantern(86, "stone", ground(rock, 3.2, 5.6), 0.0, rock)
	var glade := far_place("firefly_glade", "Firefly_glade"); bench(glade, 0.0, -4.0, 0.0); lantern(87, "stone", ground(glade, 2.0, -3.6), 0.0, glade)
	var shrine := far_place("forest_shrine", "Forest_shrine", 1.0, -6.0); model("forest_shrine", "Shrine", Vector3.ZERO, 0.0, shrine); on(shrine, "tree_pipal", "Old_pipal", -6.4, 0.6, 1.0, 0.9); bench(shrine, 5.0, 4.6, -1.2)
	var cane := far_place("bamboo", "Bamboo_forest", 6.0); bench(cane, -2.0, 0.0, PI / 2); lantern(82, "stone", ground(cane, 0.6, -2.0), 0.0, cane); lantern(83, "stone", ground(cane, -14.0, -2.0), 0.0, cane)
	var cave := far_place("cave", "Cave", 2.0, -2.0, -0.55); model("cave", "Stones", Vector3.ZERO, 0.0, cave); lantern(92, "stone", ground(cave, 2.6, 2.6), 0.0, cave); lantern(93, "stone", ground(cave, 0.3, -2.4), 0.0, cave)
	var spring := far_place("hot_spring", "Hot_spring", -6.0, 22.0); model("hot_basin", "Basin", Vector3(0, 0.1, 0), 0.0, spring); bench(spring, 0.0, 3.6, PI)

## Small places along the roads, so that nobody rides long past nothing: a farm, goats, a garden, a tree to rest under. data/roadside.json says what stands where;
## +z looks at the road. tools/nature.py leaves the trees out there, tools/people_scene.py brings the animals and scripts/people/people.gd the people.
const FARMS := ["n2", "n6", "high2", "n5", "n9", "low3", "n1"]
func roadside() -> void:
	var random := RandomNumberGenerator.new(); random.seed = 5; var nth := {}
	for spot: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/roadside.json")):
		var kind: String = spot.kind; var n: int = nth.get(kind, 0); nth[kind] = n + 1
		var place := group("%s_by_the_road_%d" % [kind.capitalize(), n + 1], Ground.on(spot.x, spot.z), deg_to_rad(spot.turn))
		var put := func(file: String, x: float, z: float, yaw := 0.0, size := 1.0) -> Node3D: return on(place, file, file.capitalize().replace(" ", "_"), x, z, yaw + random.randf_range(-0.08, 0.08), size * random.randf_range(0.95, 1.05))
		var beds := func(x: float, z: float, wide: int, deep: int) -> void:        # one kind of vegetable in each row
			for j in deep:
				var crop: String = ["mustard", "tomato", "marigold", "potato", "radish", "pumpkin"][(n * 2 + j) % 6]
				for i in wide: on(place, "square_soil", "Soil", x + i * 1.05, z - j * 1.05); on(place, "square_" + crop, crop.capitalize(), x + i * 1.05, z - j * 1.05, (i * 5 + j) % 4 * PI / 2)
			var middle := place.transform * Vector3(x + (wide - 1) * 0.525, 0, z - (deep - 1) * 0.525); clear.append("[%.2f, %.2f, %.3f, %.2f, %.2f]" % [middle.x, middle.z, place.rotation.y, wide * 0.53, deep * 0.53])
		var light := func(x: float, z: float) -> void: lantern(0, "stone", ground(place, x, z), 0.0, place)
		match kind:
			"farm":
				var floor_ := -INF; for corner: Vector2 in [Vector2(-4, -5), Vector2(4, -5), Vector2(-4, 1), Vector2(4, 1)]: floor_ = maxf(floor_, ground(place, corner.x, corner.y).y)
				var house := Vector3(0, floor_, -2.5); var s := 1.0 if n % 2 else -1.0
				model("home_" + FARMS[n % FARMS.size()], "House", house, 0.0, place); model("care_" + FARMS[n % FARMS.size()], "Flowers", house, 0.0, place); smoke(house + Vector3(1.6 * s, 6.6 if FARMS[n % FARMS.size()] in ["n1", "n2", "n5"] else 4.6, -0.3), place)
				model("lantern_hanging", "Lantern_at_the_door", house + Vector3(-1.05, 2.36, 3.7), 0.0, place, 1.2); lamp(0, house + Vector3(-1.05, 1.98, 3.7), place, 6.0)
				for x: float in [-7.9, -3.7, 3.7, 7.9]: put.call("yard_wall", x, 6.3)
				put.call("haystack", -7.0 * s, -1.0, n); put.call("banana", -6.6 * s, -5.6); put.call("woodpile", -5.9 * s, 1.4, PI / 2 * -s); put.call("tulsi", -2.4 * s, 4.7); put.call("pots", 2.0 * s, 4.2, n); put.call("doko", -3.4 * s, 4.4)
				beds.call(6.3 if s > 0.0 else -7.4, 3.4, 2, 6); put.call("laundry", 4.9 * s, 4.7, 0.2 * s).add_to_group("out_by_day", true)
			"goats":
				put.call("goat_pen", 0.0, -0.9); put.call("haystack", 4.0, -1.8, n, 0.8); put.call("doko", -3.2, 1.4); put.call("rock_2", -4.3, -2.6, n)
				for z: float in [-1.2, 1.4]: put.call("fence_panel", 5.0, z + 1.2, PI / 2); put.call("fence_panel", -5.0, z, PI / 2)
			"buffalo":
				put.call("buffalo_shed", 0.0, -1.6); put.call("haystack", 4.0, -2.2, n); put.call("haystack", 5.2, 0.6, n + 2, 0.75); put.call("yard_wall", -4.5, 3.6); put.call("yard_wall", 4.5, 3.6); put.call("banana", -4.4, -2.4)
			"garden":
				beds.call(-2.6, 1.6, 6, 4); put.call("scarecrow", 0.55, -2.4, 0.3); put.call("doko", 3.7, 1.8); put.call("pots", -3.8, 2.0)
				for x: float in [-2.6, 0.0, 2.6]: put.call("fence_panel", x, -3.2)
				for z: float in [-1.9, 0.7]: put.call("fence_panel", -4.4, z, PI / 2); put.call("fence_panel", 4.4, z, PI / 2)
			"orchard":
				for at: Vector2 in [Vector2(-4.8, -3.2), Vector2(-1.4, -3.8), Vector2(2.0, -3.1), Vector2(5.0, -3.6), Vector2(-3.2, 0.2), Vector2(0.4, -0.3), Vector2(4.0, 0.4)]: put.call("tree_orange", at.x, at.y, at.x * 2.0)
				put.call("yard_wall", -4.9, 4.5); put.call("yard_wall", -0.7, 4.5); put.call("doko", 3.0, 3.6); put.call("pile_orange", 3.8, 3.4, 0.0, 1.6); put.call("pile_orange", 3.5, 4.1, 1.0, 1.6)
			"rest":
				if n % 2: model("chautari", "Platform", Vector3(0, ground(place, 0, -1.6).y, -1.6), 0.0, place); model("tree_pipal", "Tree", Vector3(0, ground(place, 0, -1.6).y + 0.8, -1.6), n, place, 0.85); seat("chautari_seat_%d" % (n + 3), Vector3(1.7, ground(place, 1.7, 0.3).y + 0.6, 0.3), PI, place, Vector3(1.2, 0.5, 0.9))
				else: put.call("tree_shade", 0.0, -2.2, n); on(place, "seat_ring", "Seat_round_the_tree", 0.0, -2.2, 0.3, 0.8)
				bench(place, -3.9, 1.8, 0.4); put.call("rock_2", 4.2, -0.6, n); light.call(3.2, 2.4)
			"shrine":
				match n % 3:
					0: on(place, "forest_shrine", "Shrine", 0.0, -0.8); put.call("marigolds", -1.6, 1.9); put.call("marigolds", 1.6, 1.9)
					1: on(place, "mani_wall", "Prayer_stones", 0.0, -1.2, 0.0, 0.62); put.call("cairn", 4.2, 0.4)
					2: put.call("cairn", -1.6, -0.6, 0.0, 1.4); put.call("cairn", 0.9, -1.4, 2.0); on(place, "flag_line_10m", "Flags", 0.0, -2.2, 0.15).position.y += 4.0
				for x: float in [-4.6, 4.6]: put.call("flag_pole", x, -2.2, x)
				light.call(-3.4, 1.4)
			"hives":
				put.call("beehives", -1.6, -1.2); put.call("beehives", 2.0, -1.7, 0.25); put.call("doko", 3.4, 0.4)
				for at: Vector2 in [Vector2(-3.4, -0.2), Vector2(-2.9, 0.9), Vector2(-0.2, 0.4), Vector2(0.6, 1.1), Vector2(2.4, 0.5)]: put.call("marigolds", at.x, at.y, at.x, 1.15)
				for x: float in [-2.6, 0.0, 2.6]: put.call("fence_panel", x, -2.8)
			"wood":
				on(place, "tool_shed", "Shed", -1.8, -1.8); put.call("woodpile", 1.9, -2.2); put.call("woodpile", 3.4, 0.2, -PI / 2); put.call("woodpile", -4.1, 0.0, PI / 2)
				for i in 6: put.call("log", 0.2 + 0.85 * (i % 3), 0.8 + 0.7 * (i / 3), i * 1.1, 1.3)
			"harvest":
				put.call("maize_rack", -2.3, -1.6, 0.1); put.call("haystack", 2.6, -1.8, n); put.call("pots", -3.6, 0.6); put.call("doko", 0.3, -0.9); put.call("doko", 2.8, 1.2, 1.0)
				put.call("mat_grain", -1.2, 1.2, 0.2).add_to_group("out_by_day", true); put.call("mat_chilli", 1.3, 1.3, -0.15).add_to_group("out_by_day", true)
				for i in 3: put.call("pile_pumpkin", 3.5 - 0.3 * i, -0.2 + 0.45 * i, i, 1.7)

func south_places() -> void:
	var swing := far_place("swing_tree", "Swing", 1.5, -1.0); model("swing", "Ping", Vector3.ZERO, PI / 2, swing); on(swing, "tree_shade", "Tree", -5.5, -10.0, 0.7); lantern(103, "stone", ground(swing, 3.6, -3.4), 0.0, swing); bench(swing, -4.0, 3.0, PI / 2)
	seat("swing_seat", Vector3(0, 0.75, 0), -PI / 2, swing, Vector3(0.7, 0.6, 1.0))
	var old := far_place("old_bus", "Old_bus", 0, 0, 0.6); model("old_bus", "Bus", Vector3.ZERO, 0.0, old)
	var stop := far_place("landslide", "Bus_stop", -14.0, -16.0); stop.rotation.y = atan2(world.places.landslide[0] - 12.0 - stop.position.x, 8.0); model("bus_stop", "Stop", Vector3.ZERO, 0.0, stop)
	var beach := far_place("fishing_beach", "Fishing_beach", 11, -5); bench(beach, -7.6, 1.3, -PI / 2); on(beach, "stone_bench", "Bench_of_Gopal", -8.2, -1.1, -PI / 2)        # he sits there himself: no seat for you
	on(beach, "doko", "Basket", -7.7, 0.2); on(beach, "log", "Log", -5.2, 0.6, 0.5, 1.8); lantern(78, "stone", ground(beach, -4.9, -2.4), 0.0, beach)
	var top_ := ground(beach, -3.5, 2.5) + Vector3(0, 0.25, 0); on(beach, "flat_stone", "Flat_stone", -3.5, 2.5, 0.7)
	var passenger := thing("passenger_stone", "", top_, Vector3(1.0, 0.5, 1.0), beach); var laid := group("Fish", Vector3.ZERO, 0.7, passenger); shown(laid, {"flag": "fish_on_stone"})
	model("fish_asala", "Asala", Vector3.ZERO, 0.0, laid).transform = Transform3D(Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT).scaled(Vector3.ONE * 0.32), Vector3(0, 0.018, 0.16))
	var otters := far_place("otter_beach", "Otter_beach", 14, 8); bench(otters, 0.0, 0.0, -PI / 2); lantern(79, "stone", ground(otters, 0.4, -2.2), 0.0, otters)
	var walnut := far_place("walnut_tree", "Walnut_tree"); model("tree_walnut", "Walnut", Vector3.ZERO, 0.0, walnut); bench(walnut, 0.6, 3.4, 0.0)
	var herbs := far_place("herb_meadow", "Herb_meadow"); on(herbs, "mat_grain", "Drying_herbs", -2.0, 1.0, 0.4).add_to_group("out_by_day", true); on(herbs, "doko", "Doko", 0.0, 1.8); on(herbs, "marigolds", "Marigolds", 3.4, -2.0); bench(herbs, 2.0, -3.0, 0.2)
	var view := far_place("rhododendrons", "Rhododendrons", 6.0, 14.0); bench(view, 0, 0, PI)
	var monkeys := far_place("monkey_grove", "Monkey_grove", 16.0, 20.0); on(monkeys, "banana", "Banana", -3.0, -2.0); on(monkeys, "banana", "Banana_2", 3.4, -2.6, 2.0); on(monkeys, "rock_2", "Stone", 0.0, -3.0, 0.0, 1.8); bench(monkeys, 0.6, 1.4, 0.0)

func gardens() -> void:
	var oranges := far_place("orange_orchard", "Orange_orchard"); var n := 0
	for i in 6:
		for j in 7:
			var at := ground(oranges, -15.0 + 5.4 * i, -14.0 + 4.7 * j)
			if way_from(oranges.transform * at) < 2.4 or (i * 3 + j) % 11 == 5: continue
			n += 1; on(oranges, "tree_orange", "Tree_%d" % n, at.x, at.z, n * 1.7, 0.9 + 0.06 * (n % 5))
	on(oranges, "doko", "Doko", 1.0, -1.0); on(oranges, "pile_orange", "Oranges", 1.8, -0.4, 0.0, 1.6); on(oranges, "pile_orange", "Oranges_2", 1.4, 0.6, 1.0, 1.6)
	var tea_garden := far_place("tea_garden", "Tea_garden"); var spots := {}
	for i in 13:        # rows along the slope, with a gap for the path
		for j in 11:
			var p := ground(tea_garden, -17.0 + 2.7 * i, -22.0 + 4.25 * j); var q := tea_garden.transform * p
			if way_from(q) < 2.0: continue
			var lift := Ground.height(q.x, q.z + 2.0) - Ground.height(q.x, q.z - 2.0); var key := "Rows_%d_%d" % [i / 5 + 1, j / 4 + 1]
			if key not in spots: spots[key] = [] as Array[Transform3D]
			spots[key].append(Transform3D(Basis(Vector3.UP, PI / 2) * Basis(Vector3.BACK, -atan2(lift, 4.0)), p))
	for key: String in spots: many("tea_row", key, spots[key], tea_garden)
	on(tea_garden, "doko", "Basket", 6.0, -3.4); on(tea_garden, "doko", "Basket_2", 7.0, 2.6)
	var hay := far_place("haystacks", "Haystacks", -12, -20)
	for i in 5: on(hay, "haystack", "Haystack_%d" % (i + 1), [0.0, 3.6, -3.4, 1.0, 5.6][i], [0.0, 1.4, 2.4, 5.0, 5.6][i], i * 1.3, [1.0, 0.85, 1.1, 0.9, 1.05][i])
	var rice := far_place("terraces", "Rice_terraces", 12, 20); on(rice, "haystack", "Haystack", 0, 0); on(rice, "haystack", "Haystack_2", 1.5, 4.0, 1.0, 0.8); bench(rice, 2.0, -3.0, PI / 2)
	lantern(80, "stone", ground(rice, 2.0, -5.4), 0.0, rice); lantern(81, "stone", ground(rice, -24.0, -26.0), 0.0, rice); lantern(101, "stone", ground(rice, -10.0, -14.0), 0.0, rice)

func lake() -> void:
	var water: float = world.lake[1]; var place := group("Lake", Vector3(647.0, water + 0.48, 100.0))
	model("jetty", "Jetty", Vector3.ZERO, 0.0, place); model("boat", "Boat", Vector3(8.4, -0.62, 2.0), 0.25, place)
	seat("jetty_seat", Vector3(10.3, 0.2, 0.0), -PI / 2, place, Vector3(0.9, 0.4, 1.5))

## the old star machines, each beside its lantern and turned to where you come from: x, z, yaw. Their pictures are in data/stars.json
const MACHINES := {77: [312.5, 130.5, 1.73], 79: [45.9, 218.3, 2.37], 81: [-262.0, 326.0, 2.05], 83: [291.5, -188.5, 1.52], 85: [389.5, 622.6, 2.17], 87: [433.4, -62.6, 1.14], 89: [-568.7, -383.7, 0.54], 91: [-336.5, -639.6, -0.9], 93: [131.0, -627.6, -0.61], 95: [509.5, -804.2, 0.7], 97: [-195.0, -806.0, 0.15], 99: [-528.5, -816.0, 1.65]}
func star_machines() -> void:
	var all := group("Star_machines"); var plate := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(38.0)), Vector3(0, 1.02, 0))        # as in tools/village_stars.py
	for number: int in MACHINES:
		var at: Array = MACHINES[number]; var machine: StarMachine = add(load("res://scenes/star_machine.tscn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE), "Star_machine_%d" % number, all)
		machine.position = Ground.on(at[0], at[1]); machine.rotation.y = at[2]; machine.lamp = number
		if number == 91: machine.position.y = 299.14        # on the ledge, tools/village_far.py
		model("star_%d" % number, "Rings", Vector3.ZERO, 0.0, machine).transform = plate
		var aims := group("Aims", Vector3.ZERO, 0.0, machine); aims.transform = plate; var edges: Array = StarMachine.all.machines[str(number)].edges + [0.99]
		for i in edges.size():        # the inner ones stand a little higher, so the one you look at is hit first
			var aim := thing("machine_%d_ring_%d" % [number, i + 1], StarMachine.all.prompt, Vector3(0, 0.004 + 0.009 * (edges.size() - 1 - i) - 0.03, 0), Vector3.ONE, aims); var disc := CylinderShape3D.new(); disc.radius = edges[i] * 0.41; disc.height = 0.06; aim.get_node("Shape").shape = disc

## turned towards the nearest road or footpath
func facing(id: String) -> float:
	var at := Vector2(world.places[id][0], world.places[id][2]); var best := ways[0]
	for w in ways:
		if w.distance_squared_to(at) < best.distance_squared_to(at): best = w
	return atan2(best.x - at.x, best.y - at.y)

## The farm of Tara Ghar. The house stands at x 324.5 to 335.5, z 103.5 to 116.5 and looks west.
func farm() -> void:
	top = Node3D.new(); top.name = "Farm"
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/signs.json")).places
	var on_ := func(file: String, title: String, x: float, z: float, yaw := 0.0, parent: Node = null, size := 1.0) -> Node3D: return model(file, title, Ground.on(x, z), yaw, parent, size)
	# the gate at the end of the road, with the name of the house
	var gate: Node3D = on_.call("farm_gate", "Gate", 350.2, 135.3, 0.577)
	var plate: Label3D = add(Label3D.new(), "Nameplate", gate)
	plate.text = words.tara_ghar; plate.font_size = 96; plate.pixel_size = 0.0026; plate.outline_size = 0; plate.modulate = Color(0.95, 0.80, 0.42); plate.position = Vector3(0, 2.21, 0.14); plate.double_sided = false; plate.visibility_range_end = 45.0
	lantern(22, "post", Ground.on(347.4, 133.4), 2.2)
	var fence := group("Fence")
	_fence(fence, [Vector2(351.9, 134.2), Vector2(353.6, 128), Vector2(353.2, 116), Vector2(352.4, 104), Vector2(351, 97)], -1)
	_fence(fence, [Vector2(348.5, 136.4), Vector2(343.4, 140), Vector2(337.5, 145.5), Vector2(330.5, 148.5)], 2)
	# eight beds, two by four, south of the house
	var beds := group("Beds")
	for i in 8:
		var bed := thing("bed_%d" % (i + 1), "", Ground.on(328.4 if i % 2 == 0 else 333.6, 128.4 + 1.95 * (i / 2)), Vector3(4.2, 0.7, 1.24), beds, "res://scripts/village/bed.gd")
		for part: String in ["Weeds", "Bare", "Dug"]: model("bed_" + part.to_lower(), part, Vector3.ZERO, PI if i % 3 == 1 else 0.0, bed).visible = part != "Dug"
	var field := group("First_field")
	on_.call("scarecrow", "Scarecrow", 325.0, 131.4, -0.5, field); lamp(3, Ground.on(325.0, 131.4) + Vector3(-0.93, 1.17, 0.02).rotated(Vector3.UP, -0.5), field, 9.0, 1.8)
	lantern(23, "stone", Ground.on(331.0, 126.6), 0.0, field)
	model("seed_sack", "Sack", Vector3.ZERO, 0.6, thing("seed_sack", "Take seeds", Ground.on(325.3, 127.6), Vector3(0.7, 0.8, 0.7), field))
	var can: Interactable = thing("watering_can", "Take the watering can", Ground.on(324.4, 128.7), Vector3(0.8, 0.6, 0.6), field, "res://scripts/village/take.gd"); can.hide_itself = true
	model("watering_can", "Can", Vector3.ZERO, 2.4, can)
	on_.call("compost", "Compost", 339.6, 131.6, -PI / 2, field); on_.call("doko", "Doko", 338.4, 129.4, 0.0, field)
	# firewood by the south wall of the house
	var wood := group("Firewood")
	for i in 3: model("log", "Log", Vector3.ZERO, 0.0, thing("log_%d" % (i + 1), "Take a log", Ground.on(327.3 + 1.15 * i, 118.3 + 0.15 * (i % 2)), Vector3(0.95, 0.5, 0.5), wood, "res://scripts/village/take.gd")).rotation.y = 0.4 - 0.5 * i
	on_.call("woodpile", "Woodpile", 332.6, 117.8, 0.0, wood)
	# animals live to the east, near the road
	var animals := group("Animals")
	var cows: Node3D = on_.call("cowshed", "Cowshed", 344.6, 117.6, -PI / 2, animals)
	var rail := seat("cow_rail", Vector3(1.3, 0.95, 2.1), 0.0, cows, Vector3(2.4, 0.9, 0.5)); rail.prompt = "Lean on the rail"; rail.get_node("Eyes").position = Vector3(0, 0.45, 0.35)
	lantern(16, "post", Ground.on(341.6, 114.6), 0.6, animals)
	on_.call("goat_pen", "Goat_pen", 346.8, 109.2, -PI / 2, animals); lantern(15, "post", Ground.on(343.4, 107.4), 1.0, animals)
	on_.call("coop", "Chicken_coop", 338.9, 120.4, 0.0, animals); lantern(14, "stone", Ground.on(337.2, 121.7), 0.0, animals)
	on_.call("haystack", "Haystack", 349.8, 122.0, 0.0, animals); on_.call("haystack", "Haystack_2", 347.6, 124.0, 1.4, animals, 0.8)
	on_.call("beehives", "Beehives", 350.2, 101.6, -PI / 2, animals); lantern(20, "stone", Ground.on(348.6, 99.0), 0.0, animals)
	# water
	var pond: Array = world.pond; var water := group("Pond", Vector3(pond[0], pond[1], pond[2]))
	model("pond_edge", "Stones_and_reeds", Vector3.ZERO, 0.0, water)
	model("lotus", "Lotus", Vector3(-3.6, 0.02, -1.4), 0.4, water, 1.2); model("lotus", "Lotus_2", Vector3(1.4, 0.02, -3.3), 2.0, water); model("lotus", "Lotus_3", Vector3(-1.6, 0.02, 2.6), 4.0, water, 1.1)
	seat("pond_edge", Vector3(pond[3] + 0.1, 0.74, 0.0), PI / 2, water, Vector3(1.1, 0.4, 2.0))
	lantern(17, "stone", Ground.on(325.4, 143.4) - water.position, 0.0, water); lantern(76, "stone", Ground.on(308.0, 145.6) - water.position, 0.0, water); lantern(77, "stone", Ground.on(315.0, 133.2) - water.position, 0.0, water)
	on_.call("well", "Well", 312.4, 120.6, 0.3); lantern(13, "stone", Ground.on(314.2, 122.0), 0.0); on_.call("pots", "Water_pots", 313.6, 119.2, 0.5)
	# the west edge: tool shed, terrace wall, young orange trees
	on_.call("tool_shed", "Tool_shed", 307.4, 131.6, PI / 2); lantern(18, "post", Ground.on(309.4, 129.4), 2.0)
	var wall := group("Terrace_wall")
	for i in 4: on_.call("terrace_gap" if i == 1 else "yard_wall", "Wall_%d" % (i + 1), 304.2 + 0.15 * (i % 2), 135.8 + 4.0 * i, PI / 2, wall)
	lantern(21, "stone", Ground.on(305.6, 141.6), 0.0, wall)
	var orchard := group("Orchard")
	for i in 6: on_.call("tree_orange", "Orange_tree_%d" % (i + 1), 309.5 + 5.2 * (i % 3) + 0.6 * (i / 3), 149.6 + 4.6 * (i / 3), i * 1.1, orchard, 0.9 + 0.05 * (i % 3))
	lantern(19, "post", Ground.on(317.6, 148.0), 0.4, orchard)
	on_.call("paving_patch", "Stones_at_the_door", 321.6, 112.6, PI / 2); on_.call("paving_patch", "Stones_at_the_gate", 347.8, 131.4, 0.6)
	for spot: Array in [["banana", 338.6, 123.0], ["banana", 306.0, 127.4], ["rock_1", 341.6, 136.4], ["rock_2", 320.2, 149.0], ["rock_1", 311.0, 134.6], ["tulsi", 319.4, 108.8]]: on_.call(spot[0], (spot[0] as String).capitalize().replace(" ", "_"), spot[1], spot[2], spot[1])
	var lawn := thing("field", "", Vector3(317, Ground.height(317, 97), 97), Vector3(12, 0.5, 10), null, "res://scripts/village/field.gd"); lawn.get_node("Shape").position.y = -0.15
	mend_farm(); tihar_farm(); farm_work(); for_the_house()

## What the complete farm is worked with. The words and rules of all farm_ things are in scripts/farm.gd; what is seen follows its flags.
func farm_work() -> void:
	var crate := model("farm_crate", "Crate", Ground.on(349.9, 130.8), -0.927); var board := model("farm_board", "Wish_board", crate.position, -0.927); var at := ground(crate, 1.15, 0.0); board.position = crate.transform * at
	var trodden := crate.transform * Vector3(-0.1, 0, 0.37); clear.append("[%.2f, %.2f, -0.927, 1.8, 0.73]" % [trodden.x, trodden.z])        # here one stands, and the handcart too
	var bench := model("work_bench", "Work_bench", Ground.on(307.5, 123.6)); clear.append("[307.30, 124.90, 0.0, 2.6, 0.7]")        # room to stand in front of it
	for one: Array in [["crate", crate, Vector3.ZERO, Vector3(1.1, 0.8, 0.8), "", "crate_full"], ["board", board, Vector3(0, 0.95, 0), Vector3(0.9, 0.8, 0.4), "", "wish_waits"],
			["jars", bench, Vector3(0.55, 0.8, -0.25), Vector3(0.95, 0.7, 0.7), "has_jars", "full_jars"], ["needles", bench, Vector3(-0.5, 0.8, -0.24), Vector3(0.9, 0.7, 0.7), "has_needles", "full_needles"],
			["churn", bench, Vector3(-1.45, 0, 0.1), Vector3(0.84, 1.3, 0.9), "has_churn", "full_churn"], ["mat", bench, Vector3(2.05, 0.66, 0.18), Vector3(1.1, 0.8, 1.0), "has_mat", "full_mat"]]:
		var middle := Vector3(0, one[3].y / 2 - (0.3 if one[0] == "mat" else 0.0), 0); thing("farm_" + one[0], "", one[2] + middle, one[3], one[1])
		for full in 2: if one[4 + full]: var place: Vector3 = one[2] if one[0] != "board" else Vector3.ZERO; model("farm_" + one[0] + ("_full" if full else ""), "Model", Vector3.ZERO, 0.0, shown(group(one[4 + full], place, 0.0, one[1]), {"flag": one[4 + full]}))
	model("farm_channel", "Model", Vector3.ZERO, 0.0, shown(group("has_channel", Ground.on(312.4, 120.6)), {"flag": "has_channel"}))
	thing("farm_compost", "", Vector3(0, 0.45, 0), Vector3(2.1, 0.9, 1.7), top.get_node("First_field/Compost")); thing("farm_hay", "", Vector3(0, 1.0, 0), Vector3(2.6, 2.0, 2.6), top.get_node("Animals/Haystack")); thing("farm_hives", "", Vector3(0, 0.8, 0.1), Vector3(3.0, 1.6, 1.3), top.get_node("Animals/Beehives"))
	for i in 3: var tree: Node3D = top.get_node("Orchard/Orange_tree_%d" % (i + 1)); thing("farm_trees_%d" % (i + 1), "", tree.position + Vector3(0, 1.25, -0.75), Vector3(1.5, 1.7, 0.9), top.get_node("Orchard"))

## Mud for the walls and slates for the roof (scripts/house/home.gd)
func for_the_house() -> void:
	model("mud_bank", "Mud_bank", Ground.on(320.6, 134.9)); thing("home_mud", "", Ground.on(320.6, 134.8) + Vector3(0, 0.25, 0), Vector3(1.9, 0.6, 1.3)); clear.append("[320.60, 134.80, 0.0, 1.5, 1.0]"); clear.append("[321.00, 126.60, 0.0, 0.05, 0.05]")        # no bush between it and the front door
	var heap := model("slate_heap", "Slate_heap", Ground.on(335.95, 113.2), PI / 2); thing("home_slates", "", Vector3(0.1, 0.4, 0.15), Vector3(1.9, 0.9, 0.9), heap); clear.append("[336.50, 113.10, 0.0, 0.7, 1.1]")

## ---- what the story asks for in places far apart ----

## something small you pick up; only there while the flag is set
func find(id: String, file: String, at: Vector3, yaw: float, parent: Node, only: String, size := Vector3(0.6, 0.5, 0.6), big := 1.0) -> Interactable:
	var node := thing(id, "", at, size, parent, "res://scripts/village/take.gd"); node.rotation.y = yaw; node.only_while = only; node.get_node("Shape").position.y = size.y / 2
	model(file, "Model", Vector3.ZERO, 0.0, node, big)
	return node

## a clay lamp on a low stone that burns once its flag is set
func oil_lamp(id: String, at: Vector3, yaw: float, parent: Node, stone := true, light := true) -> void:
	var node := thing(id, "", at, Vector3(0.6, 0.6, 0.6), parent); node.rotation.y = yaw; node.get_node("Shape").position.y = 0.25; var y := 0.2 if stone else 0.0
	if stone: model("flat_stone", "Stone", Vector3.ZERO, 0.0, node)
	model("diya", "Clay", Vector3(0, y, 0), 0.0, node, 1.7); var lit := shown(group("Lit", Vector3(0, y, 0), 0.0, node), {"flag": id}); model("diya_flame", "Flame", Vector3.ZERO, 0.0, lit, 1.7)
	if light: lamp(0, Vector3(0, 0.3, 0.1), lit, 4.0, 0.9)

func tales() -> void:
	# flat stones over the ford at the end of the path to Gopal
	var ford := group("Stepping_stones"); var a := Vector2(-40.9, 576.6); var b := Vector2(-24.2, 572.4)
	for i in 11:
		var p: Vector2 = a.lerp(b, i / 10.0) + (b - a).normalized().orthogonal() * [0.0, 0.2, -0.12, 0.18, 0.02, -0.22, 0.1, -0.08, 0.2, -0.1, 0.0][i]
		model("ford_stone_%d" % (i % 2 + 1), "Stone_%d" % (i + 1), Vector3(p.x, Ground.height(p.x, p.y) + maxf(Ground.water_depth(p.x, p.y), 0.05) + 0.12, p.y), i * 1.9, ford)
	# a map in three pieces, coal, honey, school books
	var fort: Node3D = top.get_node("Old_fort"); find("map_piece_1", "map_scrap", ground(fort, 1.35, 1.28), 0.1, fort, "map_open")
	var rock: Node3D = top.get_node("Great_boulder"); find("map_piece_2", "map_scrap", ground(rock, 4.4, 2.6), 0.2, rock, "map_open")
	var glade: Node3D = top.get_node("Firefly_glade"); on(glade, "rock_1", "Stone", -2.4, -4.4, 0.6); find("map_piece_3", "map_scrap", ground(glade, -2.3, -3.7), 0.15, glade, "map_open")
	var pit: Node3D = top.get_node("Old_mine")
	for i in 5: var at: Vector2 = [Vector2(1.15, 4.7), Vector2(-1.25, 5.2), Vector2(1.3, 6.4), Vector2(-1.15, 6.9), Vector2(1.0, 7.8)][i]; find("coal_%d" % (i + 1), "coal_lump", ground(pit, at.x, at.y), i * 1.7, pit, "coal_open")
	var cliff: Node3D = top.get_node("Honey_cliffs")        # on the back wall of the two ledges, tools/village_far.py
	for i in 3: var at: Vector3 = [Vector3(-340.4, 299.14, -640.75), Vector3(-327.3, 296.65, -641.0), Vector3(-322.4, 296.65, -642.2)][i] + Vector3(0, 1.75, 0) - cliff.position; model("comb_lip", "Lip_%d" % (i + 1), at, 0.0, cliff); find("comb_%d" % (i + 1), "comb_wild", at, 0.0, cliff, "lal_ready", Vector3(0.8, 0.6, 0.5)).get_node("Shape").position.y = -0.2
	# each on the bench by the wall of a porch, and one at Maya's
	for i in 4: var house: Node3D = top.get_node(["Tea_shop", "Homes/Home_forge", "Homes/Home_hari", "Homes/Home_hajurba"][i]); find("book_%d" % (i + 1), "school_book", [Vector3(-2.2, 0.52, 1.15), Vector3(-1.38, 0.8, 2.95), Vector3(-1.65, 0.8, 3.05), Vector3(-1.92, 0.8, 3.15)][i], 0.3 - 0.2 * i, house, "books_open", Vector3(0.6, 0.4, 0.5), 1.15)
	# Holi: bowls of colour beside the pole, and afterwards a wall on which somebody was in the way
	var fest: Node3D = top.get_node("Festival_ground"); var bowls := shown(group("Colours", ground(fest, -1.7, -1.7), 0.8, fest), {"flag": "holi_day"}); model("colour_bowls", "Bowls", Vector3.ZERO, 0.0, bowls); thing("colour_bowl", "", Vector3(0, 0.5, 0), Vector3(1.3, 0.5, 0.7), bowls)
	var wall := group("White_wall", ground(fest, -5.8, -2.6), 1.15, fest); model("white_wall", "Wall", Vector3.ZERO, 0.0, wall); shown(model("holi_wall", "Colours_and_a_clean_cat", Vector3.ZERO, 0.0, wall), {"flag": "holi_done"})
	# three lamps for Pema, on the way home from the chautari
	var way := group("Lamps_for_Pema")
	for i in 3:
		var line: Array = world.paths[2 if i == 0 else 3]; var n: int = [12, 9, 27][i]; var here := Vector2(line[n][0], line[n][2]); var ahead := (Vector2(line[n + 1][0], line[n + 1][2]) - here).normalized(); var beside: Vector2 = here + ahead.orthogonal() * (1.35 if i != 0 else -1.35)
		oil_lamp("pema_lamp_%d" % (i + 1), Ground.on(beside.x, beside.y), atan2(here.x - beside.x, here.y - beside.y), way)
	tihar()

## how wide a home is, how deep, and its front: veranda, balcony, or a door that is not in the middle. As HOMES in tools/village_homes.py
const FRONTS := {"hajurba": [8.4, 5.2, 1], "hari": [7.4, 5.0, 0], "dolma": [8.6, 5.2, 1], "gopal": [7.8, 5.2, 0], "sarita": [8.6, 5.2, 2], "rajan": [6.8, 4.9, 2], "ram": [8.0, 5.2, 0], "anju": [7.4, 5.2, 0], "empty1": [7.6, 5.2, 0], "empty2": [7.0, 5.2, 1], "empty3": [8.0, 5.2, 0], "n1": [7.6, 5.2, 0], "n2": [8.4, 5.2, 0], "n3": [7.4, 5.2, 1], "low1": [7.2, 5.2, 1], "low2": [7.8, 5.2, 0], "low3": [7.4, 4.7, 0], "low4": [7.2, 5.0, 0], "high1": [7.2, 5.2, 0], "high2": [6.8, 4.6, 0], "high3": [7.6, 5.2, 0], "high4": [7.0, 5.2, 0], "n4": [8.2, 5.2, 2], "n5": [8.4, 5.2, 1], "n6": [7.0, 4.6, 0], "n7": [7.8, 5.2, 0], "n8": [8.0, 5.0, 0], "n9": [6.6, 4.6, 0], "forge": [6.4, 4.8, 0], "mill": [7.4, 5.0, 0], "school": [11.0, 5.6, 2]}

## Tihar: marigolds between the posts of every porch, oil lamps along its edge, a rangoli before the door. All of a home hangs on one hidden node and makes no light of its own.
func tihar() -> void:
	for id: String in FRONTS:
		var home: Node3D = top.get_node("Homes/Home_" + id); var w: float = FRONTS[id][0]; var d: float = FRONTS[id][1]; var balcony: bool = FRONTS[id][2] == 1
		var posts := 5 if w > 7.8 else 4; var line: Array[Vector3] = []; for i in posts: line.append(Vector3(lerpf(-w / 2 + 0.1, w / 2 - 0.1, i / (posts - 1.0)), 2.2, d / 2 + (1.42 if balcony else 1.76)))
		var lamps_: Array[Vector3] = [Vector3(-0.82, 0.22, d / 2 + 2.25), Vector3(0.82, 0.22, d / 2 + 2.25)]; for i in 12: var x := lerpf(-w / 2 - 0.4, w / 2 + 0.4, i / 11.0); if absf(x) > 1.2: lamps_.append(Vector3(x, 0.4, d / 2 + 1.84))
		dress(home, line, lamps_, Vector3(-0.14 * w if FRONTS[id][2] == 2 else 0.0, 0.41, d / 2 + 0.74))
	var rest: Node3D = top.get_node("Chautari"); var ring: Array[Vector3] = []; for i in 11: ring.append(Vector3(sin(i * TAU / 10), 0, cos(i * TAU / 10)) * 2.08 + Vector3(0, 0.8, 0))
	var lights: Array[Vector3] = []; for i in 20: lights.append(Vector3(sin(i * TAU / 20 + 0.1), 0, cos(i * TAU / 20 + 0.1)) * (2.7 if i % 2 else 1.85) + Vector3(0, 0.47 if i % 2 else 0.88, 0))
	dress(rest, ring, lights)
	var shop: Node3D = top.get_node("Tea_shop"); dress(shop, [Vector3(-4.2, 2.2, 1.9), Vector3(-1.4, 2.2, 1.9), Vector3(1.4, 2.2, 1.9), Vector3(4.2, 2.2, 1.9)], [Vector3(-3.9, 0.4, 1.62), Vector3(-3.3, 0.4, 1.62), Vector3(-1.2, 0.4, 1.62), Vector3(1.2, 0.4, 1.62), Vector3(3.9, 0.4, 1.62)], Vector3(0.0, 0.41, 0.6))

## strings between the points of a line, lamps on their spots, and a rangoli on the floor before the door
func dress(place: Node3D, line: Array[Vector3], lights: Array[Vector3], rangoli := Vector3.ZERO) -> void:
	var all := shown(group("Tihar", Vector3.ZERO, 0.0, place), {"flag": "tihar"}); var strings: Array[Transform3D] = []; var small: Array[Transform3D] = []
	for i in line.size() - 1: var along := line[i + 1] - line[i]; strings.append(Transform3D(Basis(Vector3.UP, atan2(-along.z, along.x)) * Basis.from_scale(Vector3(along.length() / 2, clampf(along.length() / 2, 0.6, 1.2), 1)), (line[i] + line[i + 1]) / 2))
	for at in lights: small.append(Transform3D(Basis(Vector3.UP, at.x * 7.0).scaled(Vector3.ONE * 1.6), at))
	many("garland_swag", "Marigolds", strings, all); many("diya_lit", "Oil_lamps", small, all)
	if rangoli: many("rangoli", "Rangoli", [Transform3D(Basis.from_scale(Vector3.ONE * 0.6), rangoli)], all)

## eight lamps on the steps and the path of Tara Ghar for the third evening, and its own marigolds. The house stands at x 324.5, y 80.91, z 116.5; its porch in tools/house_shell.py
func tihar_farm() -> void:
	var eight := shown(group("Eight_lamps"), {"flag": "tihar_night"}); var path: Array = world.paths[22]
	for i in 4: oil_lamp("diya_%d" % (i + 1), Vector3([321.76, 321.76, 322.5, 322.5][i], [81.08, 81.08, 81.43, 81.43][i], [109.08, 110.92, 108.55, 111.45][i]), -PI / 2, eight, false, i > 1)
	for i in 4:
		var n := path.size() - 1 - i / 2 * 2; var here := Vector2(path[n][0], path[n][2]); var ahead := (here - Vector2(path[n - 1][0], path[n - 1][2])).normalized(); var beside: Vector2 = here + ahead.orthogonal() * (1.25 if i % 2 else -1.25)
		oil_lamp("diya_%d" % (i + 5), Ground.on(beside.x, beside.y), atan2(here.x - beside.x, here.y - beside.y), eight, true, i % 3 == 0)
	var line: Array[Vector3] = []; for y: float in [1.0, 5.15, 7.85, 9.9, 12.0]: line.append(Vector3(322.52, 83.15, 116.5 - y)); if y == 1.0: line.append(Vector3(322.52, 83.1, 116.5 - 3.1))
	var lights: Array[Vector3] = []; for i in 13: var y := 0.9 + 0.93 * i; if y < 5.0 or y > 8.1: lights.append(Vector3(322.48, 81.43, 116.5 - y))
	dress(top, line, lights); var gate: Node3D = top.get_node("Gate"); dress(gate, [Vector3(-1.5, 2.0, 0.2), Vector3(0, 2.0, 0.2), Vector3(1.5, 2.0, 0.2)], [])

## ---- repairs: the pieces of data/jobs.json, broken before and whole after ----

## a model turned and sized: [model, where, turn in degrees, size]
func put(what: Array, title: String, parent: Node) -> Node3D:
	var node := model(what[0], title, what[1], 0.0, parent)
	if what.size() > 2: node.rotation_degrees = what[2]
	if what.size() > 3: node.scale = what[3] if what[3] is Vector3 else Vector3.ONE * what[3]
	return node

## One piece: what you aim at, and what stands there before and after, seen from it. On a wheel, before and after hang on the wheel.
func piece(job: int, n: int, at: Vector3, size: Vector3, parent: Node, before: Array, after: Array, turn := 0.0, on_what: Node = null) -> Interactable:
	var id := "job_%d_%d" % [job, n]; var node := thing(id, "", at, size, parent); node.rotation.y = turn
	for state: Array in [["Before", "!" + id, before], ["After", id, after]]:
		if state[2]: shown(put(state[2], state[0] if on_what == null else "%s_%d" % [state[0], n], on_what if on_what else node), {"flag": state[1]})
	return node

## how high you stand there: the top of what is solid, in the metres of a model
func deck(whole: Node3D, x: float) -> float:
	var top_ := -INF
	for shape: CollisionShape3D in whole.find_children("*", "CollisionShape3D", true, false):
		if shape.shape is not ConcavePolygonShape3D: continue
		var faces: PackedVector3Array = shape.shape.get_faces()
		for i in range(0, faces.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, 30, 0.01), Vector3.DOWN, faces[i], faces[i + 1], faces[i + 2])
			if hit and hit.y < 3.5: top_ = maxf(top_, hit.y)        # not the roof of the towers
	return top_

func mend_village() -> void:
	var place := group("Mending")
	# the stone stairs above the village
	loose_stones("job_59", place, world.paths[3], 14, 5)
	# the hanging bridge: wedges where its cables go into the ground, knots at the other end, planks between
	var big: Node3D = top.get_node("Bridges/Bridge"); var long: float = Vector3(world.bridges.bridge[0][0], 0, world.bridges.bridge[0][2]).distance_to(Vector3(world.bridges.bridge[1][0], 0, world.bridges.bridge[1][2]))
	for side in 2:
		var anchor := on(big, "anchor_post", "Anchor_%d" % (side + 1), -5.6, 1.95 if side else -1.95, -PI / 2)
		for s in 2: var x := 0.24 if s else -0.24; piece(60, side * 2 + s + 1, Vector3(x, 0.72, 0.14), Vector3(0.46, 0.8, 0.6), anchor, ["wedge", Vector3(x, -0.66, 0.62), Vector3(82, 40 + 70 * s, 0), 1.15], ["wedge", Vector3(-0.04 if s else 0.04, -0.12, 0.02), Vector3(0, 90, 0), 1.15])
	for i in 4:
		var x := long - (1.3 if i < 2 else 2.9); var side := 0.85 if i % 2 else -0.85; piece(61, i + 1, Vector3(x, deck(big, x) + 1.02, side), Vector3(0.6, 0.6, 0.5), big, ["rope_end", Vector3(0, 0.03, 0), Vector3.ZERO, 1.5], ["rope_knot", Vector3.ZERO, Vector3.ZERO, 1.15])
	for i in 5: var x := long - 5.0 - 1.5 * i; _plank(62, i + 1, big, x, 0.0, Vector3(1.0, 1.55, 1.0))
	var small: Node3D = top.get_node("Bridges/Small_Bridge")
	for i in 4: _plank(75, i + 1, small, 1.6 + 1.7 * i, 0.95 if i % 2 else -0.95, Vector3(1.1, 1.95, 1.0))
	# the mill: stones in the channel, paddles on the wheel, and two stones that have grown together
	var works: Node3D = top.get_node("Mill"); var wheel: Node3D = works.get_node("Wheel")
	for i in 4: var z := 3.0 + 1.5 * i; var side := 0.16 if i % 2 else -0.16; piece(63, i + 1, Vector3(side, 0.2, z), Vector3(0.9, 0.6, 0.8), works, ["cobble", Vector3(0, -0.22, 0), Vector3(0, i * 70, 0), 1.6], ["cobble", ground(works, 1.55, z) - Vector3(side, 0.26, z), Vector3(0, i * 110, 0), 1.6])
	for i in 3: var q: float = [0.0, PI / 4, -PI / 4][i]; piece(64, i + 1, Vector3(0, 1.55 + sin(q) * 1.4, 1.44), Vector3(0.9, 0.7, 0.5), works, ["paddle_broken", Vector3.ZERO, Vector3(0, 0, rad_to_deg(q))], ["paddle", Vector3.ZERO, Vector3(0, 0, rad_to_deg(q))], 0.0, wheel)
	var stones: Node3D = works.get_node("Millstones"); on(stones, "cobble", "Under_the_lever", -0.62, -0.62, 0.5, 1.15)
	piece(65, 1, Vector3(-0.72, 0.4, -0.72), Vector3(0.8, 0.7, 0.8), stones, ["lever", Vector3(-0.3, -0.38, -0.55), Vector3(0, 20, 0)], ["lever", Vector3(-0.3, 0.06, -0.3), Vector3(0, 135, 12)])
	piece(65, 2, Vector3(0, 0.36, 0), Vector3(1.0, 0.5, 1.0), stones, ["mill_runner", Vector3(0.2, -0.13, 0.1), Vector3(5, 30, -8)], ["mill_runner", Vector3(0, -0.13, 0), Vector3(0, 200, 0)])
	# the school: four benches, and four things in the yard
	var yard_: Node3D = top.get_node("School_yard"); var legs: Array[Transform3D] = []
	for i in 4:
		var at := Vector3(-1.3, 0, 8.3 + 1.35 * i); for s: float in [-0.5, 0.5]: legs.append(Transform3D(Basis.from_scale(Vector3(0.45, 1.15, 0.85)), at + Vector3(s, 0.16, 0)))
		piece(67, i + 1, at + Vector3(0, 0.34, 0), Vector3(1.6, 0.4, 0.5), yard_, ["board_broken", Vector3(0, 0.03, 0), Vector3(-90, 0, 0), Vector3(1.05, 1.4, 1.4)], ["board", Vector3(0, 0.03, 0), Vector3(-90, 0, 0), Vector3(1.05, 1.6, 1.4)])
	many("hewn_stone", "Legs_of_the_benches", legs, yard_)
	piece(68, 1, Vector3(3.2, 0.85, 9.4), Vector3(1.2, 1.7, 1.2), yard_, ["flag_folded", Vector3(0.05, -0.5, 0.32), Vector3(0, 8, 0)], ["school_flag", Vector3(0, -0.85, 0)])
	piece(68, 2, Vector3(5.4, 1.5, 6.0), Vector3(0.6, 1.0, 0.6), yard_, ["rope_end", Vector3(0, 0.27, 0), Vector3.ZERO, 0.45], ["bell_rope", Vector3(0, 0.27, 0)], -0.4)
	piece(68, 3, Vector3(1.9, 0.1, 11.4), Vector3(2.0, 0.4, 1.2), yard_, ["leaf_litter", Vector3(0, -0.1, 0)], ["swept_pile", Vector3(0.4, -0.1, 0.2)])
	var row: Array[Transform3D] = []; for x: float in [-1.2, -0.4, 0.4, 1.2]: row.append(Transform3D(Basis(Vector3.UP, 0.08 * x), Vector3(x, 0.14, 0)))
	for x: float in [-0.8, 0.8]: row.append(Transform3D(Basis(Vector3.UP, 0.1 * x), Vector3(x, 0.43, 0)))
	var low := group("Low_wall", Vector3(8.2, 0, 4.6), -PI / 2, yard_); many("hewn_stone", "Stones", row, low)
	piece(68, 4, Vector3(0, 0.43, 0), Vector3(0.8, 0.5, 0.6), low, ["hewn_stone", Vector3(0.2, -0.29, 0.75), Vector3(8, 35, 0)], ["hewn_stone", Vector3.ZERO, Vector3(0, 3, 0)])
	# wet leaves in three spouts
	var spouts: Node3D = top.get_node("Water_spout")
	for i in 3: var k := 1.2 if i == 1 else 1.0; piece(69, i + 1, Vector3(-1.9 + 1.9 * i, 1.32, 0.0), Vector3(0.6, 0.6, 0.6), spouts, ["leaf_plug", Vector3(0, -0.02, -0.62 + 0.6 * k), Vector3(0, i * 90, 0), 0.9 * k], ["spout_fall", Vector3(0, 0, -0.6), Vector3.ZERO, Vector3(k, 1.0, k)])
	# a bar and a pipal, side by side, for those who did not come back
	var rest: Node3D = top.get_node("Chautari")
	for i in 2: piece(70, i + 1, ground(rest, 6.4, 2.45 + 1.15 * i) + Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.9), rest, ["planting_hole", Vector3(0, -0.45, 0), Vector3(0, 90, 0)], ["sapling_pipal" if i else "sapling_bar", Vector3(0, -0.45, 0), Vector3(0, 90, 0)])
	# where the bus stops, beside the road above the market
	var stop := group("Bus_stop_of_the_village", Ground.on(-89.6, 127.0), -PI / 2); model("bus_stop_frame", "Frame", Vector3.ZERO, 0.0, stop); lantern(72, "post", ground(stop, -2.9, 0.5), 0.4, stop); seat("bus_seat", Vector3(0.0, 0.66, -0.44), PI, stop, Vector3(2.6, 0.4, 0.5))
	for i in 4: var t := (i + 0.5) / 4.0; piece(72, i + 1, Vector3(0, lerpf(2.08, 2.60, t), lerpf(1.2, -1.1, t)), Vector3(3.4, 0.36, 0.56), stop, ["board_broken", Vector3(0.9 - 0.6 * i, 0.03, 0), Vector3(-77, 0, 0), Vector3(1.6, 1.8, 1.0)], ["board", Vector3(0, 0.03, 0), Vector3(-77, 0, 0), Vector3(2.75, 3.15, 1.2)])
	# garlands from the pole of the spring feast to four posts
	var fest: Node3D = top.get_node("Festival_ground")
	for i in 4:
		var foot := ground(fest, 3.0 if i % 2 else -3.0, 2.2 if i > 1 else -2.4); model("feast_post", "Post_%d" % (i + 1), foot, i * 1.3, fest); var from := Vector3(0, 3.5, 0) - foot - Vector3(0, 1.3, 0); var to := Vector3(0, 1.24, 0) - from; var away := Vector2(to.x, to.z).length()
		piece(74, i + 1, foot + Vector3(0, 1.3, 0), Vector3(0.7, 1.6, 0.7), fest, ["garland_heap", ground(fest, foot.x * 0.84, foot.z * 0.84) - foot - Vector3(0, 1.3, 0)], ["garland_line", from, Vector3(0, rad_to_deg(atan2(to.x, to.z)), 0), Vector3(1.0, -to.y, away / 3.6)])
	# rice: eight bunches along two strings in a flooded field, while everybody plants; they stand there until the rain is over
	var at_ := Ground.on(-236.1, 343.2); var field := shown(group("Rice_planting", at_, PI / 2), {"flag": "rice_days"}); var planted := shown(group("Rice_planted", at_, PI / 2), {"flag": "season:monsoon"}); clear.append("[-236.10, 340.40, 0.0, 1.5, 3.2]")
	for i in 2: put(["rice_line", Vector3(0, 0, -0.42 if i else 0.42)], "String_%d" % (i + 1), field)
	put(["rice_bundle", Vector3(-0.6, 0, 0)], "Bundle", field)
	for i in 8: var spot := Vector3(0.7 + 1.4 * (i % 4), 0, -0.66 if i > 3 else 0.66); piece(101, i + 1, spot + Vector3(0, 0.16, 0), Vector3(1.2, 0.4, 0.8), field, [], ["rice_tuft", spot, Vector3(0, i * 50, 0), 1.2], 0.0, planted)

## one plank across a bridge, lying on the slope of its deck
func _plank(job: int, n: int, bridge: Node3D, x: float, z: float, size: Vector3) -> void:
	var board := piece(job, n, Vector3(x, deck(bridge, x) + 0.012, z), Vector3(0.5, 0.36, 1.5), bridge, ["board_gap", Vector3.ZERO, Vector3(-90, 90, 0), size], ["board", Vector3(0, 0.012, 0), Vector3(-90, 90, 0), size])
	board.rotation.z = atan((deck(bridge, x + 0.4) - deck(bridge, x - 0.4)) / 0.8)

func mend_farm() -> void:
	var animals := top.get_node("Animals")
	var well: Node3D = top.get_node("Well")
	for i in 3: var at := [Vector3(-0.62, 1.55, 0.14), Vector3(0.62, 1.55, 0.14), Vector3(0, 1.98, 0.14)][i] as Vector3; var turn := Vector3(0, 0, [52, -52, 0][i]); piece(13, i + 1, at, Vector3(0.9 if i < 2 else 1.3, 0.8 if i < 2 else 0.36, 0.5), well, ["board_broken", Vector3.ZERO, turn, Vector3(0.72 if i < 2 else 1.3, 0.8, 1)], ["board", Vector3.ZERO, turn, Vector3(0.72 if i < 2 else 1.3, 0.8, 1.4)])
	var coop: Node3D = animals.get_node("Chicken_coop")
	for i in 3: piece(14, i + 1, Vector3(1.0, 0.84 + 0.36 * i, 0), Vector3(0.4, 0.36, 1.5), coop, ["board_gap", Vector3.ZERO, Vector3(0, 90, 0), Vector3(0.95, 1.3, 1)], ["board", Vector3(0.01, 0, 0), Vector3(0, 90, 0), Vector3(0.95, 1.3, 1)])
	var pen: Node3D = animals.get_node("Goat_pen")
	for i in 3: var a := 0.32 + 0.235 * ([2.5, 6.5, 21.5][i] as float); piece(15, i + 1, Vector3(sin(a) * 2.58, 0.62, cos(a) * 2.58), Vector3(1.4, 0.9, 0.4), pen, ["board_broken", Vector3(0.1, -0.56, 0.42), Vector3(-90, 12, 0)], ["board", Vector3(0, 0.05, 0.03), Vector3(0, 0, 2 - 2 * i)], a)
	var cows: Node3D = animals.get_node("Cowshed")
	for i in 4: piece(16, i + 1, Vector3([-1.6, -0.52, 0.56, 1.6][i], 0.18, 0.5 + 0.12 * (i % 2)), Vector3(1.04, 0.36, 1.0), cows, ["mud_patch", Vector3(0, -0.1, 0), Vector3(0, i * 80, 0)], ["straw_bed", Vector3(0, -0.1, 0), Vector3(0, i * 95, 0)])
	var water: Node3D = top.get_node("Pond")
	for i in 4: var a := 0.30 + 0.21 * i; piece(17, i + 1, Vector3(cos(a) * world.pond[3] * 0.88, 0.7, sin(a) * world.pond[4] * 0.88), Vector3(1.0, 1.6, 1.0), water, ["reed_clump", Vector3(0, -0.7, 0), Vector3(0, i * 100, 0), 0.95 + 0.06 * i], ["reed_bundle", Vector3(cos(a) * 1.35, -0.38, sin(a) * 1.35), Vector3(0, i * 25, 0)])
	var shed: Node3D = top.get_node("Tool_shed")
	for i in 3: piece(18, i + 1, Vector3(1.45, 1.2 + 0.1 * (i % 2), -0.68 + 0.68 * i), Vector3(0.4, 0.8, 0.62), shed, ["board_gap", Vector3.ZERO, Vector3(0, 90, 90), Vector3(0.42, 1.8, 1)], ["slate", Vector3(0.03, -0.35, 0), Vector3(0, 90, 0)])
	var orchard: Node3D = top.get_node("Orchard"); var spots: Array[Vector2] = [Vector2(312.1, 150.0), Vector2(317.4, 151.0), Vector2(322.6, 150.4)]
	for i in 3: piece(19, i + 1, Ground.on(spots[i].x, spots[i].y) + Vector3(0, 0.5, 0), Vector3(0.9, 1.0, 0.9), orchard, ["planting_hole", Vector3(0, -0.5, 0), Vector3(0, i * 60, 0)], ["sapling_orange", Vector3(0, -0.5, 0), Vector3(0, i * 60, 0), 1.0 + 0.1 * i]); clear.append("[%.2f, %.2f, 0.0, 0.7, 0.7]" % [spots[i].x, spots[i].y])
	var hives: Node3D = animals.get_node("Beehives")
	for i in 2: var at := ground(hives, 2.35 if i else -2.35, 0.1); piece(20, i + 1, at + Vector3(0, 0.6, 0), Vector3(1.0, 1.2, 1.1), hives, ["hive", Vector3(0.5 if i else -0.5, -0.32, 0.1), Vector3(0, 14 - 40 * i, -82 if i else 82)], ["hive", Vector3(0, -0.6, 0)])
	var wall := group("Stones_of_the_wall"); wall.transform = place_of(top.get_node("Terrace_wall/Wall_2"))
	for i in 6:
		var spot := Vector3(-0.8 + 0.8 * (i % 3), 0.38 if i < 3 else 0.69, 0); var stone := thing("job_21_%d" % (i + 1), "", spot, Vector3(0.8, 0.5, 0.7), wall, "res://scripts/village/path_stone.gd"); stone.set_meta("place", spot)
		stone.aside = Vector3(0.3 * (i % 3 - 1) - 0.12, 0.14 - spot.y, 0.72 + 0.5 * (i / 3)); stone.tilt = Vector3(0.12, 0.7 + 1.1 * i, 0.1); model("hewn_stone", "Stone", Vector3.ZERO, 0.0, stone).scale = Vector3(1.0, 1.05, 1.08)
	var gate: Node3D = top.get_node("Gate")
	for i in 3:
		var right := i == 2; var yaw := PI - 1.85 if right else 1.15; var leaf := Basis(Vector3.UP, yaw); var at := Vector3(1.18 if right else -1.18, 0, 0) + leaf * Vector3(0.12, 0.47 if i == 1 else 1.42, -0.06 if right else 0.10)
		piece(22, i + 1, at, Vector3(0.6, 0.5, 0.5), gate, ["pin_rusty", Vector3.ZERO, Vector3(180 if right else 0, 0, 0)], ["pin", Vector3.ZERO, Vector3(180 if right else 0, 0, 0)], yaw)

## panels of 2.4 m along a line; the panel with the number `broken` has fallen over
func _fence(parent: Node, line: Array, broken: int) -> void:
	var left := 1.2; var n := 0
	for i in line.size() - 1:
		var a: Vector2 = line[i]; var d: Vector2 = line[i + 1] - a; var long := d.length(); d /= long
		while left <= long:
			var p := a + d * left; var h0 := Ground.height(p.x - d.x * 1.2, p.y - d.y * 1.2); var h1 := Ground.height(p.x + d.x * 1.2, p.y + d.y * 1.2)
			var node := model("fence_broken" if n == broken else "fence_panel", "Panel_%d" % (n + 1), Vector3(p.x, (h0 + h1) / 2.0, p.y), atan2(-d.y, d.x), parent)
			node.rotation.z = atan2(h1 - h0, 2.4); left += 2.4; n += 1
		left -= long
