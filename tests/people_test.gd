extends Node
## Logic tests for the people. Run: bash tools/test.sh people_test          (1 or 2: every other test, so that both halves are done side by side)

var failed := 0
var people: Node3D

func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		printerr("  FAILED: ", what)

func _ready() -> void:
	seed(1)                                                                # strolls are chance: the same ones every time
	people = load("res://scenes/people.tscn").instantiate()
	add_child(people)
	people.set_process(false)
	var count := 0; var at := 0; var half := OS.get_cmdline_user_args()
	for method in get_method_list():
		if method.name.begins_with("test_"):
			at += 1
			if "1" in half and at % 2 == 0 or "2" in half and at % 2 == 1: continue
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
	for id: String in ["talk_hajurba", "talk_kanchha", "talk_maya", "talk_bir", "talk_asha", "talk_market", "talk_hari", "talk_dolma", "talk_sarita", "talk_nima", "talk_pema", "talk_homecomer", "talk_aunt", "talk_basketwoman", "talk_boy", "talk_terracer", "talk_girl", "talk_ram", "talk_gopal", "talk_rajan", "talk_kamala", "talk_anju", "talk_lal", "talk_tashi", "kitler"]: check(id in ids, id + " is there")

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
		var able: Person = people.get_node(who.capitalize())
		for pose: String in Day.poses(who):
			check(able.poses.has(pose) or pose in ["home", "walk"], "%s can do %s" % [who, pose])
		for work: Array in Day.people[who].get("job", {}).get("at", []) + Day.people[who].get("story", []).map(func(b: Dictionary) -> Array: return b.be):
			for thing: String in able.IN_HAND.get(work[1], []): check(able.part.has(thing) or able.LAID.has(thing), "%s has a %s for %s" % [who, thing, work[1]])
		for friend: String in Day.people[who].get("friends", []): check(Mind.all.has(friend), "%s's friend %s exists" % [who, friend])
	for place: String in Mind.at:
		if place.begins_with("glimpse_") or place == "kitchen_side": continue      # Kitler's own, and upstairs
		var spot := Day.spot(place, people)
		check(spot.origin != Vector3.ZERO and Ways.route(tea, spot.origin).size() > 0, "a way to " + place)
		check(absf(spot.origin.y - Ways.height(spot.origin.x, spot.origin.z)) < (1.6 if place in ["temple_beads", "cliffs"] else 1.2), "%s is on the ground (%.1f m off)" % [place, spot.origin.y - Ways.height(spot.origin.x, spot.origin.z)])
	for group: String in Mind.SEATS:
		if group not in ["fire", "road"]: for seat: Array in Mind.SEATS[group]: check(Mind.at.has(seat[0]), "there is a place " + seat[0])

func test_people_are_where_the_day_says() -> void:
	var maya: Person = people.get_node("Maya")
	Game.day = 4
	for want: Array in [[7.0, "tea_shop"], [12.0, "tea_shop"], [18.0, "tea_shop"], [22.0, "tea"]]:
		Game.hour = want[0]
		maya._be_there()
		check(maya.global_position.distance_to(Day.spot(want[1], people).origin) < 8.0, "Maya at %s o'clock is at %s" % want)
	check(not maya.visible, "at ten in the evening she is inside")
	Game.hour = 12.0; Game.weather = "rain"
	var hajurba: Person = people.get_node("Hajurba")
	hajurba._be_there()
	check(Mind.doing("hajurba") == "shelter" and Mind.roofed(hajurba.place) and hajurba.global_position.distance_to(Day.spot("chautari", people).origin) < 45.0, "in the rain Hajurba is under a roof near his board, not at " + hajurba.place)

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
	for i in 30: people._process(1.0 / 60.0)
	var then := suntali.clock
	for i in 60: people._process(1.0 / 60.0)
	check(suntali.clock == then, "nor does she when you look away")
	maya.go_to("market")
	var from := maya.global_position; var walked := 0.0          # along the way: it may go round a house first
	for i in 900: people._process(1.0 / 60.0); walked += maya.global_position.distance_to(from); from = maya.global_position
	check(walked > 12.0, "but people walk on behind your back: %.1f m" % walked)
	maya.free_again(); rider.free()

## They are read from a file. "write" as an argument writes it anew.
func test_the_written_loops_are_those_of_today() -> void:
	var written := Puppet.loops; Puppet.loops = {}
	for one: Puppet in people.all: one.record(true)
	if "write" in OS.get_cmdline_user_args(): Puppet.write_loops(); print("  written: %d loops" % Puppet.loops.size()); return
	check(written.keys() == Puppet.loops.keys(), "the same loops")
	for title: String in Puppet.loops:
		var old: Puppet.Loop = written.get(title); var new: Puppet.Loop = Puppet.loops[title]
		check(old != null and old.moving == new.moving and range(new.turns.size()).all(func(i: int) -> bool: return absf(old.turns[i].normalized().dot(new.turns[i].normalized())) > 0.9999), title + " has changed: write the loops anew")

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

## The farthest points of the right hand, where they are now.
func _fingertip(one: Person) -> Vector3:
	var hand := one.bones.get_bone_global_pose(one.part.paw_r) * one.bones.get_bone_global_rest(one.part.paw_r).affine_inverse()
	if not one.has_meta("tip"):
		var paw := range(one._shape.skin.get_bind_count()).filter(func(i: int) -> bool: return one._shape.skin.get_bind_name(i) == "paw_r" or one._shape.skin.get_bind_bone(i) == one.part.paw_r)[0] as int
		var all := one._shape.mesh.surface_get_arrays(0); var points: PackedVector3Array = all[Mesh.ARRAY_VERTEX]; var wrist: Vector3 = one.rest.paw_r; var far: Array[Vector3] = []
		for i in points.size(): if all[Mesh.ARRAY_BONES][i * 4] == paw and all[Mesh.ARRAY_WEIGHTS][i * 4] > 0.9: far.append(points[i])
		far.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(wrist) > b.distance_to(wrist))
		one.set_meta("tip", far.slice(0, 8).reduce(func(sum: Vector3, p: Vector3) -> Vector3: return sum + p) / 8.0)
	return one.bones.global_transform * (hand * (one.get_meta("tip") as Vector3))

func test_his_own_hand_moves_the_pieces() -> void:
	var him: Person = people.get_node("Hajurba")
	him.borrowed = true; him.show(); him._put(Day.spot("chautari_board", people)); him.snap("play", 1.0)
	var board := him.global_transform.translated_local(Vector3(0, 0.0587, -0.74)); var worst := 0.0; var home := _fingertip(him)
	var points := range(25).map(func(i: int) -> Vector3: return Vector3((i % 5 - 2) * 0.095, 0, (i / 5 - 2) * 0.095)) + [Vector3(0.345, -0.05, -0.2), Vector3(-0.345, -0.05, -0.2), Vector3(0.345, -0.05, 0.2), Vector3(-0.345, -0.05, 0.2)]      # and the goats beside it
	for i in points.size():
		var point: Vector3 = board * points[i]
		him.reach(point)
		var before := _fingertip(him); him._animate(0.016)
		check(_fingertip(him).distance_to(before) < 0.06, "the hand does not jump to point %d" % i)
		for step in 24: him._animate(0.016)
		worst = maxf(worst, _fingertip(him).distance_to(point))
	check(worst < 0.04, "the fingertips are on every point of the board: %.3f m off at worst" % worst)
	for step in 19:                                                        # carries it from corner to corner
		var point := board * Vector3(0.19, 0.06, 0.19).lerp(Vector3(-0.19, 0, -0.19), step / 18.0)
		if step == 0: him.reach(point); for wait in 30: him._animate(0.016)
		him.reach(point); him._animate(0.016)
		check(_fingertip(him).distance_to(point) < 0.04, "the hand stays with what it carries")
	him.reach(null)
	for step in 40: him._animate(0.016)
	him.snap("play", 1.0)
	check(_fingertip(him).distance_to(home) < 0.001, "and goes back where it was")
	print("  at worst %.3f m from the point" % worst)
	him.borrowed = false

func test_a_game_that_goes_on_has_only_your_animals() -> void:
	Game.items = {"hen": 1, "goat": 1}; Game.loaded.emit(); var strangers := []
	for one in people.get_children(): if one is Beast and one.owned and not one.lamp and one.visible != one.is_yours(): strangers.append(one.name)
	check(strangers.is_empty(), "before anybody thinks, these stand in the yard and vanish: %s" % [strangers])
	Game.items = {}; Game.loaded.emit()

