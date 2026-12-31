extends Node
## Vegetable beds and the hours of the village. Run: "$GODOT" --headless --path . res://tests/bed_test.tscn

const Bed := preload("res://scripts/village/bed.gd")
const Village := preload("res://scripts/village/village.gd")
var failed := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		printerr("  FAILED: ", what)

func bed(id := "bed_3") -> Bed:
	var b := Bed.new()
	b.id = id
	add_child(b)
	return b

## clears, digs and plants
func planted(crop: String) -> Bed:
	Game.give("seed_" + crop)
	var b := bed()
	for i in 3: b.use()
	return b

func _ready() -> void:
	Game.save_path = "user://bed_test_save"
	var count := 0
	for method in get_method_list():
		if method.name.begins_with("test_"):
			Game.reset(); Game.hour = 8.0
			print(method.name)
			await call(method.name)
			for child in get_children(): child.free()
			count += 1
	for ending in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(Game.save_path + ending)
	print("%d tests, %d failed" % [count, failed])
	get_tree().quit(1 if failed else 0)

func test_the_steps_of_a_bed() -> void:
	var b := bed()
	check(b.prompt == "Clear the weeds", "overgrown at first, not " + b.prompt)
	b.use(); check(b.prompt == "Dig", "then dig, not " + b.prompt)
	b.use(); check(b.prompt == "Needs seeds", "no seeds in the pocket, not " + b.prompt)
	b.use(); check(b.state().crop == "", "nothing is planted without seeds")
	Game.give("seed_radish", 2)
	check(b.prompt.begins_with("Plant radishes"), "the prompt notices new seeds, not " + b.prompt)
	b.use(); check(b.state().crop == "radish" and Game.count("seed_radish") == 1, "one seed is used")
	check(b.prompt == "Water", "a planted bed is thirsty, not " + b.prompt)
	b.use(); check(b.state().watered and b.rests() and b.prompt == "Radishes, ripe in 2 days", "a wet bed asks for nothing, not " + b.prompt)

func test_the_story_can_count_it() -> void:
	var b := planted("potato"); b.use()
	check(Game.flags["bed_3"].crop == "potato" and Game.flags["bed_3"].watered == true, "the flag has the keys the story reads")

func test_it_plants_what_you_have_most_of() -> void:
	Game.give("seed_radish", 1); Game.give("seed_maize", 3)
	var b := bed()
	for i in 3: b.use()
	check(b.state().crop == "maize", "maize, there is more of it")

func test_it_grows_by_the_day() -> void:
	var b := planted("radish"); b.use()
	check(b.grown() == 0.0, "nothing yet")
	Game.pass_time(24.0); check(is_equal_approx(b.grown(), 0.5), "half way after one wet day, not %s" % b.grown())
	b.tick(); check(b.prompt == "Water", "dry again after a day, not " + b.prompt)
	b.use(); Game.pass_time(24.0); b.tick()
	check(b.grown() == 1.0 and b.prompt == "Pick radishes", "ripe after two days, not %s %s" % [b.grown(), b.prompt])
	b.use(); check(Game.count("radish") == 5 and b.prompt == "Dig" and b.state().crop == "", "five radishes, and the bed is free")

func test_dry_soil_is_slow_but_never_kills() -> void:
	var b := planted("radish")
	Game.pass_time(24.0); check(b.grown() > 0.05 and b.grown() < 0.3, "slow without water, not %s" % b.grown())
	Game.pass_time(24.0 * 20); check(b.grown() == 1.0, "ripe in the end")

func test_it_can_wait_for_you() -> void:
	var b := planted("chilli"); b.use(); Game.pass_time(24.0 * 30); b.tick()
	check(b.prompt == "Pick chillies", "ripe crops wait")

func test_rain_waters_everything() -> void:
	var b := planted("radish"); Game.weather = "rain"
	check(b.state().watered and b.rests(), "rain waters a dry bed")
	Game.pass_time(36.0); b.tick()
	check(b.state().watered and is_equal_approx(b.grown(), 0.75), "it grows all through a long rain, not %s" % b.grown())
	Game.weather = "clear"; Game.pass_time(23.0); b.tick(); check(b.state().watered, "still damp a day later")
	Game.pass_time(2.0); b.tick(); check(not b.state().watered, "then dry")

func test_clock_set_back_does_no_harm() -> void:
	var b := planted("radish"); b.use(); Game.pass_time(12.0); var before := b.grown(); b.tick()
	Game.hour -= 2.0; b.tick(); check(b.grown() >= before - 0.05 and b.grown() <= 1.0, "the story may set the hour back")

func test_saving() -> void:
	var b := planted("potato"); b.use(); Game.pass_time(24.0); var before := b.grown()
	check(Game.save() == OK, "saved"); Game.reset(); Game.loaded.emit()
	check(b.prompt == "Clear the weeds", "a new game is overgrown again, not " + b.prompt)
	check(Game.load_save() and is_equal_approx(b.grown(), before) and b.state().crop == "potato", "the potatoes came back as they were")

func test_all_crops_are_known() -> void:
	for crop: String in Bed.FARM.crops:
		check(ResourceLoader.exists("res://art/models/village/crop_%s.glb" % crop), "a model for " + crop)
		check("seed_" + crop in Market.goods.buy and crop in Market.goods.sell, "seeds and a price for " + crop)

func test_kitchens_and_washing() -> void:
	check(Village.cooking(18.0, 18.0) == 1.0 and Village.cooking(12.0, 18.0) == 0.0, "smoke at supper, none at noon")
	check(Village.out_now(10.0, "clear") and not Village.out_now(10.0, "rain") and not Village.out_now(21.0, "clear"), "washing only on dry days")

func test_every_lamp_and_seat_is_there_once() -> void:
	var lamps := {}; var ids := {}
	for file: String in ["village", "farm"]:
		var scene: Node = (load("res://scenes/%s.tscn" % file) as PackedScene).instantiate()
		for node in scene.find_children("*", "", true, false):
			if node is Lamp and node.id: check(node.id not in lamps, "lamp %d only once" % node.id); lamps[node.id] = true
			if node is Interactable:
				check(node.id not in ids, "only one thing called " + node.id); ids[node.id] = true
				if node.is_in_group("seats"): check(node.has_node("Eyes"), node.id + " knows where the eyes go")
		scene.free()
	var house := [1, 5, 6, 7, 8, 9, 10, 11, 12, 24, 56]; var story := [104, 105, 108]        # hang elsewhere, see PLAN.md
	for i in range(1, 109): check((i in lamps) != (i in house or i in story), "lamp %d hangs in the right part" % i)

