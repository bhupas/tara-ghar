extends Node
## Logic tests for the people. Run: "$GODOT" --headless --path . res://tests/people_test.tscn

var failed := 0
var people: Node3D

func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		printerr("  FAILED: ", what)

func _ready() -> void:
	people = load("res://scenes/people.tscn").instantiate()
	add_child(people)
	people.set_process(false)
	var count := 0
	for method in get_method_list():
		if method.name.begins_with("test_"):
			Game.reset()
			print(method.name)
			await call(method.name)
			count += 1
	print("%d tests, %d failed" % [count, failed])
	get_tree().quit(1 if failed else 0)

func _long(way: PackedVector3Array) -> float:
	var sum := 0.0
	for i in range(1, way.size()): sum += way[i].distance_to(way[i - 1])
	return sum

func test_core_finds_who_it_calls() -> void:
	var ids := people.find_children("*", "Interactable", true, false).map(func(a: Interactable) -> String: return a.id)
	for id: String in ["talk_hajurba", "talk_kanchha", "talk_maya", "talk_bir", "talk_asha", "talk_market", "talk_hari", "talk_dolma", "talk_sarita", "talk_nima", "talk_pema", "kitler"]: check(id in ids, id + " is there")

func test_maya_can_walk_to_the_forge() -> void:
	var from := Day.spot("maya", people).origin
	var to := Day.spot("forge", people).origin
	var way := Ways.route(from, to)
	check(way.size() > 4, "a real way, not a straight line")
	check(way[-1].is_equal_approx(to), "ends at the forge")
	check(_long(way) < from.distance_to(to) * 2.0, "no silly detour: %.0f m for %.0f m" % [_long(way), from.distance_to(to)])

func test_every_home_in_the_village_has_a_way() -> void:
	var tea := Day.spot("tea_shop", people).origin
	for home: Dictionary in Ground.world.homes:
		if home.id.left(3) in ["low", "hig"]: continue                      # the hamlets: nobody of ours lives there
		check(Ways.route(tea, Day.spot(home.id, people).origin).size() > 2 or home.id == "tea", "a real way to " + home.id)

func test_the_way_to_the_tea_shop_crosses_a_bridge() -> void:
	var place: Array = Ground.world.places.tara_ghar
	var way := Ways.route(Vector3(place[0], place[1], place[2]), Day.spot("tea_shop", people).origin)
	var on_deck := 0
	for p in way:
		for ends: Array in Ground.world.bridges.values():
			if absf(p.z - ends[0][2]) < 1.5 and p.x < ends[0][0] and p.x > ends[1][0]:
				on_deck += 1
				if absf(p.x - (ends[0][0] + ends[1][0]) / 2.0) < (ends[0][0] - ends[1][0]) * 0.4: check(Ways.height(p.x, p.z) > Ground.height(p.x, p.z) + 0.5, "feet on the deck, not in the river, at %s" % p)
	check(on_deck > 3, "walks over a bridge")
	for i in range(1, way.size()): check(way[i].distance_to(way[i - 1]) < 25.0, "no jump of %.0f m at %s" % [way[i].distance_to(way[i - 1]), way[i]])

func test_every_home_and_plan_can_be_reached() -> void:
	var tea := Day.spot("tea_shop", people).origin
	for who: String in Day.people:
		var them: Dictionary = Day.people[who]
		var rows: Array = them.day + them.get("day_1", [])
		for beat: Dictionary in them.get("story", []): rows.append([0] + beat.be)
		if them.has("rain"): rows.append([0] + them.rain)
		var each := []
		for row: Array in rows:
			if row[1] is Array: for part: Array in row[1]: each.append([0] + part)
			else: each.append(row)
		for row: Array in each:
			var able: Person = people.get_node(who.capitalize())
			for thing: String in able.IN_HAND.get(row[2], []): check(able.part.has(thing), "%s has a %s for %s" % [who, thing, row[2]])
			if row[1] == "road": continue
			var spot := Day.spot(row[1], people)
			check(spot.origin != Vector3.ZERO, "%s knows where %s is" % [who, row[1]])
			check(row[2] == "home" or people.get_node(who.capitalize()).poses.has(row[2]), "%s can do %s" % [who, row[2]])
			check(Ways.route(tea, spot.origin).size() > 0, "a way to " + row[1])
			check(absf(spot.origin.y - Ways.height(spot.origin.x, spot.origin.z)) < 1.2, "%s is on the ground (%.1f m off)" % [row[1], spot.origin.y - Ways.height(spot.origin.x, spot.origin.z)])