func test_bought_animals_arrive_and_are_looked_after() -> void:
	Game.flags.done_farm_stroke = true          # or the farm would give you maize for her
	Game.flags.gave_hen_1 = Game.day                                       # as in a save from before they had names
	var hen: Beast = people.get_node("Bought_hen1")
	hen._think(0.1)
	check(not hen.visible and Story.prompt(hen.care) == "" and not Game.flags.has("pet_hen_1"), "no hen before you buy one, and nothing about her in the save")
	Game.give("hen"); hen._think(0.1)
	check(hen.visible and Story.prompt(hen.care) == "Stroke Phuli", "she is in the yard: " + Story.prompt(hen.care))
	Story.use(hen.care)
	check(hen.memory().love == 1 and Game.has_flag("stroked") and Story.prompt(hen.care) == "Take the eggs of Phuli", "stroked, and she has eggs: " + Story.prompt(hen.care))
	Game.give("buckwheat", 2); hen._think(0.1)
	check(Story.prompt(hen.care) == "Feed Phuli", "but first what you carry: " + Story.prompt(hen.care))
	Story.use(hen.care)
	check(hen.memory().love == 2 and Game.count("buckwheat") == 1 and Game.has_flag("fed_animal") and hen.pose == "peck", "she pecks at it")
	Story.use(hen.care); check(Game.count("egg") == 3 and Story.prompt(hen.care) == "", "two eggs, one more because she ate, and that is all for today")
	Story.use(hen.care); check(Game.count("egg") == 3 and hen.memory().love == 2, "nothing twice")
	for love: Array in [[9, 2], [10, 3], [24, 4]]:
		Game.day += 1; hen.memory().love = love[0]; hen.memory().stroked = Game.day; hen.memory().fed = 0; Game.items = {"hen": 1}; hen._think(0.1)
		Story.use(hen.care); check(Game.count("egg") == love[1], "%d eggs from one who likes you %d" % [Game.count("egg"), love[0]])
	Game.day += 1; hen._think(0.1); check(Story.prompt(hen.care) == "Stroke Phuli", "and again tomorrow")
	Game.items = {"goat": 1, "mustard": 1, "hay": 1}; var goat: Beast = people.get_node("Bought_goat1"); goat._think(0.1); Story.use(goat.care); Story.use(goat.care)
	check(Game.count("hay") == 0 and Game.count("mustard") == 1 and goat.pose == "graze", "the goat takes the hay first")

func test_it_walks_after_you_on_its_own_ground() -> void:
	Game.items = {"goat": 1, "duck": 1}
	for title: String in ["Bought_goat1", "Bought_duck1"]:
		var one: Beast = people.get_node(title); one._think(0.1); one.global_position = one.home; one.to = null
		var you := _you(one.home + Vector3(1.0, 0, 0), one.home); one._think(0.1); Story.use(one.care)
		you.global_position = one.home + Vector3(one.roams + 6.0, 0, 0)
		var nearest := 99.0; var farthest := 0.0
		for i in 200:
			one._think(0.1); nearest = minf(nearest, one.global_position.distance_to(you.global_position)); farthest = maxf(farthest, Vector2(one.global_position.x - one.home.x, one.global_position.z - one.home.z).length())
		check(nearest < 6.6 and farthest <= one.roams + 0.01, "%s comes to the edge of its ground: %.1f m from you, %.1f m from home" % [title, nearest, farthest])
		you.global_position = one.global_position + Vector3(0.5, 0, 0); one._follows = 5.0; var here := one.global_position
		for i in 20: one._think(0.1)
		check(one.global_position.distance_to(here) < 0.2, "and does not walk away when you come to it")
		for i in 60: one._think(0.1)
		check(one._follows <= 0.0, "after a while it has other things to do"); you.free()

func test_your_hands_come_up_and_sink_away() -> void:
	var hands: Node3D = load("res://scenes/hands.tscn").instantiate(); add_child(hands)
	for i in 4: hands._process(0.02)
	check(not hands.visible and not hands.is_processing(), "nothing to see and nothing to do before the first stroke")
	var at := func(kind: String) -> Array: return hands.get_node(kind.capitalize()).get_children().map(func(part: Node3D) -> Transform3D: return part.transform)
	for kind: String in ["hammer", "smear", "put", "pull", "sweep", "hoe", "water", "plant", "pick", "feed", "stroke", "paint", "log", "stack", "cloth", "vine"]:
		get_tree().call_group("hands", "act", kind); var first: Array = at.call(kind); var moved := 0.0; var up := 0.0
		for i in 12: hands._process(0.03); up = maxf(up, hands._up); moved = maxf(moved, (first[0] as Transform3D).origin.distance_to(at.call(kind)[0].origin))
		check(hands.visible and hands.get_node(kind.capitalize()).visible and up == 1.0 and moved > 0.02, "%s is seen and moves %.2f m" % [kind, moved])
		var triangles := 0
		for mesh: MeshInstance3D in hands.get_node(kind.capitalize()).find_children("*", "MeshInstance3D", true, false): triangles += mesh.mesh.surface_get_array_index_len(0) / 3; check(mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no shadow")
		check(triangles < 6000, "%s: %d triangles" % [kind, triangles])
		for i in 70: hands._process(0.03)
		check(not hands.visible and not hands.is_processing(), "%s is gone after two seconds" % kind)
	hands.act("hammer"); for i in 4: hands._process(0.03)
	var before: Array = at.call("hammer"); hands.act("hammer")
	check((before[0] as Transform3D).is_equal_approx(at.call("hammer")[0]), "a second blow begins where the hand is")
	hands.act("sweep"); for i in 100: hands.act("sweep"); hands._process(0.03)
	check(hands.visible and hands._t < 0.8, "the broom goes on as long as it is asked to")
	hands._hide()
	for number: String in Story.jobs: check(hands.BY_SOUND.has(Story.jobs[number].sound), "job %s is done by hand" % number)
	for one: Dictionary in Home.data.clear.values() + Home.data.kinds.values(): check(hands.has_node(one.hands.capitalize()), "%s: the hands can do it: %s" % [one.prompt, one.hands])
	for sound: String in hands.BY_SOUND: check(hands.has_node(hands.BY_SOUND[sound].capitalize()), "the sound %s has its stroke" % sound)
	Story.sound.emit("hammer", Vector3.ZERO); check(hands.visible and hands.kind == "hammer", "a repair of the story shows the hammer"); hands._hide()
	Story.sound.emit("match", Vector3.ZERO); Story.sound.emit("fire_whoosh", Vector3.ZERO); check(hands.kind == "stack", "a log goes into the stove"); hands._hide()
	Story.sound.emit("lamp_on", null); Story.sound.emit("knock", Vector3.ZERO); check(not hands.visible, "a lamp or a knock does not"); hands.free()

func test_a_calf_makes_way_for_its_mother() -> void:
	Game.items = {"buffalo": 1}; Game.flags.born_buffalo = Game.day; var one: Beast = people.get_node("Bought_buffalo1"); var calf: Beast = people.get_node("Young_buffalo"); calf.visible = false
	for go: int in 8:
		var side := Vector3.RIGHT.rotated(Vector3.UP, go * TAU / 8.0); var you := _you(one.home + side * (one.roams + 1.0), one.home)
		one._think(0.1); calf._think(0.1); one.global_position = one.home - side; one._glad = 0.0; one._follows = 20.0; one.to = null
		calf.global_position = one.home + side * 0.9; calf.to = null; calf.pose = "lie"; calf._until = 99.0
		for i in 80: one._think(0.1); calf._think(0.1)
		check(one.global_position.distance_to(one.home - side) > 1.0, "from side %d she walked %.1f m" % [go, one.global_position.distance_to(one.home - side)]); you.free()

func test_it_turns_round_to_whoever_strokes_it() -> void:
	Game.items = {"goat": 1}; var one: Beast = people.get_node("Bought_goat1"); one._think(0.1)
	one.global_position = one.home; one.to = null; one.pose = "stand"; one._follows = 0.0
	var you := _you(one.home + one.global_basis.z * 1.5, one.home); Story.use(one.care)
	for i in 24: one._think(0.1)
	check(absf(rad_to_deg((-one.global_basis.z).signed_angle_to(you.global_position - one.global_position, Vector3.UP))) < 70.0, "it looks at you, and not away"); you.free()

func test_a_young_one_is_born_and_grows_up() -> void:
	check(Beast.morning() == "", "nothing in an old save")
	var small: Beast = people.get_node("Young_goat"); var third: Beast = people.get_node("Bought_goat3")
	Game.day = 9; Game.items = {"goat": 2}; Beast.state("goat", 1).love = 8; Beast.state("goat", 2).love = 7
	check(Beast.morning() == "" and not Game.has_flag("born_goat"), "one alone has none")
	Beast.state("goat", 2).love = 8
	for one: Beast in [small, third, people.get_node("Bought_goat1")]: one._think(0.1)
	check(not small.visible, "not before the morning"); var words := Beast.morning(); print("  ", words)
	check("kid" in words and "Bulbul" in words and Game.flags.born_goat == 9, "a kid beside Bulbul: " + words)
	small._think(0.1); check(small.visible and small.size < 0.7 and small.global_position.distance_to(people.get_node("Bought_goat1").global_position) < 2.5, "it stands beside its mother")
	check(Story.prompt(small.care) == "Stroke the kid", Story.prompt(small.care)); Game.give("hay", 3); Story.use(small.care); small._think(0.1)
	check(small.memory().love == 1 and Story.prompt(small.care) == "", "it gives nothing, and only wants to be stroked")
	var fresh: Beast = small.duplicate(); fresh.show(); people.add_child(fresh); fresh._think(0.1); check(fresh._mother == people.get_node("Bought_goat1"), "and finds her in a game that has just been loaded"); fresh.free()
	Game.day = 14; check(Beast.morning() == "" and Game.count("goat") == 2, "small for six days")
	Game.day = 15; words = Beast.morning(); print("  ", words); small._think(0.1); third._think(0.1)
	check("kid" in words and Game.count("goat") == 3 and not small.visible and third.visible and third.memory().love == 1, "then it is the third goat, and knows you")
	Game.day = 40; check(Beast.morning() == "" and Game.count("goat") == 3, "one for each kind")
	Game.give("buffalo"); Beast.state("buffalo", 1).love = 8; check("calf" in Beast.morning(), "a buffalo needs no other")

func test_the_cow_of_dolma_spends_the_winter_with_you() -> void:
	var cow: Beast = people.get_node("Cow"); var shed := Day.spot("cow_shed", people).origin
	cow._think(0.1); check(cow.visible and cow.global_position.distance_to(shed) > 300.0 and Story.prompt(cow.care) == "", "she is in the village, and Dolma milks her")
	Game.light(16); cow._think(0.1); check(cow.global_position.distance_to(shed) < 0.1 and Story.prompt(cow.care) == "Stroke Dolma's cow", "she stands in your shed: " + Story.prompt(cow.care))
	Story.use(cow.care); Story.use(cow.care); check(Game.count("milk") == 3, "three jugs, not %d" % Game.count("milk"))
	for i in 300: cow._think(0.2)
	check(cow.global_position.distance_to(shed) < 0.1, "and there she stays"); Game.lamps = []; cow._think(0.1); check(cow.global_position.distance_to(shed) > 300.0, "another story: she is with Dolma")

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
		if i > 0 and asha.steps.is_empty() and Mind.roofed(asha.place): break
		asha._think(0.05)
		fast = maxf(fast, asha.speed)
		sack = sack or asha.pose == "sack"
	check(sack and fast > 1.8, "Asha runs with a sack on her head: %.1f m/s" % fast)
	var left := asha.global_position.distance_to(Day.spot(Day.plan("asha")[0], people).origin)
	check(left < 1.0 and asha.pose != "sack", "to the nearest roof: %.1f m left, %d steps, going to %s" % [left, asha.steps.size(), asha.place])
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
	check(people.road.size() > 60, "there is a village road")
	var far := func(name: String, from: int, to: int) -> Array: return (Ground.world.roads[name] as Array).slice(from, to).map(func(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2]))
	var rides := [6.2, 7.5, 10.2, 12.0, 14.0, 15.5, 16.4, 17.5, 19.4].map(func(h: float) -> Array: return [h, Array(people.road), 70.0, "the village"])
	rides += [[9.0, far.call("ring", 0, 260), 90.0, "the south"], [15.5, far.call("ring", 1000, 1300), 90.0, "the forest in the east"], [16.6, far.call("arrival", 40, 200), 90.0, "the road you came"]]
	for ride: Array in rides:
		var hour: float = ride[0]; var road: Array = ride[1]
		Game.hour = hour
		rider.global_position = road[0]
		for one: Person in people.villagers: one._be_there()
		people._fill_road(true)
		var alone := 0.0; var worst := 0.0; var where := Vector3.ZERO; var crowd := 0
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
				crowd = maxi(crowd, people.villagers.filter(func(one: Person) -> bool: return one.visible and one.on_road and one.global_position.distance_to(rider.global_position) < 60.0).size())
				if near > worst: worst = near; where = rider.global_position
		print("  %4.1f h, %s: nearest person at worst %.0f m (at %s), alone for %.0f m of the road, at most %d at once" % [hour, ride[3], worst, where, alone, crowd])
		if ride[2] != 70.0: check(crowd <= 4, "a country road is no market: %d people on it at once at %.1f h" % [crowd, hour])
		check(worst < ride[2] and alone < (60.0 if hour > 19.0 or hour == 12.0 else 45.0 if ride[2] == 70.0 else 120.0), "somebody is near at %.1f h" % hour)      # at noon the upper road is quiet until people live in the empty houses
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