func test_every_lamp_can_be_seen_from_the_roof() -> void:
	var seat: Array = Ground.world.star_seat; var eye := Vector3(seat[0], seat[1], seat[2]); var hidden := []
	for line: Array in JSON.parse_string(FileAccess.get_file_as_string("res://data/lamps.json")):
		var lamp: Lamp = load("res://scenes/lamp.tscn").instantiate(); lamp.id = int(line[0]); lamp.position = Vector3(line[1], line[2], line[3]); add_child(lamp); lamp._show(1.0)
		var glow := lamp.position + Vector3.UP * lamp.lift
		for i in range(10, 195):
			var p := eye.lerp(glow, i / 200.0)
			if Ground.height(p.x, p.z) > p.y: hidden.append(lamp.id); break
		lamp.free()
	check(hidden.size() == 0, "no hill hides a lamp from the star seat, but it does for %s" % [hidden])

func test_a_home_wakes_with_its_lamp() -> void:
	var village: Node3D = load("res://scenes/village.tscn").instantiate(); add_child(village)
	var light := func(home: String) -> float: return village.get_node(home).find_children("*", "GeometryInstance3D", true, false)[0].get_instance_shader_parameter("awake")
	var lit := func() -> int: return village.get_node("Homes").get_children().filter(func(h: Node) -> bool: return h.name.begins_with("Home_") and light.call("Homes/" + h.name) == 1.0).size()
	check(lit.call() == 0 and light.call("Tea_shop") == 0.0, "the whole valley is dark, all of it"); Game.light(2); Game.light(26)
	check(light.call("Tea_shop") == 1.0 and light.call("Homes/Home_hari") == 1.0 and light.call("Homes/Home_dolma") == 0.0, "Maya and Hari have light, Dolma has not")
	for i in range(1, 109): if i not in Game.lamps: Game.lamps.append(i)
	Game.hour += 0.3; Game.loaded.emit(); check(lit.call() == village.get_node("Homes").get_children().filter(func(h: Node) -> bool: return h.name.begins_with("Home_")).size(), "at the end every home has light")
	Game.hour = 23.9; Game.loaded.emit()
	check(village.homes.all(func(home: Dictionary) -> bool: return home.light == float(Mind.up(home.id))) and lit.call() == 0, "at midnight everybody sleeps, and every window is dark")

func test_things_that_appear_keep_their_size() -> void:
	Game.reset()
	var thing := Node3D.new(); thing.set_script(preload("res://scripts/village/shown.gd")); thing.flag = "test_shown"; thing.scale = Vector3.ONE * 2.0
	add_child(thing)
	check(not thing.visible, "hidden before its flag"); Game.set_flag("test_shown"); check(thing.visible, "there after its flag")
	Game.loaded.emit(); check(thing.scale.is_equal_approx(Vector3.ONE * 2.0), "a loaded game keeps its size, not %s" % thing.scale.x)
	thing.free()

func test_no_bank_comes_up_through_the_planks() -> void:
	for id: String in Ground.world.bridges:
		var a: Array = Ground.world.bridges[id][0]; var b: Array = Ground.world.bridges[id][1]; var worst := -9.0
		for i in 101: for side: float in [-1.0, 0.0, 1.0] if id == "bridge" else [-2.0, -1.0, 0.0, 1.0, 2.0]: worst = maxf(worst, Ground.height(lerpf(a[0], b[0], i / 100.0), lerpf(a[2], b[2], i / 100.0) + side) - lerpf(a[1], b[1], i / 100.0) - 0.1 - Ground.world.rise[id] * 4.0 * i / 100.0 * (1.0 - i / 100.0))
		check(worst < -0.02, "%s: the ground stays under the planks, not %.2f m over them" % [id, worst])

## what a cheap computer has to carry: see "Performance" in AGENTS.md
func test_the_village_is_cheap() -> void:
	var nodes := 0; var far := [0, 0]; var small := 0
	for file: String in ["village", "farm"]:
		var scene: Node = (load("res://scenes/%s.tscn" % file) as PackedScene).instantiate()
		for by_road in scene.find_children("*_by_the_road_*", "", true, false): if is_instance_valid(by_road): by_road.free()          # the small places lie along six kilometres of road: you never see more than a few
		for node in scene.find_children("*", "", true, false):
			nodes += 1
			var seen := node as GeometryInstance3D
			if seen == null or seen is Label3D or seen is GPUParticles3D or seen.get_parent() is Lamp or seen.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
			var mesh: Mesh = seen.multimesh.mesh if seen is MultiMeshInstance3D else seen.mesh; var times: int = seen.multimesh.instance_count if seen is MultiMeshInstance3D else 1
			if seen.visibility_range_begin < 200.0 and (seen.visibility_range_end == 0.0 or seen.visibility_range_end > 200.0): far[0] += mesh.get_surface_count(); far[1] += mesh.get_faces().size() / 3 * times
			if seen.visibility_range_end > 0.0 and seen.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED: small += 1
		scene.free()
	print("  %d nodes; from 200 m %s" % [nodes, far])
	check(nodes < 3550, "fewer than 3550 nodes, not %d" % nodes)        # about 750 of them are the pieces of the repairs, before and after, and 108 the flames in the lanterns
	check(far[0] < 260 and far[1] < 57000, "from 200 m all of it is at most 260 draws and 57,000 triangles, not %s" % [far])          # 40,000 until the big trees got crowns of tufts: village, air and night stayed at most 4.4 ms on a phone (31 December); 50,000 until the ropeway and the wind-wheel, which are there to be seen from far: 5,000 triangles more in view, no view slower than before by more than 0.4 ms
	check(small == 0, "everything that ends somewhere fades, %d do not" % small)

