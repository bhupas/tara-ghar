class_name Mind
## What everybody wants, and what they do about it. Each quarter of an hour they look at their needs (food, rest, company, duty)
## and take the best offer: what it helps now, less the way there, and a little for staying with what they do.
## No nodes in here: people.gd says where the places are, person.gd walks there. A day begins at 4 h, and chance comes from
## hash(who, day, quarter): the same day always gives the same people in the same places, so nothing is saved.

## Where people meet, and how they stand or sit there. Children have places of their own.
const FIRE := [["evening_fire_1", "warm"], ["evening_fire_2", "warm"], ["evening_fire_4", "warm"], ["evening_fire_5", "warm"], ["evening_fire_7", "warm"], ["evening_fire_8", "warm"], ["evening_fire_3", "warm"]]      ## the sixth seat is yours
const SEATS := {
	"tables": [["tables_1", "sip"], ["tables_3", "sip"], ["tables_stool_1", "sip"], ["tables_2", "sip"], ["tables_stool_2", "sip"], ["tables_4", "sip"], ["tables_stool_3", "sip"], ["tea_stand_1", "chat"], ["tea_stand_2", "sip_stand"], ["tea_squat_1", "sip_squat"], ["tea_glass_1", "sip_stand"], ["tea_glass_2", "chat"], ["tea_squat_2", "sip_squat"]],
	"tea": [["tea_bench_1", "sip"], ["tea_bench_4", "sip"], ["tea_bench_3", "sip"], ["tea_bench_2", "sip"], ["tea_counter_1", "sip_stand"]],
	"chautari": [["chautari_1", "sit"], ["chautari_2", "sit"], ["chautari_3", "sit"], ["chautari_4", "sit"]],
	"spout": [["water_spout_2", "chat"], ["water_spout", "chat"]],
	"tree": [["market_tree_2", "chat"], ["market_tree_3", "chat"]],
	"fire": FIRE,
	"forge": [["forge_watch", "chat"], ["forge_rest", "floor"]],
	"sell": [["sell_side", "chat"]], "seeds": [["seeds_side", "chat"]], "animals": [["animals_side", "chat"]],
	"greens": [["greens_front", "chat"], ["greens_front_2", "chat"]], "snacks": [["snacks_front", "chat"], ["snacks_bench", "sit"]],
	"road": [["road", "walk"], ["road", "chat"], ["road", "walk"]],
	"cloth": [["cloth_front", "chat"]], "pots": [["pots_front", "chat"]], "fruit": [["fruit_front", "chat"]]}
const CHILDREN := {"tables": [["tea_kid_1", "eat_stand"], ["tea_kid_2", "eat_stand"]], "chautari": [["chautari_dust", "draw"], ["chautari_dust_2", "draw"]], "tree": [["market_tree", "draw"], ["market_tree_2", "stand"]], "animals": [["market_pen", "stand"]],
	"snacks": [["market_kid", "stand"], ["market_kid_2", "stand"]], "road": [["road", "walk"]], "fire": FIRE}
const BESIDE := {"tea_shop": "tea", "tea_counter": "tea", "tea_front": "tea", "chautari_board": "chautari", "anvil": "forge", "potters_wheel": "home_hari", "loom": "home_dolma", "school_board": "school", "school_1": "school", "school_2": "school", "school_3": "school", "school_4": "school"}      ## who works here is met there
const SHELTER := [["rain_1", "floor"], ["rain_2", "stand"], ["rain_3", "stand"], ["school_porch_1", "stand"], ["school_porch_2", "stand"], ["temple_beads", "stand"]]      ## besides tea benches, forge, stalls and porches
const TEA := ["tables", "tea"]
const OPEN := ["fire", "tables", "tea", "lane"]       ## here everybody is a friend
const NAPS := [["chautari_nap", "lie"], ["chautari_3", "nap"], ["chautari_4", "nap"], ["snacks_bench", "nap"]]
const SNACKS := [["snacks_bench", "eat_sit"], ["snacks_front", "eat_stand"]]
const SWEETS := [["market_kid", "eat_stand"], ["market_kid_2", "eat_stand"]]
const PACE := 22.0           ## metres as the crow flies in a quarter of an hour, on winding paths
const TIRING := 0.0035       ## what a metre of the way costs, compared with a need of 1
const WALKERS := 8           ## with fewer than these on the road it calls louder: somebody has to fetch the water
const LANE := 4             ## about so many walk to and fro on the lane past the tea shop, from before six until eight in the evening
const EMBERS := 82          ## the quarter in which the evening fire at the market goes out
const NIGHT := 999
const WINDS := 5             ## quarters more than the crow needs from the temple down to the village
const UNSEEN := 4            ## quarters for the 2 km to the river: nobody sees more of it than the last 125 m (person.gd jumps the rest)

