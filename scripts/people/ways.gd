class_name Ways
## How people get about: every road, footpath and bridge of world.json joined into one net.

const JOIN := 9.0           ## metres: the end of a path is tied to whatever other way passes this near
const DECK := 1.6           ## half the width of a bridge
static var net: AStar3D = _build()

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
		var best := -1
		var near := JOIN
		for id in star.get_point_count():
			if way_of[id] == way_of[tip]: continue
			var d := star.get_point_position(id).distance_to(star.get_point_position(tip))
			if d < near: near = d; best = id
		if best >= 0: star.connect_points(tip, best)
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
	for ends: Array in Ground.world.bridges.values():
		if x > ends[0][0] or x < ends[1][0]: continue                       # every bridge runs west to east
		var t: float = (x - ends[1][0]) / (ends[0][0] - ends[1][0])
		if absf(z - lerpf(ends[1][2], ends[0][2], t)) < DECK: return maxf(ground, lerpf(ends[1][1], ends[0][1], t))
	return ground
