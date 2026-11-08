class_name Day
## Who is where, when. The plan is data/people.json. A place is a marker under Places in people.tscn, a home, or a place of
## world.json; "road" means: wherever the village road needs somebody (people.gd). The pose "home" means: indoors.

static var people: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/people.json"))
static var stalls: Dictionary = (load("res://scripts/village/shown.gd") as Script).get_script_constant_map().get("STALLS", {})      ## stall: how many lamps it waits for

## [place, pose, what is carried on the way]. The story comes first, then rain, then the hour.
static func plan(who: String) -> Array:
	var them: Dictionary = people[who]
	for beat: Dictionary in them.get("story", []):
		if beat.when.all(Story.holds): return beat.be
	var rows: Array = them.get("day_%d" % Game.day, them.day)
	var now: Array = rows[-1]                          # before the first row it is still last night
	for row: Array in rows:
		if Game.hour >= row[0]: now = row
	if Game.weather == "rain" and them.has("rain") and (now[-1] is Array or now[-1] != "home") and stands(them.rain[0]): return them.rain
	var turns: Array = (now[1] if now[1] is Array else [now.slice(1)]).filter(func(part: Array) -> bool: return stands(part[0]))
	return turns[int(Game.hour * 4.0) % turns.size()] if turns else ["road", "walk"]      # several things in turn, a new one every quarter

## Three stalls come to the market later, with the lamps. Until then nobody sells or buys there.
static func stands(place: String) -> bool:
	return Game.lamps.size() >= stalls.get(place.trim_prefix("stall_").trim_suffix("_front"), 0)

## Everything this one is ever seen doing.
static func poses(who: String) -> PackedStringArray:
	var them: Dictionary = people[who]
	var found := {"stand": true}
	var rows: Array = them.get("story", []).map(func(b: Dictionary) -> Array: return [0] + b.be) + them.day + [[0] + them.get("rain", ["", "stand"])]
	for day in range(1, 9): rows += them.get("day_%d" % day, [])
	for row: Array in rows:
		for part: Variant in row.slice(1) if not row[1] is Array else row[1].map(func(r: Array) -> String: return r[1]): found[part] = true
	return found.keys()

static func spot(place: String, all: Node) -> Transform3D:
	var marker := all.get_node_or_null("Places/" + place) as Node3D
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

## Markers inside a marker are doors to go through, in order.
static func doors(place: String, all: Node) -> PackedVector3Array:
	var way := PackedVector3Array()
	var marker := all.get_node_or_null("Places/" + place)
	if marker: for door: Node3D in marker.get_children(): way.append(door.global_position)
	return way