class One:
	var who := ""
	var home := ""
	var circle := ""                   ## "home_" and the home
	var door := Vector3.ZERO
	var from := 0                      ## work, in quarters
	var to := 0
	var work: Array = []
	var pace := 1                      ## quarters before they look up from it: 1 if they go from place to place
	var stays := false                 ## the shop is never left alone
	var morning: Array = []            ## where they are before noon, far from here
	var evening := 0                   ## from this quarter on they are at home, with the family
	var down := 0                      ## every so many days a long walk down to the others
	var child := false
	var friends: Array = []
	var likes: Array = []
	var porch: Array = []              ## their own four places, to sit
	var table: Array = []              ## and to eat
	var bench: Array = []              ## and to lie down after midday
	var up := 0.0
	var bed := 0.0
	var carries := ""                  ## what they do on a walk: "doko", "pot", "walk", or nothing: they never take one
	var lane := Vector3.ZERO           ## where they are about when they are on the road
	# today
	var wakes := 0
	var sleeps := 0
	var food := 0.0
	var rest := 0.0
	var company := 0.0
	var duty := 0.0
	var doing := "sleep"
	var spot: Array = []               ## place, pose, what is carried on the way
	var at := Vector3.ZERO
	var beside := ""                   ## the circle they are in
	var there := 0                     ## the quarter they arrive
	var until := 0                     ## when they think again
	var late := 0                      ## quarters their pot is later than the first
	var alone := 0                     ## before this they do not wait for a friend again

static var at := {}                    ## place: where it is. people.gd fills it in
static var all := {}                   ## who: One
static var _circles := {}              ## place: circle
static var _roofs: Array = []
static var _taken := {}
static var _walkers := 0               ## how many are on the road
static var _missing := {}              ## places at stalls that have not come yet
static var _lamps := -1
static var _day := -99
static var _quarter := 0
static var _dry := {}                  ## who: the roof they stand under, in this rain
static var _dry_quarter := -1
# the best offer so far
static var _best := 0.0
static var _offer: Array = []

static func _everybody() -> Dictionary:
	var them := {}
	for who: String in Day.people:
		var row: Dictionary = Day.people[who]
		if not row.has("job"): continue                                      # a timetable of their own, in "story": Kanchha, and whoever lives far away alone
		var one := One.new()
		one.who = who; one.home = row.home; one.circle = "home_" + row.home; one.friends = row.friends; one.likes = row.likes.map(func(like: String) -> String: return "tables" if like == "tea" else like); one.up = row.up; one.bed = row.bed
		one.from = roundi(row.job.from * 4.0); one.to = roundi(row.job.to * 4.0); one.work = row.job.at
		var tea: bool = one.home == "tea"                                    # there the benches are the porch
		for i in 4:
			one.porch.append(["tea_bench_%d" % (i + 1) if tea else "porch_%s_%d" % [one.home, i + 1], "sit" if tea or i < 2 else "floor"])
			one.table.append([one.porch[i][0], "eat_sit" if tea or i < 2 else "eat"])
		one.bench = [[one.porch[3][0], "nap" if tea else "lie"]]
		one.pace = row.get("pace", 1 if one.work.any(func(part: Array) -> bool: return part[0] != one.work[0][0]) else 2)
		one.late = absi(hash(who)) % 7
		if "road" in one.likes or one.work[0][0] == "road": one.carries = "walk"
		for part: Array in one.work: if part[1] in ["doko", "pot"]: one.carries = part[1]
		one.stays = row.get("stays", false); one.down = row.get("down", 0); one.morning = row.get("morning", []); one.evening = roundi(row.get("evening", 24) * 4.0); one.child = row.get("child", false)
		for home: Dictionary in Ground.world.homes: if home.id == one.home: one.door = Vector3(home.x, home.y, home.z)
		them[who] = one
	return them

