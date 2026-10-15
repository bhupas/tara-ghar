class_name Day
## Who is where, when. The plan is data/people.json; a place is a marker under Places in people.tscn, a home, or a place of world.json.

static var people: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/people.json"))

## [place, pose, what is carried on the way] for this hour. Rows are [from hour, place, pose, carried], in order.
static func plan(who: String, hour: float, weather := "clear", day := 1) -> Array:
	var them: Dictionary = people[who]
	var rows: Array = them.get("day_%d" % day, them.day)
	var now: Array = rows[-1]                          # before the first row it is still last night
	for row: Array in rows:
		if hour >= row[0]: now = row
	if weather == "rain" and them.has("rain") and not now[1] in ["home", "sleep"]: now = [0] + them.rain
	return now.slice(1)

static func spot(place: String, beside: Node) -> Transform3D:
	var marker := beside.get_node_or_null("Places/" + place) as Node3D if beside else null
	if marker: return marker.global_transform
	var world := Ground.world
	for home: Dictionary in world.homes:
		if home.id == place or home.owner == place:
			var out := Vector3(sin(home.yaw), 0, cos(home.yaw)) * 4.6             # in front of the door
			return Transform3D(Basis(Vector3.UP, home.yaw + PI), Vector3(home.x + out.x, Ways.height(home.x + out.x, home.z + out.z), home.z + out.z))
	if place in world.places:
		var p: Array = world.places[place]
		return Transform3D(Basis(), Vector3(p[0], Ways.height(p[0], p[2]), p[2]))
	push_error("nobody knows the place '%s'" % place)
	return Transform3D()