func test_people_are_where_the_day_says() -> void:
	var maya: Person = people.get_node("Maya")
	Game.day = 4
	for want: Array in [[7.0, "tea_shop"], [12.0, "tea_shop"], [18.0, "tea_shop"], [22.0, "maya"]]:
		Game.hour = want[0]
		maya._be_there()
		check(maya.global_position.distance_to(Day.spot(want[1], people).origin) < 8.0, "Maya at %s o'clock is at %s" % want)
	check(not maya.visible, "at ten in the evening she is inside")
	Game.hour = 12.0; Game.weather = "rain"
	var hajurba: Person = people.get_node("Hajurba")
	hajurba._be_there()
	check(hajurba.global_position.distance_to(Day.spot("tea_shop", people).origin) < 8.0, "in the rain Hajurba is at the tea shop")

func test_the_first_day() -> void:
	Game.day = 1; Game.hour = 17.6
	var hajurba: Person = people.get_node("Hajurba")
	hajurba._be_there()
	var there: Array = Ground.world.places.roadside_chautari
	check(hajurba.global_position.distance_to(Vector3(there[0], there[1], there[2])) < 12.0, "Hajurba waits by the road at sunset")
	check(hajurba.pose == "play", "and plays")
	Game.day = 2; Game.hour = 10.0; Game.set_flag("path_open")
	for who: String in ["Hajurba", "Bir"]:
		people.get_node(who)._be_there()
		check(people.get_node(who).global_position.distance_to(Vector3(-113, 58.6, 53)) < 12.0, who + " is at the lower footpath")
	Game.set_flag("guests")
	for who: String in ["Hajurba", "Bir", "Maya", "Asha"]:
		people.get_node(who)._be_there()
		check(people.get_node(who).global_position.distance_to(Vector3(328.0, 81.4, 110.0)) < 5.0, who + " sits by your fire")

func test_somebody_walks_home() -> void:
	var asha: Person = people.get_node("Asha")
	asha.global_position = Day.spot("tea_shop", people).origin
	asha.visible = true
	asha.place = ""
	asha.go_to("forge")
	for i in 4000:
		asha._think(0.05)
		if asha.steps.is_empty(): break
		var off := asha.global_position.y - Ways.height(asha.global_position.x, asha.global_position.z)
		if absf(off) > 0.6: check(false, "feet on the ground: %.1f m off at %s, going to %s" % [off, asha.global_position, asha.steps[0]]); break
	check(asha.global_position.distance_to(Day.spot("forge", people).origin) < 0.5, "she arrived")
	asha.free_again()

func test_the_dog_goes_where_you_go() -> void:
	var you := Node3D.new()
	you.add_to_group("player")
	add_child(you)
	var dog: Dog = people.get_node("Dog")
	var way := Ways.route(Vector3(150, 40, 330), Vector3(20, 40, 330))          # over the river by the bridge
	you.global_position = way[0]
	dog.global_position = way[0] + Vector3(3, 0, 0)
	dog.pet()
	for i in 80: dog._think(0.05)
	check(Game.has_flag("dog_friend"), "one pat and he is yours")
	var lost := 0.0
	for i in range(1, way.size()):
		var parts := maxi(1, int(way[i - 1].distance_to(way[i]) / 0.3))          # 6 m/s: beside the bicycle
		for j in parts:
			you.global_position = way[i - 1].lerp(way[i], float(j) / parts)
			dog._think(0.05)
			if i > 4: lost = maxf(lost, dog.global_position.distance_to(you.global_position))
			if Ways.height(dog.global_position.x, dog.global_position.z) > Ground.height(dog.global_position.x, dog.global_position.z) + 1.0: check(dog.global_position.y > Ground.height(dog.global_position.x, dog.global_position.z) + 0.6, "he runs on the bridge, not under it")
	for i in 400: dog._think(0.05)
	check(lost < 6.0, "he keeps up with a bicycle: %.0f m behind" % lost)
	check(dog.global_position.distance_to(you.global_position) < 4.0, "he stands beside you")
	check(dog.pose in ["sit", "lie"], "and sits down when you stay")
	you.free()