## people.gd: these places exist.
static func know(places: Dictionary, road: PackedVector3Array) -> void:
	all = _everybody(); _lamps = -1
	at = places; _day = -99; _circles = BESIDE.duplicate(); _circles.lane = "lane"
	_roofs = SHELTER.duplicate()
	for table: Dictionary in [SEATS, CHILDREN]:
		for circle: String in table: if circle != "road": for seat: Array in table[circle]: _circles[seat[0]] = circle
	for one: One in all.values():                                      # near their other work, or else near home
		var other := one.work.filter(func(part: Array) -> bool: return at.has(part[0]))
		one.lane = _nearest(road, at[other[0][0]] if other else one.door)
	for place: String in at:
		if place.begins_with("porch_"): _circles[place] = "home_" + place.get_slice("_", 1)
		elif place.begins_with("stall_"): _circles[place] = place.trim_prefix("stall_")
		if place.begins_with("porch_"): _roofs.append([place, "stand"])
		elif place.begins_with("tea_bench") or place.begins_with("tables_") and not place.begins_with("tables_stool"): _roofs.append([place, "sit"])
		elif place.begins_with("forge_") or place.ends_with("_front"): _roofs.append([place, "stand"])
	_roofs = _roofs.filter(func(seat: Array) -> bool: return at.has(seat[0]))

static func _nearest(road: PackedVector3Array, to: Vector3) -> Vector3:
	var best := to; var least := 1e9
	for p in road: if p.distance_squared_to(to) < least: least = p.distance_squared_to(to); best = p
	return best

# ---- what others ask

## work, eat, company, rest, sleep, shelter; children also play.
static func doing(who: String) -> String:
	var story := Day.story(who)
	if story: return story.get("doing", "work")
	var one := _now(who)
	return "shelter" if _dry.has(who) else one.doing

static func where(who: String) -> String: return Day.plan(who)[0]

## At their own door or behind it, also asleep.
static func at_home(who: String) -> bool:
	if Day.story(who) or not Day.lives_here(who): return false
	var one := _now(who)
	return _quarter >= one.there and (_circles.get(_dry[who][0]) if _dry.has(who) else one.beside) == one.circle

## Is anybody awake who lives there? Homes of people we do not know keep ordinary hours.
static func up(home: String) -> bool:
	_catch_up()
	var known := false
	for who: String in all:
		if all[who].home != home: continue
		known = true
		var one: One = all[who]
		if one.doing != "sleep" or _quarter < one.there or Day.story(who): return true
	var usual := absi(hash([home, Game.day])) % 100 / 100.0
	return not known and Game.hour > 5.0 + usual and Game.hour < 20.2 + usual * 1.5

## The friends who are with them now. Round the evening fire, over a glass of tea and on the lane everybody is a friend.
static func company(who: String) -> Array:
	var one := _now(who)
	return (all.keys() if one.beside in OPEN else one.friends).filter(func(friend: String) -> bool: return friend != who and _together(one, all[friend])) if not Day.story(who) and not _dry.has(who) else []

## [place, pose, what is carried on the way]
static func plan(who: String) -> Array:
	var one := _now(who)
	if _dry.has(who): return _dry[who]
	if one.doing != "work" or one.spot[0] != one.work[0][0]: return one.spot
	var turns := one.work.filter(func(part: Array) -> bool: return part[0] == one.spot[0])      # several things in turn at the same place
	return turns[_quarter % turns.size()]

static func roofed(place: String) -> bool:
	return place == "anvil" or place.begins_with("stall_") or place in ["tea_shop", "tea_counter", "school_porch", "snacks_bench"] or _roofs.any(func(seat: Array) -> bool: return seat[0] == place)

# ---- the day

static func _now(who: String) -> One:
	_catch_up()
	return all[who]