func test_nothing_works_when_nobody_is_near() -> void:
	Game.reset()
	var lamp: Lamp = load("res://scenes/lamp.tscn").instantiate(); lamp.id = 26; add_child(lamp)
	check(not lamp.is_processing() and not lamp.light.visible, "a dark lamp costs nothing")
	Game.light(26); lamp._show(1.0)
	check(lamp.glow.visible and not lamp.light.visible and not lamp.is_processing(), "a lit lamp that nobody is near is only its glow")
	var eye := Camera3D.new(); add_child(eye); eye.make_current(); eye.position = Vector3(20, 0, 0); lamp.look()
	check(lamp.light.visible and lamp.is_processing(), "it shines and flickers when you come near")
	eye.position = Vector3(90, 0, 0); lamp.look()
	check(not lamp.light.visible and not lamp.is_processing() and lamp.glow.visible, "and is a glow again when you leave")
	var b := bed("bed_5"); check(not b.is_processing() and not b.clock.time_left > 0.0, "an empty bed does nothing")
	b.use(); b.use(); Game.give("seed_radish"); b.use(); check(b.clock.time_left > 0.0, "a planted one looks at the time now and then")
	lamp.free(); eye.free()

func test_washing_is_taken_in_and_put_out() -> void:
	Game.reset(); Game.hour = 10.0
	var mat := Node3D.new(); mat.add_to_group("out_by_day"); add_child(mat)
	var village := Village.new(); add_child(village)
	check(mat.visible, "out on a dry morning"); Game.weather = "rain"; village.look(); check(not mat.visible, "in when it rains")
	Game.weather = "clear"; village.look(); check(mat.visible, "out again"); Game.hour = 21.0; village.look(); check(not mat.visible, "in at night")
	Game.hour = 6.0; village.look(); check(village.smoking, "and smoke in the morning")

## ---- the places of chapter 2 ----

func scene_of(file: String) -> Node3D:
	var scene: Node3D = load("res://scenes/%s.tscn" % file).instantiate(); add_child(scene); return scene

func test_the_forge_is_cold_until_it_is_lit() -> void:
	var village := scene_of("village"); var forge := village.get_node("Forge")
	check(forge.get_node("Cold").visible and not forge.get_node("Lit").visible, "dust and cobwebs, no fire")
	check(forge.has_node("forge_fire"), "you can light it")
	Game.light(71); check(not forge.get_node("Lit").visible, "the lamp alone does not light the forge")
	Game.set_flag("forge_lit"); check(forge.get_node("Lit").visible, "then fire, smoke and glow")
	Game.loaded.emit(); check(not forge.get_node("Cold").visible, "and the dust is gone")

func test_the_upper_path_waits_for_six_stones() -> void:
	var village := scene_of("village"); var lamp: Node3D = village.get_node("Repairs/Lamp_57")
	for i in range(1, 7):
		var stone: Interactable = village.get_node("Upper_footpath/upper_stone_%d" % i); var place: Vector3 = stone.get_meta("place")
		check(place.distance_to(lamp.position) < 9.0, "stone %d lies beside lamp 57" % i)
		check(stone.enabled and stone.position.distance_to(place) > 0.8, "stone %d lies beside its place" % i)
		Game.set_flag(stone.id); Game.loaded.emit(); check(not stone.enabled and stone.position == place, "stone %d is laid" % i)

func test_the_paw_prints_lead_to_a_warm_stone() -> void:
	var village := scene_of("village"); var last := Vector3.ZERO
	for i in range(1, 6):
		var paw: Interactable = village.get_node("Paw_trail/paw_%d" % i); var here := paw.position
		check(not paw.visible and not paw.enabled, "paw %d is not there before the trail" % i)
		if i > 1:
			check(last.distance_to(here) >= 25.0 and last.distance_to(here) <= 50.0, "paw %d is 25 to 50 m from the last, not %.0f" % [i, last.distance_to(here)])
			for k in range(1, 20):
				var p := (last + Vector3(0, 1.6, 0)).lerp(here + Vector3(0, 0.5, 0), k / 20.0)
				check(p.y > Ground.height(p.x, p.z), "paw %d is in sight of the last" % i)
		last = here
	Game.set_flag("paw_trail"); check(village.get_node("Paw_trail/paw_5").visible, "it is there with the trail")
	Game.set_flag("paw_trail", false); check(not village.get_node("Paw_trail/paw_5").enabled, "and gone without it")

func test_the_gate_between_the_two_opens() -> void:
	var village := scene_of("village"); var gate: Moves = village.get_node("Homes/Wall_of_the_two_families/wall_gate")
	check(gate.shut and gate.prompt == "", "shut, and only the story knows what to say")
	Game.set_flag("wall_open"); check(gate.moved, "open with its flag"); Game.loaded.emit(); check(gate.moved and gate.prompt == "", "and it stays open")
	for lamp: Lamp in village.find_children("Lamp_*", "", true, false): check(lamp.id == 0 or Vector2(lamp.global_position.x + 161.0, lamp.global_position.z - 116.2).length() > 2.0, "%s does not stand in the gate" % lamp.name)

func test_the_school_roof_is_mended() -> void:
	var village := scene_of("village"); var yard := village.get_node("School_yard")
	for i in range(1, 5):
		var slate: Interactable = yard.get_node("slate_%d" % i); check(slate.enabled and slate.prompt == "", "slate %d lies on the pile" % i)
		Game.set_flag("gone:slate_%d" % i); check(not slate.visible and not slate.enabled, "slate %d is carried" % i)
	check(yard.has_node("school_ladder") and not yard.get_node("Mended_roof").visible, "a ladder below a hole in the roof")
	Game.set_flag("school_roof"); check(yard.get_node("Mended_roof").visible, "the hole is gone")

## ---- a village that wakes up ----

func there(scene: Node, path: String) -> bool:
	var node: Node3D = scene.get_node(path); check(node.visible == (node.process_mode != Node.PROCESS_MODE_DISABLED), path + " is only solid while it is there"); return node.is_visible_in_tree()