func test_a_glimpse_of_kitler() -> void:
	var cat: Kitler = people.get_node("Kitler")
	var you := Node3D.new(); you.add_to_group("player"); add_child(you)
	var eyes := Camera3D.new(); you.add_child(eyes); eyes.make_current()
	var spots := people.get_node("Places").get_children().filter(func(one: Node3D) -> bool: return one.name.begins_with("glimpse_"))
	check(spots.size() == 12, "%d places" % spots.size())
	var forge: Vector3 = Day.spot("glimpse_forge", people).origin
	var from := forge + Vector3(45, -5, 20); var aside := from + (forge - from).rotated(Vector3.UP, -1.2)      # on the lane before the market; the forge is ahead, but not in the picture
	var look := func(to: Vector3, seconds: float) -> void:
		you.global_position = from; eyes.look_at(to)
		await get_tree().physics_frame
		for i in int(seconds * 20.0): cat._think(0.05)
	var gone := func() -> void:
		await look.call(from + (from - forge), 0.0); await get_tree().create_timer(1.4).timeout
		await look.call(from + (from - forge), 6.0)
	Game.day = 9; Game.hour = 16.0
	await look.call(aside, 2.0)
	check(not cat.visible, "nobody before the first night")
	Game.set_flag("saw_cat")
	Game.weather = "rain"; await look.call(aside, 2.0); Game.weather = "clear"
	check(not cat.visible, "nor in the rain")
	Game.hour = 6.5; await look.call(aside, 2.0); Game.hour = 16.0
	check(not cat.visible, "nor before he is up")
	await look.call(aside, 0.5)
	var first: String = cat._last_spot
	check(cat.visible and spots.any(func(one: Node3D) -> bool: return one.name == first and one.global_position.distance_to(cat.global_position) < 0.1), "there he is: " + first)
	var far := cat.global_position.distance_to(from)
	check(far > 35.0 and far < 90.0, "%.0f metres away" % far)
	await look.call(cat.global_position, 2.0)
	check(cat._on_wall and (cat.look_at_point as Vector3).distance_to(from) < 2.0, "he looks at you")
	await look.call(cat.global_position, 2.0)
	check(not cat._on_wall and cat._leaving, "you have seen him: he goes")
	await gone.call()
	check(not cat.visible, "gone")
	await look.call(aside, 2.0)
	check(not cat.visible, "once a day is enough")
	for day in range(10, 16):
		var before: String = cat._last_spot
		Game.day = day
		for turn in 12: if not cat.visible: await look.call(from + (forge - from).rotated(Vector3.UP, turn * 0.6), 0.2)      # you look round
		check(cat.visible and cat._last_spot != before, "day %d: at %s, before that %s" % [day, cat._last_spot, before])
		await look.call(cat.global_position, 4.0); await gone.call()
	Game.day = 16
	for turn in 12: if not cat.visible: await look.call(from + (forge - from).rotated(Vector3.UP, turn * 0.6), 0.2)
	var unseen: String = cat._last_spot
	await look.call(from + from - cat.global_position, 62.0)
	check(not cat._on_wall or cat._last_spot != unseen, "you never look: after a minute he tries another place")
	cat.appear(Vector3(0, 60, 0), from)
	check(not cat._glimpse and cat.visible, "the story has him now")
	cat.visible = false; cat._on_wall = false
	for turn in 12: if not cat.visible: await look.call(from + (forge - from).rotated(Vector3.UP, turn * 0.6), 0.2)
	check(cat._glimpse != null, "there again")
	Game.loaded.emit(); check(not cat.visible and cat._glimpse == null, "another game was loaded: nobody there")
	Game.day = 17; Game.set_flag("star_found"); await look.call(aside, 2.0)
	check(not cat.visible, "nobody any more: you know where he is")
	you.free()

