class_name Ways
## How people get about: every road, footpath and bridge of world.json joined into one net.

const JOIN := 9.0           ## metres: the end of a path is tied to every other way that passes this near
const DECK := 1.6           ## half the width of a bridge
static var decks: PackedVector3Array = _decks()          ## both ends of every bridge
static var rises: Array = Ground.world.rise.values()     ## how far the middle of each deck arches up, or hangs down
static var net: AStar3D = _build()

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
	for tip: int in tips:
		var best := {}
		for id in star.get_point_count():
			if way_of[id] == way_of[tip]: continue
			var d := star.get_point_position(id).distance_to(star.get_point_position(tip))
			if d < best.get(way_of[id], [JOIN])[0]: best[way_of[id]] = [d, id]
		for join: Array in best.values(): star.connect_points(tip, join[1])
	return star

## From door to door: straight to the nearest way, along it, and straight to the place.
static func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var straight := PackedVector3Array([to])
	if from.distance_to(to) < 12.0: return straight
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