func test_the_village_wakes_with_its_lamps() -> void:
	var village := scene_of("village"); var market := village.get_node("Market")
	for lit: int in [5, 12, 20, 60]:
		Game.lamps = range(1, lit + 1); Game.hour = 12.0; Game.loaded.emit()
		for stall: String in {"fruit": 7, "cloth": 9, "pots": 12}:
			var up: bool = lit >= {"fruit": 7, "cloth": 9, "pots": 12}[stall]
			check(there(market, "Stall_" + stall) == up and there(market, "Bare_frame_" + stall) != up, "%s at %d lamps" % [stall, lit])
		for home: String in {"empty1": 20, "empty2": 40, "empty3": 60}:
			var back: bool = lit >= {"empty1": 20, "empty2": 40, "empty3": 60}[home]; var place := "Homes/Home_%s/" % home
			check(there(village, place + "Family_" + home) == back and there(village, place + "Empty_" + home) != back, "%s at %d lamps" % [home, lit])
			check(there(village, place + "Family_%s/Cared_for_%s" % [home, home]) == back, "flowers at %s with the family" % home)
		for i in range(1, 10): check(there(village, "Lane/String_%d" % i) == (lit >= 16), "string %d over the lane at %d lamps" % [i, lit])
		for home: Array in [["hari", 26], ["dolma", 28], ["gopal", 44], ["anju", 50]]:
			var place := "Homes/Home_%s/" % home[0]
			check(there(village, place + "Cared_for_" + home[0]) == (lit >= home[1]) and there(village, place + "Unswept") == (lit < home[1]), "%s at %d lamps" % [home[0], lit])
		var goods := func() -> bool: return there(market, "Goods_in_the_middle") != there(market, "Before_the_fire/Goods_in_the_middle")
		check(not there(market, "Evening_fire") and goods.call(), "no fire at noon, goods instead")
		Game.hour = 17.6; Game.loaded.emit(); check(there(market, "Evening_fire") != goods.call(), "at 17.6 h goods or a fire in the middle, never both or nothing, at %d lamps" % lit)
		Game.hour = 19.0; Game.loaded.emit(); check(there(market, "Evening_fire") == (lit >= 12) and not goods.call(), "the fire at %d lamps" % lit)
		for stall: String in ["sell", "fruit"]: check(there(market, "Stall_%s/Night_cover_%s" % [stall, stall]) == (stall == "sell" or lit >= 7), "%s is covered in the evening" % stall)
	Game.hour = 5.9; Game.loaded.emit(); check(there(market, "Stall_sell/Night_cover_sell"), "still covered before six"); Game.hour = 6.1; Game.loaded.emit(); check(not there(market, "Stall_sell/Night_cover_sell"), "then it opens")
	for i in range(1, 9):
		var spot: Marker3D = market.get_node("Places_at_the_fire/evening_fire_%d" % i)
		if i == 6: check(spot.position.distance_to(market.get_node("Evening_fire/fire_seat").position) < 0.4, "the sixth place is yours")
		check((-spot.basis.z).dot(-spot.position.normalized()) > 0.99, "place %d looks at the fire" % i)

func test_what_changes_waits_for_its_lamp() -> void:
	var village := scene_of("village"); var market := village.get_node("Market")
	for i in range(1, 7): Game.light(i)
	check(not there(market, "Stall_fruit"), "six lamps are not enough"); Game.light(7); check(there(market, "Stall_fruit"), "the seventh brings the fruit, when nobody looks")
	var camera := Camera3D.new(); add_child(camera); camera.make_current(); var cloth: Node3D = market.get_node("Stall_cloth")
	camera.look_at_from_position(cloth.global_position + Vector3(5, 2, 5), cloth.global_position); Game.light(8); Game.light(9); check(not there(market, "Stall_cloth"), "not before your eyes")
	camera.rotate_y(PI); await get_tree().create_timer(0.7).timeout; check(there(market, "Stall_cloth"), "but behind your back")

class Watched extends "res://scripts/village/shown.gd":
	var asked := 0; var seen := true
	func _looked_at() -> bool: asked += 1; return seen

func test_only_one_wait_at_a_time() -> void:
	var stall := Watched.new(); stall.from_lamps = 1; stall.unseen = true; add_child(stall); var changes := [0]; stall.visibility_changed.connect(func() -> void: changes[0] += 1)
	Game.lamps = [1]
	for i in 20: stall.change()
	await get_tree().create_timer(1.2).timeout; check(stall.asked <= 4 and not stall.visible, "asks twice a second, not %d times in 1.2 s" % stall.asked)
	stall.seen = false; await get_tree().create_timer(0.7).timeout; check(stall.visible and changes[0] == 1, "and changes once when nobody looks, not %d times" % changes[0])

func test_there_are_doors_to_knock_on() -> void:
	var village := scene_of("village")
	for who: String in ["maya", "bir", "hajurba", "hari", "dolma", "sarita", "gopal", "aunt", "basketwoman", "terracer"]:
		var doors := village.find_children("door_" + who, "Interactable", true, false); check(doors.size() == 1 and doors[0].prompt == "", "one door of %s, and the story says what to do there" % who)
		check(not Story.things["door_" + who].is_empty(), "and it does, for %s" % who)

## from both footpaths a clear way, 2.5 m wide, leads to where people stand to buy
func test_the_market_has_room_to_walk() -> void:
	var village := scene_of("village"); var market: Node3D = village.get_node("Market"); Game.lamps = range(1, 61); Game.hour = 10.0; Game.loaded.emit()
	await get_tree().physics_frame; await get_tree().physics_frame
	var ask := PhysicsShapeQueryParameters3D.new(); ask.shape = CylinderShape3D.new(); ask.shape.radius = 1.25; ask.shape.height = 0.6; var space := village.get_world_3d().direct_space_state
	var free := func(c: Vector2i) -> bool: ask.transform.origin = market.position + Vector3(c.x * 0.5, 0.65, c.y * 0.5); return space.intersect_shape(ask, 1).is_empty()
	for start: Vector2i in [Vector2i(-16, 0), Vector2i(8, -19)]:
		var been := {start: true}; var next := [start]
		while next:
			var c: Vector2i = next.pop_back()
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if c + d not in been and Vector2(c + d).length() < 21.0 and free.call(c + d): been[c + d] = true; next.append(c + d)
		for stall: String in ["sell", "seeds", "animals", "greens", "cloth", "pots", "fruit", "snacks"]:
			var stand: Node3D = market.get_node("Animals" if stall == "animals" else "Stall_" + stall); var buyer := stand.transform * Vector3(0, 0, 2.6)
			check(been.keys().any(func(c: Vector2i) -> bool: return Vector2(c * 0.5).distance_to(Vector2(buyer.x, buyer.z)) < 1.0), "a way of 2.5 m to %s" % stall)