static func _catch_up() -> void:
	var day := Game.day; var quarter := int(Game.hour * 4.0)
	if quarter < 16: day -= 1; quarter += 96                          # after midnight it is still the same evening
	if _lamps != Game.lamps.size():
		if absi(Game.lamps.size() - _lamps) > 1 or _lamps > Game.lamps.size(): _day = -99      # not a lamp you lit: another story was loaded
		_lamps = Game.lamps.size(); _missing = {}
		for place: String in at: if not Day.stands(place): _missing[place] = true
		for one: One in all.values():                                    # until their stall stands they do something else
			var job: Dictionary = Day.people[one.who].job
			one.work = [job.before] if job.has("before") and _missing.has(job.at[0][0]) else job.at
		for one: One in all.values(): if one.until == NIGHT and _quarter + 4 < one.sleeps and Day.lives_here(one.who): one.until = maxi(one.wakes, _quarter + 1)      # a family has come back
	if day != _day or quarter < _quarter: _begin(day)
	while _quarter < quarter: _quarter += 1; _step(_quarter)
	if Game.weather != "rain":
		if _dry: _dry = {}; _dry_quarter = -1
	elif _dry_quarter != day * 100 + quarter: _dry_quarter = day * 100 + quarter; _find_roofs()

static func _begin(day: int) -> void:
	if all.is_empty(): all = _everybody()                             # nobody told us of any places: a test of something else
	_day = day; _quarter = 15; _taken = {}; _walkers = 0; _dry = {}; _dry_quarter = -1
	for one: One in all.values():
		var chance := absi(hash([one.who, day]))
		one.wakes = roundi((one.up + (chance % 5 - 2) * 0.125) * 4.0); one.sleeps = roundi((one.bed + (chance / 7 % 5 - 2) * 0.125) * 4.0)
		one.food = 0.45 + chance / 50 % 20 * 0.01; one.company = 0.1 + chance / 1000 % 40 * 0.01; one.rest = 0.0; one.duty = 0.4
		one.doing = "sleep"; one.spot = [one.home, "home"]; one.at = one.door; one.beside = one.circle; one.there = 0; one.until = one.wakes if Day.lives_here(one.who) else NIGHT; one.alone = 0

static func _together(one: One, friend: One) -> bool:
	return (one.beside == friend.beside or one.beside in TEA and friend.beside in TEA) and _quarter >= one.there and _quarter >= friend.there and one.doing != "sleep" and friend.doing != "sleep" and one.beside != ""

static func _step(quarter: int) -> void:
	for one: One in all.values():
		if one.doing == "sleep" and quarter != one.until: continue
		one.food = minf(one.food + 0.03, 1.0); one.rest = minf(one.rest + 0.016, 1.0); one.company = minf(one.company + 0.018, 1.0); one.duty = minf(one.duty + 0.05, 1.0)
		if quarter > one.there:
			match one.doing:
				"eat": one.food = maxf(one.food - 0.45, 0.0)
				"rest": one.rest = maxf(one.rest - 0.2, 0.0)
				"work": one.duty = maxf(one.duty - 0.1, 0.0)
			if one.company > 0.1:
				if one.beside in OPEN: one.company = maxf(one.company - 0.2, 0.0)
				else: for friend: String in one.friends: if _together(one, all[friend]): one.company = maxf(one.company - 0.2, 0.0); break
		if quarter >= one.until or (quarter == EMBERS and one.beside == "fire") or (one.doing != "sleep" and quarter + 24 > one.sleeps and quarter + _far(one.at, one.door) + (2 if one.food > 0.3 and one.doing != "eat" else 0) >= one.sleeps): _decide(one, quarter)      # home in time for bed, and before it for supper

static func _far(from: Vector3, to: Vector3) -> int: return int(Vector2(from.x - to.x, from.z - to.z).length() / PACE + 0.4)