func test_pema_goes_from_light_to_light() -> void:
	var pema: Person = people.get_node("Pema")
	var you := Node3D.new(); you.add_to_group("player"); add_child(you)
	_at(30, 18.0)
	check(Day.plan("pema")[0] != "pema_wait", "nobody has asked yet")
	Game.set_flag("passenger_fed")
	check(Day.plan("pema")[0] == "pema_wait" and Mind.doing("pema") == "company", "she waits at the chautari until it is not dark any more")
	pema._be_there(); you.global_position = pema.global_position + Vector3(6, 0, 0)
	Game.set_flag("pema_walk")
	check(Day.plan("pema")[0] == "pema_wait", "until the first lamp burns")
	for i in 2:
		Game.set_flag("pema_lamp_%d" % (i + 1))
		var seconds := 0.0; var fast := 0.0
		var there := Day.spot("pema_light_%d" % (i + 1), people).origin
		you.global_position = pema.global_position + Vector3(6, 0, 0)
		while pema.global_position.distance_to(there) > 0.4 and seconds < 90.0: pema._think(0.05); seconds += 0.05; fast = maxf(fast, pema.speed)
		check(seconds < 60.0 and fast > 1.4, "to lamp %d in %.0f s, at %.1f m a second" % [i + 1, seconds, fast])
		var lamp: Array = Ground.world.paths[2 if i == 0 else 3][12 if i == 0 else 9]
		check(there.distance_to(Vector3(lamp[0], there.y, lamp[2])) < 1.5, "that is beside the lamp")
	Game.set_flag("pema_lamp_3"); Game.set_flag("done_dark")
	check(Day.plan("pema").slice(0, 2) == ["dolma", "home"], "and home"); Story.talk_changed.emit({})
	_at(31, 13.0); check(Day.plan("pema")[0] != "kitchen_side", "in the morning she has school")
	_at(31, 15.0); check(Mind.where("pema") == "kitchen_side", "in the afternoon she is in your kitchen")
	pema.place = ""; pema.steps = []; pema.show(); pema.global_position = Day.spot("beside_front_door", people).origin + Vector3(-6, 0, 0); you.global_position = pema.global_position
	var off := 0.0; var taken := 0.0; var house: Array = Ground.world.house; var on_stairs := 0
	while (pema.place != "kitchen_side" or not pema.steps.is_empty()) and taken < 120.0:
		pema._think(0.05); taken += 0.05
		var up: float = (house[2] - pema.global_position.z - 4.6) / 3.22                      # how far up a flight of stairs, tools/house_shell.py
		if absf(pema.global_position.x - house[0] - 6.53) > 0.1 or up < 0.0 or up > 1.0 or pema.speed < 0.5: continue
		var high: float = pema.global_position.y - house[1] - 0.5 - 2.9 * up; off = maxf(off, minf(absf(high), absf(high - 2.9))); on_stairs += 1
	check(taken < 90.0 and pema.pose == "fold" and pema.global_position.distance_to(Day.spot("kitchen_side", people).origin) < 0.2, "up the stairs in %.0f s, and folds" % taken)
	check(on_stairs > 50 and off < 0.25, "her feet are on the stairs, at worst %.2f m off" % off)
	_at(31, 18.0); check(Day.plan("pema")[0] == "dolma", "home before dark")
	Game.set_flag("momo_folded"); _at(32, 15.0)
	check(Day.plan("pema")[0] != "kitchen_side", "and after the momos her days are her own again")
	you.free()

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
## [doing, place, pose] for each quarter of an hour from 4 h to 4 h.
func _whole_day(day: int, them: Array = Mind.all.keys()) -> Dictionary:
	var all := {}
	for who: String in them: all[who] = []
	for quarter in range(16, 112):
		_at(day, quarter * 0.25)
		for who: String in them: all[who].append([Mind.doing(who)] + Day.plan(who).slice(0, 2) + [Mind.at_home(who), Mind.company(who)])
	return all
func _at(day: int, hour: float) -> void: Game.day = day + int(hour / 24.0); Game.hour = fmod(hour, 24.0)

func test_everybody_lives_a_whole_life() -> void:
	Game.set_flag("met_ram")
	for lit: int in [0, 5, 12, 24, 60, 108]:
		Game.lamps = range(1, lit + 1); Game.set_flag("bus_here", lit >= 72); Game.set_flag("bus_home", lit >= 72)      # until it comes they wait for it every afternoon
		var before := {}; var seen := 0                                      # how often Ram had company: he lives far up
		for day in range(5, 12):
			var least := {"sleep": 99.0, "work": 99.0, "eat": 99, "friend": 99}
			var changed := 0
			var lives := _whole_day(day, Mind.all.keys().filter(Day.lives_here))
			for who: String in lives:
				var life: Array = lives[who]; var child: bool = Mind.all[who].child
				var name := "%s on day %d with %d lamps" % [who, day, lit]
				var sleep := life.filter(func(q: Array) -> bool: return q[0] == "sleep" and q[3]).size() * 0.25
				var work := life.filter(func(q: Array) -> bool: return q[0] == "work" or child and q[0] == "play").size() * 0.25
				var friend := life.filter(func(q: Array) -> bool: return q[4].size() > 0).size()
				var meals := 0
				for i in range(1, life.size()): meals += int(life[i][0] == "eat" and life[i - 1][0] != "eat")
				check(sleep >= 7.0 and sleep <= 10.0, "%s sleeps %.2f h at home" % [name, sleep])
				check(meals >= 2, "%s eats %d times" % [name, meals])
				check(life.slice(46).any(func(q: Array) -> bool: return q[0] == "eat"), "%s goes to bed without supper" % name)
				check(work >= (3.0 if who == "idler" else 4.0) or day % 3 == 0 and who == "ram", "%s works %.2f h" % [name, work])
				if who == "ram": seen += int(friend > 3); continue
				check(friend > 0, "%s is with no friend" % name)
				least = {"sleep": minf(least.sleep, sleep), "work": minf(least.work, work), "eat": mini(least.eat, meals), "friend": mini(least.friend, friend)}
				changed += int(before.get(who) != life); before[who] = life
			check(changed > 20, "day %d is not like the day before: %d of %d changed" % [day, changed, Mind.all.size()])
			if day == 7: print("  %d lamps, day %d, whoever has least: %s" % [lit, day, least])
		check(seen >= 2, "Ram comes down to the others on %d of 7 days with %d lamps" % [seen, lit])
	Game.lamps = []

func test_ram_walks_down_and_home_again_by_day() -> void:
	var ram: Person = people.get_node("Ram")
	_at(6, 10.0); check(Mind.where("ram") not in Mind.SEATS.chautari.map(func(seat: Array) -> String: return seat[0]), "you meet him at the temple first")
	Game.set_flag("met_ram")
	for day: int in [6, 9]:
		_at(day, 6.0); ram.free_again(); ram._be_there()
		var hours := {}; var seat := ""
		while Game.hour < 19.5:
			Game.hour += 0.1 / 100.0; ram._think(0.1)
			if not ram.steps.is_empty(): continue
			if ram.place.begins_with("tables") or ram.place.begins_with("chautari"): hours.down = hours.get("down", Game.hour); hours.up = Game.hour; seat = ram.place
			elif hours.has("up") and ram.place.begins_with("porch_ram"): hours.home = hours.get("home", Game.hour)
		print("  day %d: %s %s" % [day, seat, hours])
		check(hours.get("down", 99.0) < 12.0 and hours.get("up", 0.0) > 12.9, "Ram sits an hour with the others on day %d: %s" % [day, hours])
		check(hours.get("home", 99.0) < 18.0, "and is home before dark: %s" % [hours])

func test_ram_waits_beside_the_bell() -> void:
	for beat: Array in [["", 10.0, false], ["saw_clapper", 10.0, true], ["saw_clapper", 5.5, false], ["saw_clapper", 19.5, false], ["bell_rung", 10.0, false]]:
		if beat[0]: Game.set_flag(beat[0])
		_at(5, beat[1])
		check((Day.plan("ram") == ["bell_side", "stand"]) == beat[2], "at %.1f h after %s: %s" % [beat[1], beat[0], Day.plan("ram")])
	_at(5, 10.0); Game.weather = "rain"
	check(Mind.roofed(Day.plan("ram")[0]), "and dry on the temple in the rain: %s" % [Day.plan("ram")])
	Game.weather = "clear"

func test_gopal_fishes_and_then_waits_for_passengers() -> void:
	for lit: int in [0, 12, 60]:
		Game.lamps = range(1, lit + 1)
		for day in range(5, 9):
			var life: Array = _whole_day(day, ["gopal"]).gopal; var places := life.map(func(q: Array) -> String: return q[1])
			var fishing := places.count("river_bench") * 0.25
			check(fishing >= 4.0 and places.slice(32).find("river_bench") < places.slice(32).find("bus_wait"), "he fishes %.2f h on day %d and then waits at the lane: %s" % [fishing, day, places])
			check(places.slice(33).count("river_bench") == 0, "nobody fishes after noon")
			check(life.slice(56, 70).any(func(q: Array) -> bool: return "nima" in q[4]), "his evening on day %d is with Nima" % day)
	Game.lamps = []
	_at(5, 9.0); Game.weather = "rain"; check(Day.plan("gopal") == ["river_bench", "fish"], "an angler stays in the rain"); Game.weather = "clear"
	for beat: Array in [["", 15.0, false], ["bagh_played", 15.0, true], ["bagh_played", 5.5, false], ["bagh_played", 18.6, false], ["passenger_fed", 15.0, false]]:
		if beat[0]: Game.set_flag(beat[0])
		_at(5, beat[1])
		check((Day.plan("gopal") == ["river_bench", "fish"]) == beat[2], "at %.1f h after %s: %s" % [beat[1], beat[0], Day.plan("gopal")])