## people walk and ride in the middle of every way (its ends lie at a door or a platform); only the shut gate of the two families may stand there
func test_nothing_solid_on_a_way() -> void:
	var village := scene_of("village"); village.get_node("Homes/Wall_of_the_two_families/wall_gate").free()
	for part: Node3D in village.find_children("*", "Node3D", true, false): if part.get_script() == Village.Shown: part.process_mode = Node.PROCESS_MODE_INHERIT        # with all that may ever stand there
	await get_tree().physics_frame; await get_tree().physics_frame
	var space := village.get_world_3d().direct_space_state; var ask := PhysicsShapeQueryParameters3D.new(); ask.shape = BoxShape3D.new(); ask.shape.size = Vector3(0.7, 1.0, 0.7); ask.collision_mask = 1
	for line: Array in Ground.world.roads.values() + Ground.world.paths:
		var last: Array = line[-1]
		for p: Array in line:
			if Vector2(p[0] - line[0][0], p[2] - line[0][2]).length() < 7.5 or Vector2(p[0] - last[0], p[2] - last[2]).length() < 7.5: continue        # it ends at a door, a platform or a stupa
			var here := Vector3(p[0], maxf(Ground.height(p[0], p[2]), Ways.height(p[0], p[2])) + 1.1, p[2]); ask.transform.origin = here
			var hit := space.intersect_shape(ask, 1)
			check(hit.is_empty(), "%s stands on a way at %.0f, %.0f" % [village.get_path_to(hit[0].collider) if hit else "", here.x, here.z])

## fewest presses until all rings stand alike, or -1
func presses(m: Dictionary) -> int:
	var first: Array = m.start.map(func(n: float) -> int: return int(n)); var seen := {first: 0}; var line := [first]
	while line:
		var now: Array = line.pop_front()
		if StarMachine.solved(now): return seen[now]
		for i in now.size():
			var next: Array = StarMachine.after(now, m.also, i).map(func(n: int) -> int: return n % 8)
			if next not in seen: seen[next] = seen[now] + 1; line.append(next)
	return -1

func test_every_star_machine_can_be_solved() -> void:
	var village: Node3D = load("res://scenes/village.tscn").instantiate(); add_child(village)
	check(StarMachine.all.machines.size() == 12, "twelve machines")
	for lamp: String in StarMachine.all.machines:
		var m: Dictionary = StarMachine.all.machines[lamp]; var least: int = presses(m)
		check(least >= 2 and least <= 9, "machine %s needs 2 to 9 presses, not %d" % [lamp, least])
		check("machine_" + lamp in Story.talks, "words for machine " + lamp)
		var machine: StarMachine = village.find_child("Star_machine_" + lamp, true, false)
		if machine == null: check(false, "machine %s stands somewhere" % lamp); continue
		check(m.start.size() == m.also.size() and m.edges.size() + 1 == m.start.size() and machine.get_node("Rings").get_child_count() == m.start.size() and machine.get_node("Aims").get_child_count() == m.start.size(), "rings of " + lamp)
		var at: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/lamps.json")).filter(func(l: Array) -> bool: return l[0] == float(lamp))[0]; check(machine.global_position.distance_to(Vector3(at[1], at[2], at[3])) < 6.0, "machine %s is near its lantern" % lamp)

func test_a_star_machine_wakes_and_stays_awake() -> void:
	var village: Node3D = load("res://scenes/village.tscn").instantiate(); add_child(village)
	var machine: StarMachine = village.find_child("Star_machine_77", true, false); var aims: Array = machine.get_node("Aims").get_children()
	var also: Array = StarMachine.all.machines["77"].also; check(also == [-1.0, -1.0], "the first one is simple")
	aims[0].use(); check(not machine.done and machine.turns[0] == int(StarMachine.all.machines["77"].start[0]) + 1, "one notch")
	for i in 8: if not machine.done: aims[1].use()
	check(machine.done and not aims[0].enabled, "the picture meets and the rings lock")
	check(77 not in Game.lamps, "first the light runs along the lines")
	await get_tree().create_timer(5.0).timeout
	check(77 in Game.lamps and Game.has_flag("machine_77") and Story.talk == Story.talks.machine_77, "then its lamp burns and you know what it is")
	Story.talk = {}; Game.loaded.emit()
	var rings := machine.get_node("Rings").get_children()
	check(machine.done and not aims[0].enabled and rings.all(func(r: Node3D) -> bool: return is_zero_approx(r.rotation.y)), "after loading it is simply solved")
	Game.reset(); Game.loaded.emit(); check(not machine.done and aims[0].enabled, "a new story begins with it asleep")

## The height you stand on when you come from height h, or NAN: too steep, too high, too deep, or something solid in between.
func stand(space: PhysicsDirectSpaceState3D, from: Vector3, x: float, z: float) -> float:
	var ground := Ground.height(x, z); var y := ground; var floor_ := Ground.normal(x, z)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, from.y + 1.0, z), Vector3(x, minf(ground, from.y - 1.4), z), 1))
	if hit and hit.position.y > ground: y = hit.position.y; floor_ = hit.normal
	elif Ground.water_depth(x, z) > 1.0: return NAN
	var run := Vector2(x - from.x, z - from.z).length()
	if floor_.y < 0.708 or absf(y - from.y) > maxf(run, 0.32): return NAN          # 45 degrees, or a step
	for up: float in [0.5, 1.4]: if space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * up, Vector3(x, y + up, z), 1)): return NAN
	return y

## Can you see and use it when you stand here? What the eyes meet first is the thing.
func usable(space: PhysicsDirectSpaceState3D, thing: Interactable, feet: Vector3) -> bool:
	var eyes := feet + Vector3.UP * 1.6; var shape: CollisionShape3D = thing.get_node("Shape"); var middle := shape.global_position
	for aim: Vector3 in [middle, middle + Vector3.UP * 0.12, middle.lerp(eyes, 0.1)]:
		var ray := PhysicsRayQueryParameters3D.create(eyes, eyes + (aim - eyes).normalized() * Player.REACH, 1 | 2 | 4); ray.collide_with_areas = true
		var hit := space.intersect_ray(ray); if hit and hit.collider == thing: return true
	return false