static func _decide(one: One, quarter: int) -> void:
	var home := quarter + _far(one.at, one.door)
	if home + 3 >= one.sleeps and home < one.sleeps and one.food > 0.3 and one.doing != "eat":      # one more meal before bed
		for seat in one.table: if _free(seat[0], one): return _go(one, "eat", seat, at[seat[0]], quarter, one.sleeps)
	if home >= one.sleeps:
		_go(one, "sleep", [one.home, "home"], one.door, quarter, NIGHT)
		return
	if quarter >= one.evening:
		var eats := one.food > 0.3 and one.doing != "eat"
		for seat: Array in one.table if eats else one.porch: if _free(seat[0], one): return _go(one, "eat" if eats else "company", seat, at[seat[0]], quarter, -3)
	var chance := absi(hash([one.who, _day, quarter]))
	if one.down and _day % one.down == 0 and Game.has_flag("met_" + one.who) and _goes_down(one, quarter): return
	if one.morning and at.has(one.morning[0]) and _goes_fishing(one, quarter): return
	if _tea_time(one, quarter, chance): return
	var works := quarter < one.to and quarter + _far(one.at, one.door if one.work[0][0] == "road" else at.get(one.work[0][0], one.door)) >= one.from
	_best = -1.0; _offer = []
	if works:
		for i in one.work.size():
			var part: Array = one.work[(quarter + chance + i) % one.work.size()]
			if _free(part[0], one): _try(one, 0.45 + 0.5 * one.duty + (0.12 if one.doing == "work" else 0.0), "play" if one.child and part[0].left(6) != "school" else "work", part, one.pace); break
		if one.stays:                                                    # eats beside the scales, and friends come to the stall
			if one.food > 0.6: _offer = ["eat", [one.work[0][0], "eat_sit" if one.work[0][1] == "sit" else "eat_stand"], 2]
			return _take(one, quarter)
		if one.work[0][0] == "road": _try_lane(one, quarter, "work")
		_try_table(one, quarter, chance)
		if one.food < 0.4 and one.company < 0.45 and one.rest < 0.5 and _offer: return _take(one, quarter)
	elif quarter >= one.to or one.work[0][0] == "road":
		_try_lane(one, quarter, "play" if one.child else "rest")
		_try_table(one, quarter, chance)
	var pots := quarter - one.late                       # not every pot is ready at the same time
	var meal := 1.5 if pots >= 36 and pots < 41 or pots >= 72 and pots < 80 else 0.85      # dal bhat at home twice a day, else tea or a snack
	if one.food > 0.35:
		_try_seats(one, one.food * meal, "eat", one.table, 2, chance)
		if one.work[0][0] == "road" and quarter < 68: _try(one, one.food * 0.9, "eat", ["road", "eat"], 2)      # out in the field; supper is at home
		if "tables" in one.likes and quarter >= 26 and quarter < 80: _try_tea(one, one.food * 1.1, 3, chance >> 3)
		if quarter >= 26 and quarter < 72: _try_seats(one, one.food, "eat", SWEETS if one.child else SNACKS, 2, 0)
	if one.rest > 0.4 and quarter >= 49 and quarter < 61 and not one.child:
		_try_seats(one, one.rest * 1.3, "rest", one.bench, 5, 0)
		_try_seats(one, one.rest * 1.3, "rest", NAPS, 4, chance >> 4)
	var table: Dictionary = CHILDREN if one.child else SEATS
	var evening := 0.35 if quarter >= 68 and quarter < 81 else 0.0      # nobody sits at home before supper
	if one.company > 0.25:
		var waits := false
		for name: String in one.friends:
			var friend: One = all[name]
			if friend.doing == "sleep": continue
			var before := _best
			if friend.beside == friend.circle: _try_seats(one, one.company * 1.15 + (0.25 if one.home == friend.home else 0.0), "company", friend.porch, 4, chance >> 5)
			elif table.has(friend.beside) and friend.beside != "road": _try_seats(one, one.company * 1.15 + (0.12 if friend.beside == one.beside else 0.0), "company", table[friend.beside], 4, chance >> 5)
			if _best > before: _offer.append(friend)
			waits = waits or (friend.company > 0.25 and not (friend.stays and quarter < friend.to) and quarter + 6 < friend.sleeps)
		if waits and quarter >= one.alone:                               # somebody will come
			for circle: String in one.likes: if table.has(circle) and circle != "road": _try_seats(one, one.company * 0.8 + evening + (chance >> 7) % 10 * 0.01, "company", table[circle], 3, chance >> 6)
	if quarter >= 69 and quarter < EMBERS - 4 and Game.lamps.size() >= Day.Shown.FIRE: _try_seats(one, 0.7 + one.company * 0.5, "company", FIRE, 5, chance >> 6)
	for i in one.likes.size(): if table.has(one.likes[i]): _try_seats(one, 0.24 + evening + (chance >> (8 + i * 4)) % 12 * 0.02, "play" if one.child else "rest", table[one.likes[i]], 3, chance >> 9)
	_try_seats(one, 0.3, "play" if one.child else "rest", one.porch, 3, chance >> 10)
	_take(one, quarter)