func test_only_what_you_see_moves() -> void:
	var rider := Node3D.new()
	rider.add_to_group("player"); add_child(rider)
	var eyes := Camera3D.new()
	rider.add_child(eyes); eyes.make_current()
	Game.day = 5; Game.hour = 10.0
	for one: Person in people.villagers: one._be_there()
	var suntali: Person = people.get_node("Suntali")
	var maya: Person = people.get_node("Maya")
	eyes.look_at_from_position(suntali.global_position + Vector3(6, 1.6, 0), suntali.global_position + Vector3.UP)
	var before := {}
	var most := 0; var works := 0; var hers := 0; var mayas := 0
	for i in 240:
		for one: Puppet in people.all: before[one] = one.clock
		people._process(1.0 / 60.0)
		var moved: Array = people.all.filter(func(one: Puppet) -> bool: return one.clock != before[one])
		most = maxi(most, moved.size())
		works = maxi(works, moved.filter(func(one: Puppet) -> bool: return one._loop == null).size())
		hers += int(suntali in moved); mayas += int(maya in moved)
	check(most <= 7 and works <= 1, "at most seven bodies move in one frame, one of them worked out anew, not %d and %d" % [most, works])
	check(hers > 100, "she who stands before you moves: %d of 240 frames" % hers)
	check(mayas == 0, "Maya, 100 m away, does not: %d" % mayas)
	eyes.look_at(suntali.global_position + Vector3(20, 1, 0))
	for i in 20: people._process(1.0 / 60.0)
	var then := suntali.clock
	for i in 60: people._process(1.0 / 60.0)
	check(suntali.clock == then, "nor does she when you look away")
	maya.go_to("market")
	var from := maya.global_position
	for i in 600: people._process(1.0 / 60.0)
	check(maya.global_position.distance_to(from) > 5.0, "but people walk on behind your back: %.1f m" % maya.global_position.distance_to(from))
	maya.free_again(); rider.free()

## A recorded loop must look like the real thing, or people twitch when you come near.
func test_loops_look_like_the_real_thing() -> void:
	print("  %d loops" % Puppet.loops.size())
	for title: String in ["Bir hammer", "Farmer hoe", "Hajurba play", "Maya pour", "Carrier doko", "Cow graze", "Hen1 peck", "Waterwoman pot step", "Asha sack step", "Dog step 8", "Dog step 2"]:
		var one: Puppet = people.get_node(title.get_slice(" ", 0))
		var wanted := title.substr(title.find(" ") + 1)
		var step := "step" in wanted
		check(Puppet.loops.has(one._kind + wanted), title + " is recorded")
		one.look_at_point = null; one.looking = 0.0
		one.far = 20.0; one.near = false
		one.walking = 1.0 if step else 0.0
		one.speed = 0.0
		if one is Beast and step: (one as Beast).gait = float(wanted.right(1)) / 4.0; one.speed = one.pace * (1.0 + one.gait * 1.6)
		one.snap("stand" if one is Beast and step else wanted.get_slice(" ", 0), 0.0)
		if one is Person and step: one.speed = one._pace()
		var worst := 0.0; var where := ""
		for i in 80:
			if step: one.stride = i / 24.0 + 0.001
			one._animate(0.05)
			var real: Array[Quaternion] = []
			for bone in one.bones.get_bone_count(): real.append(one.bones.get_bone_pose_rotation(bone))
			var at := one.clock
			one.clock = at - 0.0499
			check(one.replay(0.05), title + " runs as a loop"); one.clock = at
			if wanted in ["peck"] or i < 12 and not step: continue                    # the loop's beginning melts into its end
			for bone in real.size():
				if one.bones.get_bone_name(bone).left(3) in ["eye", "lid", "low", "tai", "mou", "ear"]: continue
				var off := rad_to_deg(real[bone].angle_to(one.bones.get_bone_pose_rotation(bone)))
				if off > worst: worst = off; where = one.bones.get_bone_name(bone)
		print("  %s: at most %.1f degrees off, %s" % [title, worst, where])
		check(worst < 15.0, "%s differs by %.1f degrees at %s" % [title, worst, where])
		one.walking = 0.0; one.speed = 0.0; one.snap("stand")