## Walks from a spot (or from where you can use a thing) to the nearest road or footpath, 0.7 m at a time. Trees are left out: one walks round a tree.
func on_foot(space: PhysicsDirectSpaceState3D, at: Vector3, thing: Interactable = null) -> bool:
	const STRIDE := 0.7
	var goals := []        # the nearest point of each way
	var half: float = maxf(0.0, maxf(thing.get_node("Shape").shape.size.x, thing.get_node("Shape").shape.size.z) / 2 - 0.6) if thing else 0.0        # one stands beside a big thing, not in it
	for line: Array in Ground.world.roads.values() + Ground.world.paths:
		var best := Vector3.INF
		for p: Array in line: if Vector2(p[0] - at.x, p[2] - at.z).length() < Vector2(best.x - at.x, best.z - at.z).length(): best = Vector3(p[0], p[1], p[2])
		goals.append(best)
	goals.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(at) < b.distance_to(at))
	for goal: Vector3 in goals.slice(0, 3):
		var seen := {}; var buckets := {}; var low := 0; var high := 0
		for i in 12:        # you may stand anywhere round it
			var a := TAU * i / 12; for r: float in [0.9, 1.5, 2.0]:
				var x := at.x + cos(a) * (r + half); var z := at.z + sin(a) * (r + half); var y := Ground.height(x, z); var steep := Ground.normal(x, z).y < 0.708 or Ground.water_depth(x, z) > 1.0
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, at.y + 0.5, z), Vector3(x, at.y - 3.9, z), 1))
				if hit and hit.position.y > y: y = hit.position.y; steep = hit.normal.y < 0.708
				if steep or absf(y - at.y) > 3.9 or is_nan(stand(space, Vector3(x, y, z), x, z)) or thing and not usable(space, thing, Vector3(x, y, z)): continue
				var f := int(at.distance_to(goal)); buckets.get_or_add(f, []).append([Vector3(x, y, z), 0.0]); low = f; high = f
		while low <= high and seen.size() < 30000:
			if not buckets.get(low): low += 1; continue
			var now: Array = buckets[low].pop_back(); var here: Vector3 = now[0]; var key := Vector2i(roundi((here.x - at.x) / STRIDE), roundi((here.z - at.z) / STRIDE))
			if key in seen: continue
			seen[key] = true
			if Vector2(here.x - goal.x, here.z - goal.z).length() < 1.5: return true
			for side: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
				if key + side in seen: continue
				var x := at.x + (key.x + side.x) * STRIDE; var z := at.z + (key.y + side.y) * STRIDE; var y := stand(space, here, x, z)
				if is_nan(y): continue
				var gone: float = now[1] + STRIDE * Vector2(side).length(); var f := int(gone + Vector2(x - goal.x, z - goal.z).length() * 1.2); f = maxi(f, low)
				buckets.get_or_add(f, []).append([Vector3(x, y, z), gone]); high = maxi(high, f)
	return false

## the things of data/story.json that stand in places far apart, and the flag each kind waits for
const FINDS := {"map_piece": 3, "coal": 5, "comb": 3, "book": 4, "lens": 3, "pema_lamp": 3, "diya": 8, "eyepiece": 0, "star_shell": 0, "star_cat": 0, "star_view": 0, "colour_bowl": 0, "trail": 11,
	"farm_crate": 0, "farm_board": 0, "farm_jars": 0, "farm_churn": 0, "farm_mat": 0, "farm_needles": 0, "farm_compost": 0, "farm_hay": 0, "farm_hives": 0, "farm_trees": 3, "home_mud": 0, "home_slates": 0}
const OPENS := ["map_open", "coal_open", "lal_ready", "books_open", "holi_day", "tihar_night", "rice_days", "bridge_open"]

func test_every_thing_can_be_reached_on_foot() -> void:
	for flag: String in OPENS: Game.set_flag(flag)
	Game.set_flag("season", "monsoon")
	var village := scene_of("village"); var farm := scene_of("farm"); await get_tree().physics_frame; await get_tree().physics_frame
	var space := village.get_world_3d().direct_space_state
	check(not on_foot(space, Ground.on(-300, -612)), "nobody walks up a cliff")
	for machine: StarMachine in village.get_node("Star_machines").get_children():
		check(on_foot(space, machine.global_position + machine.global_basis.z * 0.2), "nobody gets to %s" % machine.name)
	var found := {}
	for thing: Interactable in village.find_children("*", "Interactable", true, false) + farm.find_children("*", "Interactable", true, false):
		var kind := thing.id if FINDS.get(thing.id, 1) == 0 else thing.id.rsplit("_", true, 1)[0]
		if kind in FINDS: found[kind] = found.get(kind, 0) + 1
		elif not thing.id.begins_with("job_"): continue
		check(on_foot(space, thing.get_node("Shape").global_position, thing), "nobody can use %s" % thing.id)
	for kind: String in FINDS: check(found.get(kind, 0) == maxi(1, FINDS[kind]), "%s: %d of them" % [kind, found.get(kind, 0)])

## what the complete farm needs: docs/superpowers/plans/2026-12-26-farm-sim.md
func test_the_farm_shows_what_it_has() -> void:
	Game.reset(); var farm := scene_of("farm"); await get_tree().physics_frame
	var seen := ["has_jars", "full_jars", "has_churn", "full_churn", "has_mat", "full_mat", "has_needles", "full_needles", "crate_full", "wish_waits", "has_channel"]
	for flag: String in seen: check(not there(farm, flag), flag + " waits")
	for flag: String in seen: Game.set_flag(flag); Game.loaded.emit(); check(there(farm, flag), flag + " is seen"); check(farm.get_node(flag).find_children("*", "CollisionShape3D", true, false).is_empty(), flag + " is in nobody's way")
	Game.set_flag("crate_full", false); Game.loaded.emit(); check(not there(farm, "crate_full"), "the crate is empty again")
	var box_of := func(one: Interactable) -> AABB: var shape: CollisionShape3D = one.get_node("Shape"); return shape.global_transform * AABB(-shape.shape.size / 2, shape.shape.size)
	var things := farm.find_children("*", "Interactable", true, false)
	for one: Interactable in things:
		if not one.id.begins_with("farm_"): continue
		check(one.get_node("Shape").shape.size[one.get_node("Shape").shape.size.min_axis_index()] >= 0.35, one.id + " is big enough for a finger")
		for other: Interactable in things: check(other == one or not box_of.call(one).intersects(box_of.call(other)), "%s and %s are not in the same place" % [one.id, other.id])

