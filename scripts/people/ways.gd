class_name Ways
## How people get about: every road, footpath and bridge of world.json joined into one net.

const JOIN := 9.0           ## metres: the end of a path is tied to every other way that passes this near
const DECK := 1.6           ## half the width of a bridge
static var decks: PackedVector3Array = _decks()          ## both ends of every bridge
static var rises: Array = Ground.world.rise.values()     ## how far the middle of each deck arches up, or hangs down
static var net: AStar3D = _build()
static var gate := net.get_closest_point(Vector3(-160.7, 74.85, 116.4))      ## in the wall between Hari and Dolma: shut until wall_open

static func _decks() -> PackedVector3Array:
	var ends := PackedVector3Array()
	for bridge: Array in Ground.world.bridges.values():
		for end: Array in bridge: ends.append(Vector3(end[0], end[1], end[2]))
	return ends

static func _build() -> AStar3D:
	var star := AStar3D.new()
	var world := Ground.world
	var lines: Array = world.roads.values() + world.paths
	for name: String in world.bridges:
		var ends: Array = world.bridges[name]
		var line := []
		for i in 13: line.append([lerpf(ends[0][0], ends[1][0], i / 12.0), lerpf(ends[0][1], ends[1][1], i / 12.0), lerpf(ends[0][2], ends[1][2], i / 12.0)])
		lines.append(line)
	var way_of := PackedInt32Array()
	var tips := []
	for n in lines.size():
		for i in lines[n].size():
			var p: Array = lines[n][i]
			var id := star.get_point_count()
			star.add_point(id, Vector3(p[0], height(p[0], p[2]), p[2]))
			way_of.append(n)
			if i > 0: star.connect_points(id - 1, id)
			if i == 0 or i == lines[n].size() - 1: tips.append(id)
	var lonely := {}
	for tip: int in tips:
		var best := {}; var near := [60.0, tip]
		for id in star.get_point_count():
			if way_of[id] == way_of[tip]: continue
			var d := star.get_point_position(id).distance_to(star.get_point_position(tip))
			if d < best.get(way_of[id], [JOIN])[0]: best[way_of[id]] = [d, id]
			if d < near[0]: near = [d, id]
		for join: Array in best.values(): star.connect_points(tip, join[1])
		if best.is_empty() and near[1] != tip: lonely[tip] = near[1]
	for tip: int in lonely:                                                    # a way that leads nowhere: over the grass to whatever is nearest
		var round_ := star.get_point_path(tip, lonely[tip]); var long := 0.0
		for i in range(1, round_.size()): long += round_[i].distance_to(round_[i - 1])
		if star.get_id_path(tip, 0).is_empty() or long > 500.0 and star.get_point_position(tip).distance_to(star.get_point_position(lonely[tip])) < 25.0: star.connect_points(tip, lonely[tip])          # or to a way so near that nobody would go round: from your garden to the stone path
	var of_home := {}                                                          # home id: the ends of paths there, each at the nearest home only
	for tip: int in tips:
		var there := star.get_point_position(tip)
		var from := func(h: Dictionary) -> float: return Vector2(there.x - h.x, there.z - h.z).length()
		var nearest: Dictionary = world.homes.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if from.call(a) < from.call(b) else b)
		if from.call(nearest) < 15.0: of_home.get_or_add(nearest.id, []).append(tip)
	for home: Dictionary in world.homes:                                       # paths end at a home and go on behind it: people walk round the corners, not through the wall
		var turned := Basis(Vector3.UP, home.yaw)
		var ends: Array = of_home.get(home.id, [star.get_closest_point(Vector3(home.x, home.y, home.z))])      # no path to this door: over the grass
		var first := star.get_point_count()
		for corner: Vector3 in [Vector3(-8, 0, 5.4), Vector3(8, 0, 5.4), Vector3(8, 0, -5.4), Vector3(-8, 0, -5.4)]:
			var at := Vector3(home.x, 0, home.z) + turned * corner
			star.add_point(star.get_point_count(), Vector3(at.x, height(at.x, at.z), at.z))
		for i in 4: star.connect_points(first + i, first + (i + 1) % 4)
		for tip: int in ends:
			var there := star.get_point_position(tip)
			var near := first
			for i in 4: if star.get_point_position(first + i).distance_to(there) < star.get_point_position(near).distance_to(there): near = first + i
			star.connect_points(tip, near)
	return star

## From door to door: straight to the nearest way, along it, and straight to the place.
static func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var straight := PackedVector3Array([to])
	if from.distance_to(to) < 12.0: return straight
	net.set_point_disabled(gate, not Game.has_flag("wall_open"))
	var way := net.get_point_path(net.get_closest_point(from), net.get_closest_point(to))
	if way.is_empty(): return straight
	way.append(to)
	return way

## The ground a foot stands on here: the deck on a bridge, the earth everywhere else.
static func height(x: float, z: float) -> float:
	var ground := Ground.height(x, z)
	for i in range(0, decks.size(), 2):
		var east := decks[i]; var west := decks[i + 1]
		if x > east.x or x < west.x: continue                               # every bridge runs west to east
		var t := (x - west.x) / (east.x - west.x)
		if absf(z - lerpf(west.z, east.z, t)) < DECK: return maxf(ground, lerpf(west.y, east.y, t) + 0.1 + rises[i / 2] * 4.0 * t * (1.0 - t))
	return ground