func test_bought_animals_arrive() -> void:
	var hen: Beast = people.get_node("Bought_hen1")
	hen._think(0.1)
	check(not hen.visible, "no hen before you buy one")
	Game.give("hen")
	hen._think(0.1)
	check(hen.visible, "she is in the yard")

func test_a_talk_moves_the_right_mouth() -> void:
	Game.day = 1; Game.hour = 17.6
	var hajurba: Person = people.get_node("Hajurba")
	hajurba.free_again(); hajurba._be_there()
	Story.talk_changed.emit({"lines": [["hajurba", "Watch him closely."]]})
	check(hajurba.talking and hajurba.watching, "Hajurba talks to you")
	check(not people.get_node("Maya").talking, "Maya does not")
	var open := 0.0
	for i in 60:
		hajurba._think(0.05); hajurba._animate(0.05)
		open = maxf(open, hajurba.bones.get_bone_pose_scale(hajurba.part.mouth).y)
	check(open > 0.4, "his mouth moves")
	Story.talk_changed.emit({})
	check(not hajurba.talking, "and stops when the talk is over")

func test_kitler_comes_and_goes() -> void:
	var cat: Kitler = people.get_node("Kitler")
	var stone: Vector3 = people.get_node("Places/Cat_stone").global_position
	check(not cat.visible, "nobody has seen him yet")
	cat.appear(stone, Vector3(325, 88, 111))
	check(cat.visible and cat.global_position.is_equal_approx(stone), "there he is")
	var left := [false]
	cat.gone.connect(func() -> void: left[0] = true)
	cat.leave()
	for i in 200: cat._think(0.05)
	check(left[0] and not cat.visible, "and then he is not")

func test_everybody_is_there_after_loading() -> void:
	Game.day = 4; Game.hour = 12.0
	var maya: Person = people.get_node("Maya")
	maya.global_position = Vector3.ZERO
	Game.loaded.emit()
	check(maya.global_position.distance_to(Day.spot("tea_shop", people).origin) < 8.0, "Maya is at work")

func test_rain_makes_them_run_with_a_sack() -> void:
	Game.day = 4; Game.hour = 14.0
	var asha: Person = people.get_node("Asha")
	asha._be_there()
	Game.weather = "rain"
	var fast := 0.0; var sack := false
	for i in 6000:
		if i > 0 and asha.steps.is_empty() and asha.place == "rain_2": break
		asha._think(0.05)
		fast = maxf(fast, asha.speed)
		sack = sack or asha.pose == "sack"
	check(sack and fast > 1.8, "Asha runs with a sack on her head: %.1f m/s" % fast)
	var left := asha.global_position.distance_to(Day.spot("rain_2", people).origin)
	check(left < 1.0, "to the tea shop: %.1f m left, %d steps, going to %s" % [left, asha.steps.size(), asha.place])
	Game.weather = "clear"

