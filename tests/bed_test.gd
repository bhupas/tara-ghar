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
			call(method.name)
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
	check(b.prompt == "Plant radishes", "the prompt notices new seeds, not " + b.prompt)
	b.use(); check(b.state().crop == "radish" and Game.count("seed_radish") == 1, "one seed is used")
	check(b.prompt == "Water", "a planted bed is thirsty, not " + b.prompt)
	b.use(); check(b.state().watered and b.prompt == "", "a wet bed asks for nothing, not " + b.prompt)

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
	check(b.state().watered and b.prompt == "", "rain waters a dry bed")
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
			if node is Lamp: check(node.id not in lamps, "lamp %d only once" % node.id); lamps[node.id] = true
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
	Game.loaded.emit(); check(lit.call() == village.get_node("Homes").get_children().filter(func(h: Node) -> bool: return h.name.begins_with("Home_")).size(), "at the end every home has light")

func test_things_that_appear_keep_their_size() -> void:
	Game.reset()
	var thing := Node3D.new(); thing.set_script(preload("res://scripts/village/shown.gd")); thing.flag = "test_shown"; thing.scale = Vector3.ONE * 2.0
	add_child(thing)
	check(not thing.visible, "hidden before its flag"); Game.set_flag("test_shown"); check(thing.visible, "there after its flag")
	Game.loaded.emit(); check(thing.scale.is_equal_approx(Vector3.ONE * 2.0), "a loaded game keeps its size, not %s" % thing.scale.x)
	thing.free()

## what a cheap computer has to carry: see "Performance" in AGENTS.md
func test_the_village_is_cheap() -> void:
	var nodes := 0; var far := [0, 0]; var small := 0
	for file: String in ["village", "farm"]:
		var scene: Node = (load("res://scenes/%s.tscn" % file) as PackedScene).instantiate()
		for node in scene.find_children("*", "", true, false):
			nodes += 1
			var seen := node as GeometryInstance3D
			if seen == null or seen is Label3D or seen.get_parent() is Lamp or seen.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
			var mesh: Mesh = seen.multimesh.mesh if seen is MultiMeshInstance3D else seen.mesh; var times: int = seen.multimesh.instance_count if seen is MultiMeshInstance3D else 1
			if seen.visibility_range_begin < 200.0 and (seen.visibility_range_end == 0.0 or seen.visibility_range_end > 200.0): far[0] += mesh.get_surface_count(); far[1] += mesh.get_faces().size() / 3 * times
			if seen.visibility_range_end > 0.0 and seen.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED: small += 1
		scene.free()
	check(nodes < 1500, "fewer than 1500 nodes, not %d" % nodes)
	check(far[0] < 260 and far[1] < 40000, "from 200 m all of it is at most 260 draws and 40,000 triangles, not %s" % [far])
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
