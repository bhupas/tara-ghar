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
		for i in 13: line.append([lerpf(ends[0][0], ends[1][0], i / 12.0), lerpf(ends[0][1], ends[1][1], i / 12.0), ends[0][2]])
		lines.append(line)
	var way_of := PackedInt32Array()
	var tips := []
	for n in lines.size():
		for i in lines[n].size():
			var p: Array = lines[n][i]
			var id := star.get_point_count()
			star.add_point(id, Vector3(p[0], p[1], p[2]))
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

## The big hanging bridge is broken until lamp 62 (its deck) is lit.
static func _mend() -> void:
	var ends: Array = Ground.world.bridges.bridge
	net.set_point_disabled(net.get_closest_point(Vector3((ends[0][0] + ends[1][0]) * 0.5, ends[0][1], ends[0][2]), true), 62 not in Game.lamps)

## From door to door: straight to the nearest way, along it, and straight to the place.
static func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var straight := PackedVector3Array([to])
	if from.distance_to(to) < 12.0: return straight
	_mend()
	var way := net.get_point_path(net.get_closest_point(from), net.get_closest_point(to))
	if way.is_empty(): return straight
	way.append(to)
	return way

## The ground a foot stands on here: the deck on a bridge, the earth everywhere else.
static func height(x: float, z: float) -> float:
	for ends: Array in Ground.world.bridges.values():
		if absf(z - ends[0][2]) < DECK and x < ends[0][0] and x > ends[1][0]:
			return maxf(Ground.height(x, z), lerpf(ends[1][1], ends[0][1], (x - ends[1][0]) / (ends[0][0] - ends[1][0])))
	return Ground.height(x, z)