## "things" in data/home.json and the models of tools/decor.py
func test_every_thing_for_the_house_can_be_put_down() -> void:
	var home: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/home.json")); var gifts: Array = home.rooms.values().map(func(r: Dictionary) -> String: return r.gift)
	check(gifts.all(func(id: String) -> bool: return id in home.things), "every present is a thing"); check(home.things.size() == 31, "31 things, not %d" % home.things.size())
	for id: String in home.things:
		var row: Dictionary = home.things[id]; var one: Node3D = load("res://art/models/decor/%s.glb" % id).instantiate(); add_child(one); var mesh: MeshInstance3D = one.get_node("Model"); var box := mesh.get_aabb(); var many := mesh.mesh.get_faces().size() / 3
		check(row.price == 0 if id in gifts else row.price >= 20 and row.price <= 220, "%s for %d rupees" % [id, row.price]); check(many >= 300 and many <= 2500, "%s has %d triangles" % [id, many])
		if row.on == "wall": check(absf(box.end.z) < 0.3 and box.position.z > -0.012 and absf(box.get_center().x) < 0.03, "%s hangs flat: %s" % [id, box])
		else: check(absf(box.position.y) < 0.012 and Vector2(box.get_center().x, box.get_center().z).length() < 0.13, "%s stands on its foot: %s" % [id, box])
		for i in mesh.mesh.get_surface_count(): check(mesh.mesh.surface_get_material(i).resource_path.ends_with(".tres"), id + " uses the materials of the house")
		check(one.has_node("Flame") == (id in ["lantern", "oil_lamp"]) and one.has_node("Picture") == (id == "frame"), id + " has a flame or a picture where it should"); one.free()

func test_the_things_of_the_story_wait_for_it() -> void:
	var village := scene_of("village"); var farm := scene_of("farm"); var seen := func(scene: Node, path: String) -> bool: return (scene.get_node(path) as Node3D).is_visible_in_tree()
	for path: String in ["Old_fort/map_piece_1", "Old_mine/coal_5", "Honey_cliffs/comb_2", "Homes/Home_hari/book_3", "Festival_ground/Colours", "Festival_ground/White_wall/Colours_and_a_clean_cat", "The_pass/Hollow/Old_blanket", "Chautari/Tihar", "Homes/Home_low3/Tihar"]: check(not seen.call(village, path), path + " waits")
	check(there(village, "The_pass/Hollow/Lonely_star") and not there(farm, "Eight_lamps") and there(village, "Star_telescope/telescope_tube/lens_2/Moss"), "the star is there from the beginning, and moss on the glass")
	for flag: String in OPENS + ["holi_done", "star_found", "tihar", "lens_2", "diya_3"]: Game.set_flag(flag)
	Game.loaded.emit()
	for path: String in ["Old_fort/map_piece_1", "Old_mine/coal_5", "Honey_cliffs/comb_2", "Homes/Home_hari/book_3", "Festival_ground/Colours", "Festival_ground/White_wall/Colours_and_a_clean_cat", "The_pass/Hollow/Old_blanket", "Chautari/Tihar", "Homes/Home_low3/Tihar"]: check(seen.call(village, path), path + " is there")
	check(there(farm, "Eight_lamps/diya_3/Lit") and not there(farm, "Eight_lamps/diya_4/Lit") and not there(village, "Star_telescope/telescope_tube/lens_2/Moss"), "one oil lamp burns, one glass is clean")
	Game.set_flag("he_came"); Game.set_flag("gone:coal_5"); Game.loaded.emit(); check(not there(village, "The_pass/Hollow/Lonely_star") and not seen.call(village, "Old_mine/coal_5"), "the star has gone home with him, and the coal is taken")

## ---- the paw trails ----

func test_the_paw_trails_lead_somewhere() -> void:
	var trails: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/trails.json")); var lamps := {}
	for line: Array in JSON.parse_string(FileAccess.get_file_as_string("res://data/lamps.json")): lamps[int(line[0])] = Vector3(line[1], line[2], line[3])
	var village := scene_of("village"); await get_tree().physics_frame; await get_tree().physics_frame; var space := village.get_world_3d().direct_space_state
	check(trails.keys() == range(76, 100, 2).map(func(n: int) -> String: return str(n)), "twelve trails, for every second lamp from 76 to 98")
	for n: String in trails:
		var line: Array = trails[n].line; var long := 0.0; var start := Ground.on(line[0][0], line[0][1]); var end := Vector2(line[-1][0], line[-1][1]); var way := INF
		for i in line.size() - 1:
			if line[i] == null or line[i + 1] == null: continue
			long += Vector2(line[i][0], line[i][1]).distance_to(Vector2(line[i + 1][0], line[i + 1][1]))
			if line[i].size() == 2: check(Ground.water_depth(line[i][0], line[i][1]) <= 0.0, "trail %s runs through water at %s" % [n, line[i]])
		check(long > 60.0 and long < 140.0, "trail %s is %.0f m long" % [n, long])
		for road: Array in Ground.world.roads.values() + Ground.world.paths: for p: Array in road: way = minf(way, Vector2(p[0] - start.x, p[2] - start.z).length())
		check(way < (12.0 if n == "90" else 3.0) or n == "80", "trail %s begins %.0f m from the nearest way" % [n, way])        # the fields have no way of their own
		check(on_foot(space, start), "nobody finds the beginning of trail " + n)
		check(end.distance_to(Vector2(lamps[int(n)].x, lamps[int(n)].z)) < 16.0, "trail %s ends far from its lamp" % n)
		check(("trail_" + n in Story.talks) == (n != "78") and trails[n].has("secret") == (n != "78"), "words and a secret for trail " + n)

func test_a_paw_trail_is_there_until_its_lamp_burns() -> void:
	var village := scene_of("village"); var trails := village.get_node("Paw_trails"); var prints: MultiMeshInstance3D = trails.get_node("Prints_82"); var shows := func() -> int: return trails.find_children("Prints_*", "", false, false).filter(func(one: Node3D) -> bool: return one.visible).size()
	check(prints.visibility_range_end > 60.0, "the whole trail is drawn from its beginning: %.0f m" % prints.visibility_range_end)
	check(shows.call() == 0, "no prints before the race"); Game.set_flag("has_rod"); check(shows.call() == 1 and trails.get_node("Prints_78").visible, "only the way to Gopal's stone, from the day he gives you the rod"); Game.set_flag("trails"); check(shows.call() == 12, "%d trails after it" % shows.call())
	var secret: Interactable = trails.get_node("trail_82"); Story.use(secret)
	check(82 in Game.lamps and Story.talk.get("lines", []) == Story.talks.trail_82.lines, "what lies at the end lights the lamp and has its words")
	await get_tree().create_timer(1.7).timeout; check(not prints.visible and shows.call() == 11, "then its prints are gone, and only those")
	Story.finish_talk(); Story.use(secret); check(not Story.talk.is_empty() and Game.lamps == [82], "one may look at it again"); Story.finish_talk()
	Game.reset(); Game.loaded.emit(); check(shows.call() == 0, "a new story begins without them")
	Game.set_flag("has_rod"); Game.set_flag("trails"); Game.light(98); Game.loaded.emit(); check(shows.call() == 11 and not trails.get_node("Prints_98").visible, "after loading they are as they were")

