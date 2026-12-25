class_name Day
## Who is where, now. data/people.json says who they are; what they want they decide themselves (mind.gd). A place is a marker under
## Places in people.tscn, a home, or a place of world.json; "road" means: wherever the village road needs somebody (people.gd).
## The pose "home" means: indoors.

const Shown := preload("res://scripts/village/shown.gd")
static var people: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/people.json"))

## [place, pose, what is carried on the way]. The story comes first, then rain, then what they want themselves.
static func plan(who: String) -> Array:
	var now := story(who)
	return now.be if now else Mind.plan(who)

static func story(who: String) -> Dictionary:
	for beat: Dictionary in people[who].get("story", []):
		if beat.when.all(func(what: String) -> bool: return Game.weather == "rain" if what == "rain" else Story.holds(what)): return beat
	return {}

## Three stalls come to the market later, with the lamps. Until then nobody sells or buys there.
static func stands(place: String) -> bool:
	return Game.lamps.size() >= Shown.STALLS.get(place.trim_prefix("stall_").trim_suffix("_front"), 0)

## Three houses stand empty until the valley has so many lamps that a family comes back.
static func lives_here(who: String) -> bool: return Game.lamps.size() >= Shown.FAMILIES.get(people[who].get("home", ""), 0)

## Everything this one is ever seen doing.
static func poses(who: String) -> PackedStringArray:
	var them: Dictionary = people[who]
	var found := {"stand": true}
	for beat: Dictionary in them.get("story", []): for pose: String in beat.be.slice(1): found[pose] = true
	if them.has("job"):
		for part: Array in them.job.at + [them.job.get("before", them.job.at[0])]: found[part[1]] = true
		for pose: String in (["draw", "sit", "floor", "eat", "eat_sit", "eat_stand", "warm"] if them.get("child", false) else ["sit", "floor", "chat", "eat", "eat_sit", "eat_stand", "sip", "sip_stand", "sip_squat", "nap", "lie", "warm"]): found[pose] = true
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