## The temple is far up: whoever lives there goes down in the morning, sits with the others until one, and is home before dark.
## Not before you have met him: what he calls to you belongs to the steps of the temple.
static func _goes_down(one: One, quarter: int) -> bool:
	if one.doing == "company": return _long_way(one, "eat", one.table, quarter, _far(one.at, one.door) + WINDS, -2)
	return quarter >= 27 and quarter < 31 and _long_way(one, "company", SEATS.tables.slice(0, 7) + SEATS.chautari if _day % 2 else SEATS.chautari, quarter, _far(one.at, at.chautari_1) + WINDS, 52)

## The river is far down: breakfast, fishing until noon, and then a glass of tea up in the village before the work there.
static func _goes_fishing(one: One, quarter: int) -> bool:
	if one.spot[0] == one.morning[0]: return _long_way(one, "eat", SEATS.tables.slice(0, 7) + SEATS.tea + SEATS.chautari, quarter, UNSEEN, -3)
	return quarter < 32 and (one.food < 0.35 or quarter > 22) and _long_way(one, "work", [one.morning], quarter, UNSEEN, 48)

## To the first free one of these, in so many quarters. Then until that quarter, or below 0 so many more.
static func _long_way(one: One, what: String, seats: Array, quarter: int, takes: int, until: int) -> bool:
	for seat: Array in seats:
		if not _free(seat[0], one): continue
		_go(one, what, seat, at[seat[0]], quarter, NIGHT)
		one.there = quarter + takes; one.until = one.there - until if until < 0 else until
		return true
	return false

## At half past three everybody who can puts the work down and has a glass of tea, and half of them before the work as well.
## Stalls and the class keep their people, and nobody comes from the far end of the valley.
static func _tea_time(one: One, quarter: int, chance: int) -> bool:
	var far := _far(one.at, at.get("tea_counter", one.at)); var today := absi(hash([one.who, _day]))
	var ends := 32 if quarter < 32 else 70
	if ends == 32 and today / 2 % 2 or far > (7 if quarter >= one.to or "tables" in one.likes else 4) or quarter + far < ends - 8 or quarter + far + 1 >= ends - today % 2: return false
	if ends + _far(at.get("lane", one.at), one.door) >= one.sleeps: return false      # home before dark
	if _needed(one) or one.work[0][0] == "road" and _others(one, ["lane"]) < 3: return false
	if one.work[0][0].begins_with("stall_") or one.stays and quarter + far >= one.from and quarter < one.to: return false
	_best = -1.0; _offer = []
	_try_tea(one, 2.0, ends - today % 2 - quarter - far, chance)
	if _offer: _take(one, quarter)
	return not _offer.is_empty()

## Somebody has to be on the road, wherever you ride.
static func _needed(one: One) -> bool: return one.work[0][0] == "road" and _quarter < one.to and _walkers - int(one.spot[0] in ["road", "lane"]) < WALKERS

## A glass of tea: at the tables outside while there is room, else on the porch.
static func _try_tea(one: One, value: float, stay: int, chance: int) -> void:
	if one.child: return _try_seats(one, value, "eat", CHILDREN.tables, stay, chance)
	_try_seats(one, value, "eat", SEATS.tables.slice(0, 7), stay, chance)      # the seats, then where one stands, then the porch
	_try_seats(one, value - 0.1, "eat", SEATS.tables, stay, chance)
	_try_seats(one, value - 0.2, "eat", SEATS.tea, stay, chance)

## Whoever is neither hungry nor lonely may walk to and fro on the lane, with a load if they have one. The lane is never empty.
static func _try_lane(one: One, quarter: int, what: String) -> void:
	if one.carries == "" or not at.has("lane") or quarter < 20 or quarter >= 80 or _far(one.at, at.lane) > 5: return
	var others := _others(one, ["lane"]); var calls := others < (LANE - 1 if quarter < one.to else LANE + 1)      # three at least, five after work: then there are more to choose from
	if calls or others < LANE and one.food < 0.6 and one.company < 0.7: _try(one, 1.7 if calls and one.food < 0.95 else 1.2, what, ["lane", one.carries], 4)

## How many others are at these places by the time this one could be there?
static func _others(one: One, circles: Array) -> int:
	var then := _quarter + _far(one.at, at.get("lane", one.at)); var there := 0
	for other: One in all.values(): there += int(other != one and other.beside in circles and other.there <= then)
	return there