func test_nobody_sees_gopal_jump() -> void:
	var gopal: Person = people.get_node("Gopal"); var bench := Day.spot("river_bench", people).origin
	var you := _you(bench + Vector3(0.6, 0, 2.4), bench)
	_at(6, 4.5); gopal.free_again(); gopal._be_there()
	var hours := {}
	while Game.hour < 15.0:
		Game.hour += 0.1 / 100.0
		var before := gopal.global_position; gopal._think(0.1)
		if minf(before.distance_to(you.global_position), gopal.global_position.distance_to(you.global_position)) < 100.0:
			check(before.distance_to(gopal.global_position) < 0.4, "no jump of %.1f m at %.2f h" % [before.distance_to(gopal.global_position), Game.hour])
			if gopal.place == "river_bench" and gopal.steps.is_empty(): hours.sits = hours.get("sits", Game.hour); hours.goes = Game.hour
	print("  %s, then %s at %s" % [hours, gopal.place, gopal.global_position])
	check(hours.get("sits", 99.0) < 8.0 and hours.get("goes", 0.0) > 11.99, "he sits there all morning: %s" % [hours])
	check(gopal.global_position.distance_to(bench) > 300.0, "and is up in the village after it")
	you.free()

## She waves at you, and in the middle of it the momo begin: from then on she stands where the story has put her.
func test_a_wave_does_not_undo_the_story() -> void:
	var pema: Person = people.get_node("Pema")
	pema.free_again(); pema.steps.clear(); pema.show(); pema.snap("fold"); pema.act("wave"); pema.borrowed = true
	pema.snap(pema.pose, pema.clock); check(pema._gesture > 0.0, "drawn at once, a wave goes on")
	pema.snap("stand")
	for i in 40: pema._think(0.1)
	check(pema.pose == "stand", "she stands, not %s" % pema.pose)
	pema.free_again()

## Five who live by themselves: a timetable, and the story in front of it. [flags, hour, who, where of, metres from there]
func test_five_by_themselves() -> void:
	for want: Array in [[[], 10, "rajan", Vector2(-90, 121), 4], [[], 18, "rajan", Vector2(-160, -40), 10], [["raced"], 10, "rajan", Vector2(-90, 121), 4], [["raced"], 18, "rajan", Vector2(640, 408), 6],
			[[], 10, "kamala", Vector2(-54, 176), 12], [["rice_days"], 10, "kamala", Vector2(-250, 340), 45], [["rice_days"], 18.5, "kamala", Vector2(-54, 176), 12],
			[[], 11, "anju", Vector2(-356, -70), 12], [["lamp_62"], 20, "anju", Vector2(-356, -70), 12], [["map_done"], 11, "anju", Vector2(527, -463), 6], [["map_done", "telescope_done"], 11, "anju", Vector2(-252, 66), 14], [["map_done", "telescope_done"], 19, "anju", Vector2(-119, 47), 5], [["map_done", "telescope_done"], 21, "anju", Vector2(-650, 70), 12],
			[[], 10, "lal", Vector2(-300, -560), 12], [["lal_ready"], 10, "lal", Vector2(-330, -640), 14], [["lal_ready", "lal_honey"], 10, "lal", Vector2(-300, -560), 12],
			[[], 10, "tashi", Vector2(-190, -790), 16], [[], 19, "tashi", Vector2(-400, -760), 10], [["saw_shell"], 10, "tashi", Vector2(-400, -760), 10], [["saw_shell", "tashi_told"], 10, "tashi", Vector2(-190, -790), 16]]:
		Game.reset(); Game.day = 5; Game.hour = want[1]
		for flag: String in want[0]:
			if flag == "lamp_62": Game.lamps = [62]
			else: Game.set_flag(flag)
		var one: Person = people.get_node((want[2] as String).capitalize()); one.free_again(); one._be_there()
		var off := Vector2(one.global_position.x, one.global_position.z).distance_to(want[3])
		check(one.visible and off < want[4], "%s with %s at %.1f h is %.0f m from where they should be, at %s" % [want[2], want[0], want[1], off, one.place])
	Game.reset(); Game.hour = 10.0; check(Story.holds("at:rajan:race_start"), "the story finds him at the start"); Game.set_flag("raced"); Game.hour = 18.0; check(Story.holds("at:rajan:bus_bench"), "and on his bench")
	for who: String in ["rajan", "kamala", "anju", "lal", "tashi"]:
		check(not Mind.all.has(who), who + " costs the others no thought"); Game.reset(); var done := {}
		for weather: String in ["clear", "rain"]:
			Game.weather = weather
			for quarter in 96: Game.hour = quarter / 4.0; var plan := Day.plan(who); done[Mind.doing(who)] = true; check(people.has_node("Places/" + plan[0]), "%s has a place %s" % [who, plan[0]])
		for what: String in ["work", "eat", "rest", "shelter", "sleep"]: check(done.has(what) and (what == "sleep" or Story.life[who].has(what)), "%s can %s and has a word for it" % [who, what])

## What the race asks of him: along the line, as fast as it wishes, on the ground, and then back into his day with his bicycle.
## Four of Tashi's sheep ran off: they stand round the pasture until you call them, then they walk home by themselves.
func test_the_sheep_come_home() -> void:
	var pen := Vector3(-190, 0, -790); var flat := func(at: Vector3) -> float: return Vector2(at.x - pen.x, at.z - pen.z).length()
	var you := Node3D.new(); you.add_to_group("player"); add_child(you); Game.hour = 10.0
	var lost: Array = range(1, 5).map(func(i: int) -> Sheep: return people.get_node("Lost_sheep%d" % i))
	for one: Sheep in lost: one._think(0.1); check(not one.visible, "nobody misses %s before Tashi tells" % one.name)
	Game.set_flag("sheep_lost")
	for one: Sheep in lost:
		you.global_position = Day.spot("lost_sheep_%d" % one.number, people).origin + Vector3(8, 0, 0)
		for i in 5: one._think(0.1)
		check(one.visible and flat.call(one.global_position) > 60.0 and flat.call(one.global_position) < 160.0, "%s stands %.0f m from the pen" % [one.name, flat.call(one.global_position)])
		check(one.get_node("Use").id == "sheep_%d" % one.number, "you can call " + one.name)
		Game.set_flag("called_sheep_%d" % one.number)
		var from := one.global_position; var steep := 0.0; one._think(0.1); check(one.global_position.distance_to(from) < 0.1, "it lifts its head first")
		for i in 1400:
			one._think(0.1); you.global_position = one.global_position + Vector3(12, 0, 0)
			steep = maxf(steep, 1.0 - Ground.normal(one.global_position.x, one.global_position.z).y)
			if one.global_position.distance_to(one.home) < 1.0: break
		check(flat.call(one.global_position) < 32.0 and steep < 0.3, "%s is in the pen, %.0f m from it, at worst %.2f steep" % [one.name, flat.call(one.global_position), steep])
	Game.flags.erase("called_sheep_2"); you.global_position = pen + Vector3(900, 0, 0); lost[1]._think(0.1); Game.set_flag("called_sheep_2"); lost[1]._think(0.1)
	check(flat.call(lost[1].global_position) < 32.0, "it is there at once when nobody is near to see it walk")
	you.free()

func test_rajan_rides() -> void:
	Game.day = 5; Game.hour = 10.0; Game.set_flag("passenger_fed")
	var him: Person = people.get_node("Rajan"); him.free_again(); him._be_there()
	check(him.bike.global_position.distance_to(him.global_position) < 1.2, "his bicycle stands beside him")
	var line := PackedVector3Array(); for i in range(226, 170, -1): var p: Array = Ground.world.roads.valley[i]; line.append(Vector3(p[0], p[1], p[2]))
	var long := _long(line)
	him.ride(line)
	check(him.borrowed and him.ridden == 0.0 and Vector2(him.global_position.x - line[0].x, him.global_position.z - line[0].z).length() < 0.6 and (-him.global_basis.z).dot((line[1] - line[0]).normalized()) > 0.95, "he waits on the line and looks along it")
	check(him.collision_layer == 0, "you cannot ride into him")
	him.wish = 0.0; for i in 60: him._think(1.0 / 60.0)
	check(him.ridden == 0.0 and him.pose == "astride", "and waits for the count")
	him.wish = 7.0; var turned := 0.0; var worst := 0.0; var most := 0.0; var time := 0.0
	while him.ridden < long and time < 120.0:
		var before := him.rotation.y; var at := him.global_position
		him._think(1.0 / 60.0); him._animate(1.0 / 60.0); time += 1.0 / 60.0
		turned = maxf(turned, absf(angle_difference(before, him.rotation.y))); worst = maxf(worst, absf(him.global_position.y - Ways.height(him.global_position.x, him.global_position.z))); most = maxf(most, at.distance_to(him.global_position))
	check(time > long / 7.0 and time < long / 7.0 + 5.0, "at the speed that was wished: %.1f s for %.0f m" % [time, long])
	check(worst < 0.25 and turned < 0.12 and most < 0.16, "on the ground (%.2f m), without jerks (%.2f, %.2f m)" % [worst, turned, most])
	him._think(0.1); check(him.speed == 0.0 and absf(him.ridden - long) < 0.01, "he stops at the end")
	him._motion(0.016); var grip: Vector3 = him.bones.global_transform * (him._hand(1) * (Person.FIST * him._unit())); check(grip.distance_to(him.bike.get_node("Handle").global_transform * Vector3(0.28, 0.18, 0.16)) < 0.06, "his hand is on the handlebar, %.2f m off" % grip.distance_to(him.bike.get_node("Handle").global_transform * Vector3(0.28, 0.18, 0.16)))
	him.free_again(); check(him.collision_layer == 2 and him.rotation.x == 0.0 and him.rotation.z == 0.0, "on his own feet again")
	for i in 6000:
		him._think(0.05)
		if him.place == "race_start" and him._line.is_empty() and him.steps.is_empty(): break
	check(him.global_position.distance_to(Day.spot("race_start", people).origin) < 0.5 and him.bike.global_position.distance_to(him.global_position) < 1.2, "and he rides back to where he waits, %.1f m, %s" % [him.global_position.distance_to(Day.spot("race_start", people).origin), him.pose])