## Ride along the whole village road at every hour: somebody is always near and busy.
func test_the_road_is_alive() -> void:
	var rider := Node3D.new()
	rider.add_to_group("player")
	add_child(rider)
	var eyes := Camera3D.new()                                             # nobody may appear where you look
	eyes.position.y = 1.6
	rider.add_child(eyes)
	eyes.make_current()
	Game.day = 5
	var road: Array = people.road
	check(road.size() > 60, "there is a village road")
	for hour: float in [6.2, 7.5, 10.2, 12.0, 14.0, 15.5, 16.4, 17.5, 19.4]:
		Game.hour = hour
		rider.global_position = road[0]
		for one: Person in people.villagers: one._be_there()
		people._fill_road(true)
		var alone := 0.0; var worst := 0.0; var where := Vector3.ZERO
		for i in range(1, road.size()):
			var before: Vector3 = road[i - 1]
			if before.distance_to(road[i]) > 0.1: rider.look_at(before + (road[i] - before) * Vector3(1, 0, 1))
			var parts := maxi(1, int(before.distance_to(road[i]) / 2.5))
			for j in parts:                                              # 5 m/s, half a second at a time
				rider.global_position = before.lerp(road[i], float(j) / parts)
				for k in 30: people._look_after_road()                   # as many frames
				var near := 1e9
				for one: Person in people.villagers:
					one._think(0.5)
					if one.visible: near = minf(near, one.global_position.distance_to(rider.global_position))
				if near > 40.0: alone += 2.5
				if near > worst: worst = near; where = rider.global_position
		print("  %4.1f h: nearest person at worst %.0f m (at %s), alone for %.0f m of the road" % [hour, worst, where, alone])
		check(worst < 60.0 and alone < 30.0, "somebody is near at %.1f h" % hour)
	rider.free()

func test_hari_and_dolma() -> void:
	Game.day = 6; Game.hour = 18.0
	var bench := Day.spot("shared_bench", people).origin
	var hari: Person = people.get_node("Hari"); var dolma: Person = people.get_node("Dolma")
	var there := Day.spot("potters_wheel", people).origin; var here := Day.spot("loom", people).origin
	var through := func(way: PackedVector3Array) -> bool: return Array(way).any(func(p: Vector3) -> bool: return Vector2(p.x + 160.7, p.z - 116.4).length() < 1.5)
	check(not through.call(Ways.route(here, there)), "nobody walks through the shut gate")
	for one: Person in [hari, dolma]:
		one._be_there()
		check(one.global_position.distance_to(bench) > 5.0, one.who + " is not on the bench while the wall is shut")
	Game.set_flag("wall_open")
	check(through.call(Ways.route(here, there)), "the open gate is the way to go")
	for one: Person in [hari, dolma]:
		one._be_there()
		check(one.global_position.distance_to(bench) < 1.0 and one.pose == "sit", one.who + " sits on the bench in the evening")
	check(hari.global_position.distance_to(dolma.global_position) > 0.6, "each on their own half")
	Game.hour = 21.0
	hari._be_there()
	check(not hari.visible, "and goes home to sleep")

func test_kitler_visits() -> void:
	var cat: Kitler = people.get_node("Kitler")
	var wall: Vector3 = Day.spot("garden_wall", people).origin
	var you := Node3D.new(); you.add_to_group("player"); add_child(you)
	var eyes := Camera3D.new(); you.add_child(eyes); eyes.make_current()
	var heard := []
	var ear := func(id: String) -> void: heard.append(id)
	Story.moment.connect(ear)
	var look := func(from: Vector3, to: Vector3, seconds: float) -> void:
		you.global_position = from; eyes.look_at(to)
		await get_tree().physics_frame
		for i in int(seconds * 20.0): cat._think(0.05)
	Game.day = 7; Game.hour = 18.0
	var far := wall + Vector3(15, 1.5, 0)
	await look.call(far, wall + Vector3(30, 0, 0), 1.0)
	check(not cat.visible, "nobody before the story asks for him")
	Game.set_flag("cat_on_wall")
	Game.hour = 12.0; await look.call(far, wall + Vector3(30, 0, 0), 1.0)
	check(not cat.visible, "nor at noon")
	Game.hour = 18.0; await look.call(far, wall, 1.0)
	check(not cat.visible, "never where you look")
	await look.call(far, wall + Vector3(30, 0, 0), 0.5)
	check(cat.visible and cat.global_position.distance_to(wall) < 0.1, "he sits on the wall")
	await look.call(wall + Vector3(3, 1.5, 0), wall, 0.5)
	await get_tree().create_timer(1.4).timeout
	await look.call(wall + Vector3(3, 1.5, 0), wall + Vector3(30, 0, 0), 8.0)
	check(not cat.visible and heard.is_empty(), "you came too near: gone, and nothing told")
	await look.call(far, wall + Vector3(30, 0, 0), 1.0)
	check(not cat.visible, "not again tonight")
	Game.day = 8
	await look.call(far, wall + Vector3(30, 0, 0), 1.0)
	check(cat.visible, "but the next evening")
	await look.call(far, wall, 2.5)
	check(heard.is_empty(), "a glance is not enough")
	await look.call(far, wall, 1.0)
	check(heard == ["cat_wall"], "now you have seen him: %s" % [heard])
	Game.set_flag("saw_cat_wall")
	await look.call(far, wall, 3.0)
	check(cat._on_wall, "he stays a little")
	await look.call(far, wall, 3.0)
	check(not cat._on_wall and heard.size() == 1, "and goes")
	await get_tree().create_timer(1.4).timeout
	await look.call(far, wall + Vector3(30, 0, 0), 8.0)
	check(not cat.visible, "gone")
	Story.moment.disconnect(ear); you.free()