## Nor are the tables: whoever likes tea and is not far comes for a glass when some of the work is done.
static func _try_table(one: One, quarter: int, chance: int) -> void:
	if "tables" in one.likes and quarter > 22 and quarter < 77 and (quarter >= one.to or one.duty < 0.3) and not _needed(one) and _far(one.at, at.get("lane", one.at)) < 4 and (_others(one, ["tables"]) < 1 or _others(one, ["tables", "lane", "chautari"]) < 6): _try_tea(one, 1.3, 4, chance >> 2)

static func _free(place: String, one: One) -> bool:
	return place in ["road", "lane"] or (at.has(place) and _taken.get(place, one.who) == one.who and not _missing.has(place))

## One free seat of these, a different one each time.
static func _try_seats(one: One, value: float, what: String, seats: Array, stay: int, chance: int) -> void:
	if value <= _best: return
	for i in seats.size():
		var seat: Array = seats[(absi(chance) + i) % seats.size()]
		if _free(seat[0], one): return _try(one, value, what, seat, stay)

static func _try(one: One, value: float, what: String, spot: Array, stay: int) -> void:
	var to: Vector3 = one.lane if spot[0] == "road" else at[spot[0]]
	if one.stays and _quarter < one.from and what != "work":           # nobody keeps the class or the customers waiting
		if _quarter + _far(one.at, to) + stay + _far(to, at.get(one.work[0][0], one.door)) > one.from: return
	if what in ["company", "rest", "play"] and _quarter + _far(one.at, to) + _far(to, one.door) + 2 > one.sleeps: return      # too late to go there
	if spot[0] != "road": value -= TIRING * Vector2(one.at.x - to.x, one.at.z - to.z).length()
	elif _walkers - int(one.spot[0] in ["road", "lane"]) < WALKERS: value += 0.4
	if value > _best: _best = value; _offer = [what, spot, stay]

static func _take(one: One, quarter: int) -> void:
	if _offer.is_empty() and one.stays and quarter < one.to: _offer = ["work", one.work[0], 1]      # too late for anything else: first at the gate
	if _offer.is_empty(): _go(one, "rest", [one.home, "home"], one.door, quarter, quarter + 3); return      # every seat is taken: indoors
	var place: String = _offer[1][0]
	if _offer[0] == "company" and one.doing == "company" and not one.friends.any(func(friend: String) -> bool: return _together(one, all[friend])): one.alone = quarter + 6      # nobody came
	_go(one, _offer[0], _offer[1], one.lane if place == "road" else at.get(place, one.door), quarter, -_offer[2])
	if _offer.size() > 3 and not _offer[3].stays: _offer[3].until = maxi(_offer[3].until, one.there + 2)      # whoever gets a visitor does not walk away

## until below 0: that many quarters after they arrive
static func _go(one: One, what: String, spot: Array, to: Vector3, quarter: int, until: int) -> void:
	_walkers += int(spot[0] in ["road", "lane"]) - int(one.spot[0] in ["road", "lane"])
	if _taken.get(one.spot[0]) == one.who: _taken.erase(one.spot[0])
	if not spot[0] in ["road", "lane"] and spot[1] != "home": _taken[spot[0]] = one.who
	if spot[0] != one.spot[0]: one.there = quarter + _far(one.at, to)
	one.doing = what; one.spot = spot; one.at = to; one.beside = one.circle if spot[1] == "home" else _circles.get(spot[0], "")
	one.until = maxi(one.there, quarter) - until if until < 0 else until

## In the rain: whoever has no roof runs to the nearest free one. Those with a load walk on, and so does whoever strolls. An angler does not mind.
static func _find_roofs() -> void:
	var before := _dry; var used := {}; var wet: Array[One] = []
	_dry = {}
	for one: One in all.values():
		if one.spot[1] == "home" or one.spot[1] in ["pot", "doko", "walk", "fish"]: continue
		if roofed(one.spot[0]): used[one.spot[0]] = true
		else: wet.append(one)
	for one in wet:
		var roof: Array = []; var least := 1e9
		if one.spot[0] == "school_board": roof = ["school_porch", "teach"]
		elif before.has(one.who) and not used.has(before[one.who][0]): roof = before[one.who]
		else:
			for seat: Array in _roofs:
				var far: float = one.at.distance_squared_to(at[seat[0]])
				if far < least and not used.has(seat[0]) and not _missing.has(seat[0]): least = far; roof = seat
		_dry[one.who] = roof; used[roof[0]] = true