func test_one_seat_one_person_and_a_full_market() -> void:
	for lit: int in [0, 7, 12, 60]:
		Game.lamps = range(1, lit + 1)
		for weather: String in ["clear", "rain"]:
			Game.weather = weather
			for day in range(5, 10):
				for quarter in range(16, 96):
					_at(day, quarter * 0.25)
					var taken := {}; var market := 0
					for who: String in Mind.all:
						var plan := Day.plan(who)
						if plan[0] in ["road", "lane"] or plan[1] == "home": continue
						check(not taken.has(plan[0]), "%s and %s both have %s on day %d at %.2f in %s" % [who, taken.get(plan[0]), plan[0], day, Game.hour, weather])
						taken[plan[0]] = who
						market += int(Mind.at[plan[0]].distance_to(Day.spot("market", people).origin) < 14.0)
						check(Day.stands(plan[0]), "%s goes to %s, which is not there with %d lamps" % [who, plan[0], lit])
						if weather == "rain": check(not plan[1] in ["nap", "lie"] or Mind.roofed(plan[0]), "%s naps in the rain at %s" % [who, plan[0]])
						if weather == "rain": check(not plan[0].begins_with("tables_stool"), "%s sits outside the cloth in the rain" % who)
					if Market.open():
						for stall: String in ["sell", "seeds", "animals", "greens", "snacks"]: check(taken.has("stall_" + stall), "nobody sells %s on day %d at %.2f in %s" % [stall, day, Game.hour, weather])
					if quarter == 44: check(market >= 8 or weather == "rain", "%d people at the market at 11 h on day %d with %d lamps" % [market, day, lit])
	Game.weather = "clear"; Game.lamps = []

func test_the_evening_fire_draws_them() -> void:
	var seats: Array = range(1, 9).map(func(i: int) -> String: return "evening_fire_%d" % i)
	for lit: int in [11, 12]:
		Game.lamps = range(1, lit + 1)
		var most := []
		for day in range(5, 12):
			var here := {}
			for quarter in range(16, 112):
				_at(day, quarter * 0.25)
				var there: Array = Mind.all.keys().filter(func(who: String) -> bool: return Mind.where(who) in seats)
				if there: here[quarter] = there.size()
				check(there.is_empty() or (lit == 12 and quarter >= 69 and quarter < 82), "%s at a fire that does not burn: %d lamps, %.2f h" % [there, lit, quarter * 0.25])
			most.append(here.values().max() if here else 0)
		print("  %d lamps: at most %s round the fire" % [lit, most])
		if lit == 12: check(most.min() >= 3 and most.max() <= 7, "a fire for more than two, and your seat stays free")
	Game.lamps = []; _at(6, 19.0); Mind.doing("maya")
	Game.lamps = range(1, 13)                                               # another story is loaded, at the same hour
	check(Mind.all.keys().any(func(who: String) -> bool: return Mind.where(who) in seats), "they sit there at once after loading")
	Game.lamps = []

## Seen from the lane: people outdoors, not in the dark of the porch, and somebody who walks by.
func test_the_lane_is_alive() -> void:
	Game.lamps = range(1, 25)
	var middle := Vector2(-118, 26); var least := {}
	for day in range(5, 12):
		for quarter in range(26, 77):
			_at(day, quarter * 0.25)
			var outside := 0; var walk := 0
			for who: String in Mind.all:
				var plan := Day.plan(who); var where: String = plan[0]
				if plan[1] == "home" or where == "road" or Mind._quarter < Mind.all[who].there - 1: continue      # in the last quarter of an hour of the way they are in sight as well
				walk += int(where == "lane" and Mind._quarter >= Mind.all[who].there)
				if where.begins_with("porch_") or where in ["tea_shop", "tea_counter", "tea_counter_1"] or where.begins_with("tea_bench"): continue
				outside += int(Vector2(Mind.all[who].at.x, Mind.all[who].at.z).distance_to(middle) < 35.0)
			var tea := quarter >= 62 and quarter < 68
			var hour := quarter / 4; var before: Array = least.get(hour, [99, 99])
			least[hour] = [mini(before[0], outside), mini(before[1], walk)]
			check(outside >= (7 if tea else 4), "only %d people outdoors on day %d at %.2f h" % [outside, day, quarter * 0.25])
			check(walk >= 2, "only %d walk along the lane on day %d at %.2f h" % [walk, day, quarter * 0.25])
	print("  each hour, at least so many outdoors and walking: ", least)
	_at(6, 10.0)                                                          # and they really walk, on the road itself
	for one: Person in people.villagers: one._be_there()
	var line: Array = Ground.world.roads.valley; var two := 0
	for i in 240:
		var walk := 0
		for one: Person in people.villagers:
			if one.place != "lane": continue
			one._think(0.25)
			var off := 1e9
			for p: Array in line: off = minf(off, Vector2(p[0], p[2]).distance_to(Vector2(one.global_position.x, one.global_position.z)))
			check(off < 2.2, "%s is %.1f m beside the road" % [one.who, off])
			walk += int(one.speed > 0.5)
		two += int(walk >= 2)
	print("  at 10 h two or more walk at the same time in %d of 240 moments" % two)
	check(two > 200, "they walk")
	Game.lamps = []

func test_nobody_walks_through_the_tables() -> void:
	var a: Vector3 = Day.spot("tables_2", people).origin; var along: Vector3 = (Day.spot("tables_1", people).origin - a).normalized()
	var across := along.cross(Vector3.UP); var middle := Vector3.ZERO
	for i in 4: middle += Day.spot("tables_%d" % (i + 1), people).origin * 0.25
	for place: String in Mind.at:
		if not place.begins_with("tables_"): continue
		var seat := Day.spot(place, people).origin
		for from: String in ["tea_shop", "chautari", "market"]:
			var into := Day.doors(place, people); var start := Day.spot(from, people).origin
			var way := PackedVector3Array([start]) + Ways.route(start, into[0] if into.size() else seat) + into.slice(1) + PackedVector3Array([seat])
			for i in range(1, way.size()):
				for part in 41:
					var p := way[i - 1].lerp(way[i], part / 40.0); var off := p - middle
					var beside := absf(off.dot(across)); var length := absf(off.dot(along))
					check(beside > 0.5 or length > 1.6, "from %s to %s right through the table" % [from, place])
					check(beside < 0.8 or beside > 1.2 or length > 1.6 or Vector2(p.x - seat.x, p.z - seat.z).length() < 0.6, "from %s to %s through a bench" % [from, place])
					for other: String in Mind.at: check(not other.begins_with("tables_") or other == place or Vector2(p.x - Mind.at[other].x, p.z - Mind.at[other].z).length() > 0.45, "from %s to %s over %s" % [from, place, other])

func test_families_come_back() -> void:
	Game.lamps = range(1, 20)
	for one: Person in people.villagers: one._be_there()
	for quarter in range(16, 96):
		_at(6, quarter * 0.25)
		check(Mind.doing("homecomer") == "sleep" and not Mind.at_home("aunt") and not Mind.up("empty1"), "nobody lives there yet at %.2f" % Game.hour)
	_at(6, 12.0)
	var others: Array = Mind.all.keys().filter(func(who: String) -> bool: return Day.lives_here(who))
	var were := others.map(func(who: String) -> Array: return Day.plan(who))
	Game.lamps = range(1, 21)                                               # the 20th lamp burns
	check(others.map(func(who: String) -> Array: return Day.plan(who)) == were, "nobody else jumps up")
	_at(6, 12.25)
	check(Mind.up("empty1") and not Mind.up("empty2"), "a quarter of an hour later the first house is awake")
	var aunt: Person = people.get_node("Aunt")
	check(not aunt.visible, "she is not there yet")
	for i in 40: aunt._think(0.5)
	check(aunt.visible, "she comes out of the door")
	Game.lamps = range(1, 20); check(not Mind.up("empty1"), "an older story: nobody")
	Game.lamps = []