## While the market is open: somebody behind every stall, people who buy, a child, and nobody inside somebody else.
func test_the_market_is_alive() -> void:
	var middle := Day.spot("market", people).origin
	Game.lamps = range(1, 13)                                       # by now every stall is there
	for weather: String in ["clear", "rain"]:
		Game.weather = weather; Game.day = 4
		for quarter in range(28, 72):
			Game.hour = quarter * 0.25
			var taken := {}; var buyers := 0; var children := 0
			for who: String in Day.people:
				var plan := Day.plan(who)
				if plan[0] == "road" or plan[1] == "home": continue
				check(not taken.has(plan[0]), "%s and %s both have %s at %.2f in %s" % [who, taken.get(plan[0]), plan[0], Game.hour, weather])
				taken[plan[0]] = who
				if Day.spot(plan[0], people).origin.distance_to(middle) > 14.0: continue
				if who in ["asha", "nima", "pema", "sanu"]: children += 1
				elif not plan[0].begins_with("stall_"): buyers += 1
			for stall: String in ["sell", "seeds", "animals", "greens", "cloth", "pots", "fruit", "snacks"]: check(taken.has("stall_" + stall), "somebody sells %s at %.2f in %s" % [stall, Game.hour, weather])
			check(buyers in [2, 3] or weather == "rain", "two or three buyers at %.2f, not %d" % [Game.hour, buyers])
			check(children > 0 or weather == "rain", "a child at %.2f" % Game.hour)
	Game.weather = "clear"

func test_nobody_sells_at_a_stall_that_is_not_there() -> void:
	var before := Day.stalls
	Day.stalls = {"fruit": 7, "cloth": 9, "pots": 12}
	for lit: int in [0, 7, 9, 12]:
		Game.lamps = range(1, lit + 1); Game.day = 4
		for weather: String in ["clear", "rain"]:
			Game.weather = weather
			var used := {}; var taken := {}
			for quarter in range(28, 72):
				Game.hour = quarter * 0.25
				taken.clear()
				for who: String in Day.people:
					var place: String = Day.plan(who)[0]
					check(place == "road" or Day.plan(who)[1] == "home" or not taken.has(place), "%s and %s both have %s at %.2f with %d lamps" % [who, taken.get(place), place, Game.hour, lit])
					taken[place] = who
					used[place.trim_prefix("stall_").trim_suffix("_front")] = true
			for stall: String in Day.stalls: check(used.has(stall) == (lit >= Day.stalls[stall]), "%s with %d lamps in %s" % [stall, lit, weather])
	Day.stalls = before; Game.weather = "clear"

func test_everybody_has_a_plan_in_every_weather() -> void:
	for weather: String in ["clear", "rain"]:
		Game.weather = weather
		for who: String in Day.people:
			for quarter in 96:
				Game.hour = quarter * 0.25
				var plan := Day.plan(who)
				if plan.size() < 2 or not plan[0] is String or not plan[1] is String:
					return check(false, "%s has no plan at %.2f in %s: %s" % [who, Game.hour, weather, plan])
	Game.weather = "clear"