## ---- repairs ----

func test_every_repair_is_all_there() -> void:
	var things := {}; var parts := {}
	for file: String in ["village", "farm"]:
		var scene := scene_of(file)
		for piece: Interactable in scene.find_children("job_*", "Interactable", true, false): things[piece.id] = piece
		for part: Node3D in scene.find_children("*", "Node3D", true, false): if part.get_script() == Village.Shown and part.flag.trim_prefix("!").begins_with("job_"): parts[part.flag] = part
	var lamps := {}; for line: Array in JSON.parse_string(FileAccess.get_file_as_string("res://data/lamps.json")): lamps[int(line[0])] = Vector3(line[1], line[2], line[3])
	var count := 0
	for lamp: String in Story.jobs:
		var job: Dictionary = Story.jobs[lamp]; var first := Vector3.INF
		check(job.prompt != "" and ResourceLoader.exists("res://audio/fx/%s_1.ogg" % job.sound) and job.done in Story.talks and not job.when.is_empty(), "words, sound and time for job " + lamp)
		check((job.take == "") == (job.needs == "") and (job.take == "" or job.take in Market.goods.timber), "the market sells what job %s needs" % lamp)
		for i in range(1, int(job.count) + 1):
			var id := "job_%s_%d" % [lamp, i]; count += 1
			if id not in things: check(false, "%s stands somewhere" % id); continue
			var at: Vector3 = things[id].global_position; if i == 1: first = at
			check(at.distance_to(first) < 13.0 and at.distance_to(lamps[int(lamp)]) < 26.0, "%s is near its lamp and its brothers" % id)
			if things[id].has_meta("place"): continue        # a stone that moves by itself
			check(id in parts and (lamp == "101" or "!" + id in parts), "one sees %s before and after" % id)
			if lamp == "101": Game.set_flag("rice_days"); Game.set_flag("season", "monsoon")
			for done: bool in [false, true]:
				Game.set_flag(id, done); Game.loaded.emit()
				check(parts[id].is_visible_in_tree() == done and (lamp == "101" or parts["!" + id].is_visible_in_tree() != done), "%s is %s" % [id, "mended" if done else "broken"])
	check(count == things.size(), "no piece without a job: %d and %d" % [count, things.size()])

func test_a_repair_from_the_first_board_to_the_lamp() -> void:
	var farm := scene_of("farm"); var boards: Array = farm.find_children("job_14_*", "Interactable", true, false); check(boards.size() == 3, "three boards")
	check(Story.prompt(boards[0]) == "", "nothing to do before the door hangs"); Game.set_flag("door_hung")
	check(Story.prompt(boards[0]) == Story.jobs["14"].needs, "a plank is missing, not " + Story.prompt(boards[0])); Story.use(boards[0]); check(not Game.has_flag("job_14_1"), "and without it nothing happens")
	Game.give("plank", 3)
	for i in 3: check(14 not in Game.lamps and Story.prompt(boards[i]) == Story.jobs["14"].prompt, "board %d" % (i + 1)); Story.use(boards[i]); check(Game.count("plank") == 2 - i, "takes one plank")
	check(14 in Game.lamps and Story.talk == Story.talks.job_14, "then the lamp burns, and somebody says something"); Story.talk = {}

## a thumb on a small screen needs something to hit
func test_things_are_big_enough_to_hit() -> void:
	for file: String in ["village", "farm"]:
		for thing: Interactable in scene_of(file).find_children("*", "Interactable", true, false):
			var box := thing.get_node("Shape").shape as BoxShape3D
			if box: check(box.size[box.size.min_axis_index()] >= 0.3 and box.size[box.size.max_axis_index()] >= 0.4, "%s is only %s" % [thing.id, box.size])

func test_the_field_beside_the_house() -> void:
	var field := Field.new(); field.position = Vector3(317, 80.9, 97); add_child(field); Game.weather = "clear"; Game.day = 3; Game.hour = 9.0; Game.flags.season = "spring"
	var stand := func(i: int) -> void: field.here = i; field._look()
	stand.call(5); check(field.prompt == "Dig" and field._frame.visible, "any square can be dug, not " + field.prompt)
	field.use(); check(field.prompt == "Needs seeds" and field._drawn.dry.visible_instance_count == 1, "dug: " + field.prompt)
	Game.give("seed_radish", 3); Game.give("seed_maize", 1); stand.call(5)
	check(field.prompt == "Plant radishes (3)" and field.chooses(), "the seed you have most of: " + field.prompt)
	Bed.other_seed(); check(field.prompt == "Plant maize (1)", "or the one you choose: " + field.prompt)
	field.use(); check(Game.count("seed_maize") == 0 and field.prompt == "Water" and field._drawn.maize1.visible_instance_count == 1, "planted: " + field.prompt)
	check(Field.well_kept() == 0, "dry does not count"); field.use(); check(field.rests() and field.prompt == "Maize, ripe in 4 days" and Field.well_kept() == 1 and field._drawn.soaked.visible_instance_count == 1, "watered")
	Game.pass_time(2.0); field.use(); check(Game.count("maize") == 0, "nothing to do before it is ripe")
	for day in 5: Game.weather = "rain"; Game.pass_time(24.0); Game.weather = "clear"
	stand.call(5); check(field.prompt == "Pick maize", "rain waters it: " + field.prompt); field.use()
	check(Game.count("maize") == 2 and field.prompt == "Plant radishes (3)", "picked, and still dug: " + field.prompt)
	for i in Field.WIDE * Field.DEEP: field.here = i; field._look(); if field._next == "dig": field.use()
	check(Field.squares().size() == 120 and field._drawn.dry.visible_instance_count + field._drawn.soaked.visible_instance_count == 120, "all of it")
	var was := Game.now(); Game.reset(); Game.loaded.emit(); check(not field._drawn.dry.get_meta("by").visible, "a new story, a new lawn"); Game.be(was); check(field._drawn.maize1.visible_instance_count == 0 and Field.squares().size() == 120, "and the saved field comes back")
	field.free()