func test_home_is_behind_a_door() -> void:
	for who: String in Mind.all: check(people.has_node("Places/" + Mind.all[who].home), "%s has a door" % who)
	Game.day = 6
	for i in 1000:                                                         # Hari goes home to bed, and you watch
		Game.hour = 17.0 + i * 0.01
		if Mind.doing("hari") == "sleep": break
	var hari: Person = people.get_node("Hari"); var home := Day.spot("hari", people)
	hari._be_there(); hari.show(); hari.place = "porch_hari_1"; hari._put(Day.spot("porch_hari_1", people))
	var you := _you(home.origin - home.basis.z * -6.0, home.origin)
	for i in 400:
		hari._think(0.05)
		if hari.steps.is_empty() and hari.place == "hari": break
	check(hari.global_position.distance_to(home.origin) < 0.5, "he goes to his door")
	check(hari.visible, "you see him go in")
	hari._waits = -1.0
	for i in 12: hari._think(0.1); await get_tree().create_timer(0.1).timeout
	check(not hari.visible, "and then he is inside")
	you.free()

func test_nobody_stands_unseen_in_the_door() -> void:
	var bir: Person = people.get_node("Bir")
	var ask := PhysicsRayQueryParameters3D.new(); ask.collide_with_areas = true; ask.collision_mask = 2 | 4
	var hit := func(hour: float) -> bool:
		_at(6, hour); bir._be_there()
		for i in 3: await get_tree().physics_frame
		ask.from = bir.global_position + Vector3(2, 1, 0); ask.to = bir.global_position + Vector3(0, 1, 0)
		var found := people.get_world_3d().direct_space_state.intersect_ray(ask)
		return not found.is_empty() and (found.collider == bir or bir.is_ancestor_of(found.collider))
	check(await hit.call(9.0), "at work you can talk to him")
	check(not await hit.call(23.5) and not bir.visible, "asleep he does not block his own door")
	check(await hit.call(9.0), "and in the morning you can again")

func test_the_same_day_gives_the_same_people_in_the_same_places() -> void:
	var first := _whole_day(6)
	for quarter: int in [92, 40, 61, 60, 20, 111]:                          # jumps to and fro, as when you sleep and load
		_at(9, 13.0); Mind.doing("maya")
		_at(6, quarter * 0.25)
		for who: String in Mind.all: check(Day.plan(who)[0] == first[who][quarter - 16][1] and Mind.doing(who) == first[who][quarter - 16][0], "%s at %.2f is as before" % [who, quarter * 0.25])

func test_a_whole_night_is_quick() -> void:
	const QUIET := 9.0                                                        # milliseconds for the fixed work below while nothing else runs
	var all := []; var same := 1 << 40
	for day in range(5, 25):
		var best := 1 << 40
		for run in 3:                                                         # this computer does other things too
			var s := Time.get_ticks_usec(); for i in 50000: hash([i, "maya"])
			same = mini(same, Time.get_ticks_usec() - s)
			_at(day - 1, 21.0); Mind.doing("maya")
			_at(day, 23.9)                                                    # more than any night: a whole day and evening
			var t := Time.get_ticks_usec(); Mind.doing("maya"); best = mini(best, Time.get_ticks_usec() - t)
		all.append(best)
	all.sort()
	print("  a whole day at once: %.1f ms, at worst %.1f" % [all[10] / 1000.0, all[-1] / 1000.0])
	var quarters := []; var again := []
	for quarter in range(16, 96):
		_at(26, quarter * 0.25)
		var t := Time.get_ticks_usec(); Mind.doing("maya"); quarters.append(Time.get_ticks_usec() - t)
		t = Time.get_ticks_usec(); for i in 100: Mind.doing("maya")
		again.append((Time.get_ticks_usec() - t) / 100.0)
	quarters.sort(); again.sort()
	print("  a quarter of an hour: %.2f ms, at worst %.2f; asked again: %.4f ms" % [quarters[40] / 1000.0, quarters[-1] / 1000.0, again[40] / 1000.0])
	var busy := maxf(1.0, same / 1000.0 / QUIET)                              # how much slower than usual everything is just now
	print("  the same work every time: %.2f ms" % (same / 1000.0))
	check(all[0] < 30000 * busy, "a whole day takes %.1f ms, with everything %.1f times slower than usual" % [all[0] / 1000.0, busy])

func test_what_others_ask_the_mind() -> void:
	_at(5, 23.5)
	for home: String in ["tea", "hari", "n1"]: check(not Mind.up(home), home + " sleeps at half past eleven")
	check(Mind.doing("maya") == "sleep" and Mind.at_home("maya"), "Maya sleeps at home")
	_at(5, 12.0)
	check(Mind.up("tea") and Mind.up("n3") and not Mind.at_home("maya"), "at noon everybody is awake")
	_at(6, 11.0)
	check(Mind.doing("nima") == "work", "Nima is at school")
	Game.set_flag("path_open")
	check(Mind.doing("bir") == "work" and Day.plan("bir")[0] == "path_work", "the story comes first: Bir mends the path")
	Game.set_flag("guests")
	check(Mind.doing("maya") == "company" and not Mind.at_home("maya"), "Maya sits by your fire")
	Game.flags = {}; Game.weather = "rain"
	var wet: Array = Mind.all.keys().filter(func(who: String) -> bool: return Mind.doing(who) == "shelter")
	check(wet.size() > 1, "some run for a roof at once: %s" % [wet])
	for who: String in wet: check(Mind.roofed(Day.plan(who)[0]), "%s stands dry at %s" % [who, Day.plan(who)[0]])
	Game.weather = "clear"
	for who: String in wet: check(Mind.doing(who) != "shelter", who + " comes out again")

func _you(at: Vector3, to: Vector3) -> Node3D:
	var you := Node3D.new(); you.add_to_group("player"); add_child(you); you.global_position = at
	var eye := Camera3D.new(); you.add_child(eye); eye.position.y = 1.6; eye.make_current(); eye.look_at(to + Vector3.UP * 1.2)
	return you

func test_friends_take_turns_and_look_at_each_other() -> void:
	var pair := []
	for quarter in range(40, 460):                                         # the first two who sit or stand together
		_at(6, quarter * 0.25)
		for who: String in Mind.all:
			if Mind.doing(who) != "company" or Mind.at_home(who): continue
			var near: Array = Mind.all.keys().filter(func(one: String) -> bool: return Mind.where(one) != "road" and Mind.at[Mind.where(one)].distance_to(Mind.at[Mind.where(who)]) < 3.5)
			near.erase(who)
			if near.size() == 1 and near[0] in Mind.company(who) and Mind.doing(near[0]) in ["company", "rest", "play"] and not Day.plan(near[0])[1] in ["nap", "lie"]: pair = [who, near[0]]
			if pair: break
		if pair: break
	check(pair.size() == 2, "two friends meet")
	if pair.is_empty(): return
	var a: Person = people.get_node(pair[0].capitalize()); var b: Person = people.get_node(pair[1].capitalize())
	for one: Person in people.villagers: one._be_there()
	var you := _you(a.global_position + Vector3(4, 0, 0), a.global_position)
	var spoke := {a: 0, b: 0}; var both := 0; var looks := 0
	for i in 800:
		people._now += 0.05
		for one: Person in [a, b]: one.far = 4.0; one._think(0.05); one._animate(0.05)
		var open := [a, b].map(func(one: Person) -> bool: return one.bones.get_bone_pose_scale(one.part.mouth).y > 0.3)
		spoke[a] += int(open[0]); spoke[b] += int(open[1]); both += int(open[0] and open[1])
		looks += int(a.look_at_point != null and (a.look_at_point as Vector3).distance_to(b.global_position + Vector3.UP) < 1.0)
	print("  %s and %s at %s: %d and %d of 800, both %d" % [a.who, b.who, a.place, spoke[a], spoke[b], both])
	check(spoke[a] > 60 and spoke[b] > 60, "both have something to say")
	check(both < 40, "but not at the same time: %d" % both)
	check(looks > 300, "they look at each other: %d of 800" % looks)
	you.free()

