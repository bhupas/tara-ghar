class_name MapSheet extends Control
## The valley as a drawing in which a metre is one unit: land, water, roads and roofs. The tablet and the small map each look at one.

enum {WATER, PATH, ROAD, ROOF}
var wide := 8.0                      ## points: the line of the way
static var lines := _lines()

func _ready() -> void: $Rims.mesh = lines; $Lines.mesh = lines; $Way.draw.connect(_draw_way)

## This place in the valley comes into the middle of the frame, so many points to a metre, and north turned away by so much.
func look(middle: Vector2, zoom: float, turn := 0.0) -> void:
	if _way and absf(zoom / scale.x - 1.0) > 0.02: $Way.queue_redraw()
	scale = Vector2.ONE * zoom; rotation = turn; position = get_parent_area_size() / 2.0 - (middle * zoom).rotated(turn)

var _way := PackedVector2Array()
## The way you are led, over everything else.
func lead(way: PackedVector2Array) -> void: if way != _way: _way = way; $Way.queue_redraw()

func _draw_way() -> void:
	if _way.size() < 2: return
	for ink: Array in [[wide + 5.0, Color(0.05, 0.33, 0.38)], [wide, Color(0.16, 0.68, 0.70)]]:
		$Way.draw_polyline(_way, ink[1], ink[0] / scale.x, true); for end: Vector2 in [_way[0], _way[-1]]: $Way.draw_circle(end, ink[0] / scale.x / 2.0, ink[1], true, -1.0, true)

static func _lines() -> ArrayMesh:
	var world := Ground.world; var at := func(p: Array) -> Vector2: return Vector2(p[0], p[-1])
	var where := PackedVector2Array(); var across := PackedVector2Array(); var how := PackedFloat32Array(); var corners := PackedInt32Array()
	var draw := func(points: Array, half: Array, what: int) -> void:
		for i in points.size():
			var way: Vector2 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized().orthogonal()
			for side: float in [-1.0, 1.0]: where.append(points[i]); across.append(Vector2(0.0, side)); how.append_array([way.x * side, way.y * side, half[i % half.size()], what])
			if i: var n := where.size(); corners.append_array([n - 4, n - 3, n - 2, n - 3, n - 1, n - 2])
	for pool: Array in [world.lake, world.pond]:
		var t := range(17).map(func(i: int) -> float: return -cos(PI * i / 16.0)); draw.call(t.map(func(x: float) -> Vector2: return Vector2(pool[0] + pool[3] * x, pool[2])), t.map(func(x: float) -> float: return pool[4] * sqrt(1.0 - x * x)), WATER)
	draw.call(world.river.map(func(p: Array) -> Vector2: return Vector2(p[0], p[2])), world.river.map(func(p: Array) -> float: return p[3]), WATER)
	for stream: Array in world.streams: draw.call(stream.map(at), [1.0], WATER)
	for path: Array in world.paths + world.bridges.values(): draw.call(path.map(at), [0.9], PATH)
	for road: Array in world.roads.values(): draw.call(road.map(at), [2.4], ROAD)
	for home: Dictionary in world.homes + [{"x": world.house[0] + 5.0, "z": world.house[2] - 6.0, "yaw": 0.0}]:
		var along := Vector2.RIGHT.rotated(-home.yaw) * 5.0; var here := Vector2(home.x, home.z); draw.call([here - along, here + along], [3.6], ROOF)
	var parts := []; parts.resize(Mesh.ARRAY_MAX); parts[Mesh.ARRAY_VERTEX] = where; parts[Mesh.ARRAY_TEX_UV] = across; parts[Mesh.ARRAY_CUSTOM0] = how; parts[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return mesh