func test_whoever_knows_you_greets_you_once_a_day() -> void:
	_at(6, 11.0)
	var bir: Person = people.get_node("Bir")
	var greetings := func() -> int:
		var count := 0; var before := false
		for i in 400:
			bir._think(0.05); var now := bir.pose.begins_with("namaste"); count += int(now and not before); before = now
		return count
	bir._be_there()
	var you := _you(bir.global_position + Vector3(20, 0, 0), bir.global_position)
	Game.set_flag("met_bir")
	check(greetings.call() == 0, "not from 20 m")
	you.global_position = bir.global_position + Vector3(3, 0, 0)
	check(greetings.call() == 1, "a namaste when you come near")
	check(greetings.call() == 0, "but only one a day")
	_at(7, 11.0); bir._be_there(); Game.flags = {}
	you.global_position = bir.global_position + Vector3(3, 0, 0)
	check(greetings.call() == 0, "and none from somebody you never met")
	Game.set_flag("met_bir")
	check(greetings.call() == 1, "the next day again")
	you.free()

func test_a_new_lamp_is_looked_at() -> void:
	_at(6, 12.0)
	for one: Person in people.villagers: one._be_there()
	var lamp := Vector3(-121.3, 61.0, 22.8)                                 # number 25, beside the tea shop
	Game.light(25)
	var came: Array = people.villagers.filter(func(one: Person) -> bool: return one._called > 0.0)
	check(came.size() > 0 and came.size() <= 4, "%d come to look" % came.size())
	for one: Person in came: check(one.global_position.distance_to(lamp) < 62.0, one.who + " was near")
	for i in 3000:
		for one: Person in came: if one._called > 0.0: one._think(0.05)
		if i == 1200: for one: Person in came: check(Vector2(one.global_position.x - lamp.x, one.global_position.z - lamp.z).length() < 4.0, "%s stands at the lamp, not %.0f m away" % [one.who, one.global_position.distance_to(lamp)])
	for one: Person in came: check(one._called <= 0.0, one.who + " goes back to what they did")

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

func test_the_village_comes_together() -> void:
	for feast: Array in [["holi_day", 12.0, "holi_", 12], ["rice_days", 10.0, "rice_", 8], ["eve_ready", 17.5, "eve_", 17], ["tihar_night", 18.5, "open_", 17], ["sixth_ready", 10.0, "sixth_", 17]]:
		Game.reset(); Game.day = 40; Game.lamps = range(1, 108); Game.set_flag(feast[0])
		for hour: float in [6.0, 23.0]:
			Game.hour = hour
			for who: String in Day.people: check(feast[0] in ["eve_ready", "tihar_night"] and hour > 12.0 or not Day.plan(who)[0].begins_with(feast[2]), "%s is not at the feast at %d h: %s" % [who, hour, feast[0]])
		Game.hour = feast[1]
		var there := {}
		for one: Person in people.villagers:
			var plan := Day.plan(one.who)
			if not plan[0].begins_with(feast[2]): continue
			var spot := Day.spot(plan[0], people)
			for other: String in there: check(there[other].distance_to(spot.origin) > 0.55, "%s and %s have room at %s: %.2f m" % [other, one.who, feast[0], there[other].distance_to(spot.origin)])
			there[one.who] = spot.origin
			check(one.poses.has(plan[1]), "%s knows how to %s" % [one.who, plan[1]])
			if feast[2] in ["holi_", "sixth_"]: check(absf(spot.origin.y - Ways.height(spot.origin.x, spot.origin.z)) < 0.1, "%s stands on the ground" % one.who)
			var doing := Mind.doing(one.who)
			if one.who in Story.life: check(doing in Story.life[one.who], "%s has something to say while %s: %s" % [one.who, feast[0], doing])
		check(there.size() == feast[3], "%d people come when %s: %s" % [there.size(), feast[0], there.keys()])
	Game.reset()

func test_colour_stays_until_the_next_morning() -> void:
	var bir: Person = people.get_node("Bir"); var ram: Person = people.get_node("Ram")
	var much := func(who: Person) -> float: return maxf(who._shape.get_instance_shader_parameter("powder_1").a, who._shape.get_instance_shader_parameter("powder_2").a) if who._coloured else 0.0
	Game.day = 30; Game.set_flag("holi_day"); Game.hour = 12.0; bir._be_there(); ram._be_there()
	check(bir._coloured == 0 and ram._coloured == 30, "the nine are clean when you come, the others are not")
	Game.set_flag("painted_bir"); bir.splash(Color.RED); await get_tree().create_timer(0.4).timeout
	check(much.call(bir) == 1.0 and much.call(ram) == 1.0, "one sees it: %s" % much.call(bir))
	Game.set_flag("holi_day", false); Game.hour = 23.0; bir._wear(); check(bir._coloured == 30, "they go to bed with it")
	Game.day = 31; Game.hour = 7.0; bir._be_there(); ram._be_there()
	check(bir._coloured == 0 and ram._coloured == 0 and bir._shape.get_instance_shader_parameter("powder_1").a + bir._shape.get_instance_shader_parameter("powder_2").a == 0.0, "and the next morning it is gone")
	Game.set_flag("tihar"); bir._wear(); check(bir.bones.get_node("garland").visible, "marigolds")
	Game.set_flag("tihar", false); bir._wear(); check(not bir.bones.get_node("garland").visible, "and none after Tihar")

## The bus: some wait, then it is there and those who come home get off, stand with their people, and go home with their bags.
func test_the_bus_brings_them_home() -> void:
	const HOME := ["kiran", "pasang", "sandeep", "suman", "sagar", "nirmala", "sunita"]
	var you := _you(Vector3(-84, 52, 122), Vector3(-93, 53, 123)); var is_at := func(who: String) -> bool: var one: Person = people.get_node(who.capitalize()); return one.visible and one.place == "bus_" + who and one.steps.is_empty()
	Game.day = 40; Game.lamps = range(1, 73); Game.hour = 15.2; Game.loaded.emit()
	for who: String in HOME: check(not people.get_node(who.capitalize()).visible, who + " is not here yet")
	for who: String in ["nima", "hari", "dolma", "maya"]: check(people.get_node(who.capitalize()).place == "stop_" + who, who + " waits at the stop")
	check(not people.get_node("Gopal").visible, "Gopal is away with the bus")
	Game.set_flag("bus_coming"); _think_all(3.0); Game.set_flag("bus_here"); var after := 0.0
	while after < 60.0 and not (HOME + ["gopal", "nima", "maya", "hari", "dolma"]).all(is_at): _think_all(1.0); after += 1.0
	print("  all twelve stand together after %d s" % after)
	check(after < 25.0, "they get off quickly: %s" % [(HOME + ["gopal", "nima", "maya", "hari", "dolma"]).filter(func(w: String) -> bool: return not is_at.call(w))])
	for who: String in HOME: check(people.get_node(who.capitalize()).pose == "bag", who + " has a bag")
	Game.set_flag("bus_home"); _think_all(12.0);
	for who: String in ["kiran", "pasang", "sandeep"]: check(people.get_node(who.capitalize()).carrying == "bag" and not people.get_node(who.capitalize()).steps.is_empty(), who + " carries it home")
	Game.hour = 12.0; Game.loaded.emit(); check(people.get_node("Kiran").place == "kiran_wheel" and people.get_node("Nirmala").place == "road", "and from now on they live here")
	Game.hour = 23.0; Game.loaded.emit(); for who: String in HOME: check(not people.get_node(who.capitalize()).visible, who + " sleeps")
	you.free(); Game.reset(); Game.loaded.emit()

func _think_all(seconds: float) -> void:
	for i in int(seconds * 10.0):
		for one: Person in people.villagers: one._think(0.1)

## Round everything that is yours there is room to walk: no wall, no bench, no fence, and for the ducks water. Last, because it lets the physics run, and test_the_road_is_alive wants none.
func test_your_animals_walk_through_nothing() -> void:
	var farm: Node3D = load("res://scenes/farm.tscn").instantiate(); farm.get_node("field").free(); add_child(farm)
	var house: Node3D = load("res://scenes/house.tscn").instantiate(); house.position = Vector3(324.5, 80.91, 116.5); add_child(house)
	for i in 3: await get_tree().physics_frame
	var space := people.get_world_3d().direct_space_state; var ball := SphereShape3D.new(); ball.radius = 0.3; var ask := PhysicsShapeQueryParameters3D.new(); ask.shape = ball; ask.collision_mask = 1
	var many := 0
	for one: Node in people.get_children():
		if one is not Beast or one.owned == "" or one.lamp or one.young: continue
		many += 1
		for ring in 5: for i in 16:
			var at: Vector3 = one.home + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 16) * (one.roams + (0.0 if one.swims else one._room())) * ring / 4.0
			if one.swims: check(Ground.water_depth(at.x, at.z) > 0.1, "%s swims on land at %s" % [one.name, at]); continue
			ask.transform.origin = Vector3(at.x, Ground.height(at.x, at.z) + 0.5, at.z)
			var hit := space.intersect_shape(ask, 1); check(hit.is_empty(), "%s would walk through %s at %s" % [one.name, hit[0].collider.get_path() if hit else "", at])
			check(at.x > 324.0 or at.z > 103.0, "%s eats your field at %s" % [one.name, at])
	check(many == 15, "%d animals can be yours" % many); farm.free(); house.free()
