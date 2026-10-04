extends Node
## Puts the models of art/models/village/ into scenes/village.tscn and scenes/farm.tscn, at the places in data/world.json.
## Running it again writes both scenes anew, so move things by hand only after the last run, or change them here.

const MODELS := "res://art/models/village/%s.glb"
const HOME_MODEL := {"hajurba": "home_white_veranda", "hari": "home_brick_small", "dolma": "home_ochre_balcony", "gopal": "home_white_balcony", "sarita": "home_white_veranda", "rajan": "home_stone_small",
	"ram": "home_ochre_veranda", "anju": "home_stone_shed", "empty1": "home_empty_stone", "empty2": "home_empty_stone", "empty3": "home_empty_white", "n1": "home_ochre_veranda", "n2": "home_brick_bay", "n3": "home_white_balcony",
	"low1": "home_stone_small", "low2": "home_white_balcony", "low3": "cottage_ochre", "low4": "home_brick_small", "high1": "home_stone_shed", "high2": "cottage_stone", "high3": "home_white_veranda", "high4": "home_stone_small",
	"n4": "home_ochre_balcony", "n5": "home_white_veranda", "n6": "cottage_stone", "n7": "home_ochre_veranda", "n8": "home_brick_bay", "n9": "cottage_stone"}
var world: Dictionary = Ground.world
var top: Node3D

func _ready() -> void:
	village()
	keep("village")
	top = Node3D.new(); top.name = "Farm"
	keep("farm")
	get_tree().quit()

func keep(file: String) -> void:
	var packed := PackedScene.new()
	print(file, " pack ", packed.pack(top), " save ", ResourceSaver.save(packed, "res://scenes/%s.tscn" % file), " nodes ", top.find_children("*", "", true, false).size())
	top.free()

func add(node: Node, title: String, parent: Node = null) -> Node:
	node.name = title
	(parent if parent else top).add_child(node, true)
	node.owner = top
	return node

func group(title: String, at := Vector3.ZERO, yaw := 0.0, parent: Node = null) -> Node3D:
	var node: Node3D = add(Node3D.new(), title, parent)
	node.position = at; node.rotation.y = yaw
	return node

func model(file: String, title: String, at: Vector3, yaw := 0.0, parent: Node = null, size := 1.0) -> Node3D:
	var node: Node3D = add((load(MODELS % file) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE), title, parent)
	node.position = at; node.rotation.y = yaw; node.scale = Vector3.ONE * size
	return node

func thing(id: String, prompt: String, at: Vector3, size: Vector3, parent: Node = null, script := "res://scripts/interactable.gd") -> Interactable:
	var node: Interactable = load(script).new()
	node.id = id; node.prompt = prompt
	add(node, id, parent)
	node.position = at
	var shape := CollisionShape3D.new(); shape.shape = BoxShape3D.new(); shape.shape.size = size
	add(shape, "Shape", node)
	return node

## a place to sit; the eyes look along yaw (0 is north)
func seat(id: String, at: Vector3, yaw: float, parent: Node = null, size := Vector3(0.9, 0.5, 0.5)) -> Interactable:
	var node := thing(id, "Sit", at, size, parent)
	node.add_to_group("seats", true)
	var eyes: Marker3D = add(Marker3D.new(), "Eyes", node)
	eyes.position = Vector3(0, 0.78, 0); eyes.rotation.y = yaw
	return node

func lamp(number: int, at: Vector3, parent: Node = null, reach := 8.0, energy := 1.6) -> void:
	var node: Lamp = add(load("res://scenes/lamp.tscn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE), "Lamp_%d" % number, parent)
	node.id = number; node.position = at; node.reach = reach; node.energy = energy

## a lantern with its lamp inside. kind: stone, post
func lantern(number: int, kind: String, at: Vector3, yaw := 0.0, parent: Node = null) -> void:
	var node := model("lantern_" + kind, "Lantern_%d" % number, at, yaw, parent)
	var holder := group("Light_%d" % number, node.transform * (Vector3(0, 1.08, 0) if kind == "stone" else Vector3(0, 1.93, 0.48)), 0.0, parent)
	lamp(number, Vector3.ZERO, holder, 9.0)

## on the ground, given as metres to the right and to the front of a place
func ground(place: Node3D, x: float, z: float) -> Vector3:
	var p := place.transform * Vector3(x, 0, z)
	return place.transform.affine_inverse() * Ground.on(p.x, p.z)

func indoors(at: Vector3, size: Vector3, parent: Node) -> void:
	var area := Area3D.new(); area.collision_layer = 0; area.collision_mask = 8; area.add_to_group("indoors", true)
	add(area, "Indoors", parent); area.position = at
	var shape := CollisionShape3D.new(); shape.shape = BoxShape3D.new(); shape.shape.size = size
	add(shape, "Shape", area)

func shown(node: Node3D, flag := "", number := 0) -> void:
	node.set_script(load("res://scripts/village/shown.gd")); node.flag = flag; node.lamp = number

func village() -> void:
	top = Node3D.new(); top.name = "Village"; top.set_script(load("res://scripts/village/village.gd"))
	var homes := group("Homes")
	for home: Dictionary in world.homes:
		if home.id in HOME_MODEL:
			var place := group("Home_" + home.id, Vector3(home.x, home.y, home.z), home.yaw, homes)
			model(HOME_MODEL[home.id], "House", Vector3.ZERO, 0.0, place)
	tea_shop(); chautari(); lower_path(); market()

func tea_shop() -> void:
	var home: Dictionary = world.homes[0]
	var shop := group("Tea_shop", Vector3(home.x - 3.0, home.y, home.z), PI / 2)        # the front stays off the road
	model("tea_shop", "Shop", Vector3.ZERO, 0.0, shop)
	var wood := model("tea_wood", "Dry_wood", Vector3(3.75, 0.4, 0.75), PI / 2, shop); shown(wood, "maya_has_wood")
	thing("maya_wood", "Stack the logs", Vector3(3.75, 0.8, 0.75), Vector3(0.8, 1.1, 1.4), shop)
	seat("tea_seat", Vector3(1.0, 0.72, -1.2), 0.0, shop, Vector3(1.7, 0.4, 0.45)).get_node("Eyes").rotation.y = 0.0
	seat("tea_bench", Vector3(2.75, 0.72, 1.15), PI, shop, Vector3(2.2, 0.4, 0.45))
	seat("tea_bench_2", Vector3(-3.0, 0.72, 1.15), PI, shop, Vector3(1.9, 0.4, 0.45))
	model("lantern_hanging", "Lantern", Vector3(-0.3, 2.62, -1.6), 0.0, shop)
	lamp(2, Vector3(-0.3, 2.28, -1.6), shop, 9.0, 2.2)
	var fire := model("stove_fire", "Fire", Vector3(-2.6, 0.34, -3.05), 0.0, shop); shown(fire, "", 2)
	model("kitchen_smoke", "Smoke", Vector3(-2.6, 5.9, -3.6), 0.0, shop).add_to_group("kitchen_smoke", true)
	indoors(Vector3(0, 1.6, -2.5), Vector3(8.4, 2.6, 5.0), shop)
	lantern(24, "post", Vector3(-4.9, 0.0, 1.2), 0.3, shop)

func chautari() -> void:
	var at: Array = world.places.chautari
	var place := group("Chautari", Vector3(at[0] - 2.9, at[1], at[2] + 1.0), PI / 2)
	model("chautari", "Platform", Vector3.ZERO, 0.0, place)
	model("tree_pipal", "Pipal_and_banyan", Vector3(0, 0.8, 0), 0.4, place)
	seat("chautari_seat", Vector3(1.7, 0.6, 1.9), PI + 0.5, place, Vector3(1.2, 0.5, 0.9))
	seat("chautari_seat_2", Vector3(-1.7, 0.6, 1.9), PI - 0.5, place, Vector3(1.2, 0.5, 0.9))
	model("stone_bench", "Bench", ground(place, -4.6, 1.6), 1.1, place)
	lantern(70, "stone", ground(place, 3.6, 1.2), 0.0, place)

## the way from the chautari down to the forge
func lower_path() -> void:
	var place := group("Lower_footpath")
	var line: Array = world.paths[1]
	for i in 6:
		var a: Array = line[2 + i]; var b: Array = line[3 + i]
		var here := Vector3(a[0], 0, a[2]).lerp(Vector3(b[0], 0, b[2]), 0.5)
		var ahead := Vector3(b[0] - a[0], 0, b[2] - a[2]).normalized(); var side := Vector3(-ahead.z, 0, ahead.x) * (0.28 if i % 2 else -0.28)
		var spot := Ground.on(here.x + side.x, here.z + side.z)
		var stone := thing("path_stone_%d" % (i + 1), "Set the stone", spot, Vector3(1.0, 0.6, 0.9), place, "res://scripts/village/path_stone.gd")
		stone.set_meta("place", spot)
		var out := Ground.on(spot.x + side.x * 4.2, spot.z + side.z * 4.2)
		stone.aside = out - spot + Vector3(0, 0.08, 0); stone.tilt = Vector3(0.25 - 0.1 * (i % 3), 0.9 + i, 0.3 * (1 if i % 2 else -1))
		model("path_stone_%d" % (i + 1), "Stone", Vector3.ZERO, 0.0, stone)
	var l: Array = line[7]; lantern(4, "stone", Ground.on(l[0] + 1.7, l[2] - 0.5), 0.0, place)

func market() -> void:
	var at: Array = world.places.market
	var place := group("Market", Vector3(at[0], at[1], at[2]))
	# a loose ring, open to the two footpaths (west and north)
	var stalls := {"stall_sell": [-6.5, -7.0, 0.55], "stall_seeds": [-9.2, 5.6, 1.9], "stall_animals": [-2.2, 11.2, 3.0], "stall_greens": [0.2, -9.6, 0.1], "stall_cloth": [8.6, -4.8, -1.0], "stall_pots": [9.6, 1.6, -1.6], "stall_fruit": [5.4, 9.4, -2.6], "stall_snacks": [10.0, 7.2, -2.2]}
	var spots := {}
	for file: String in stalls:
		var s: Array = stalls[file]
		spots[file] = model(file, file.capitalize().replace(" ", "_"), Vector3(s[0], 0, s[1]), s[2], place)
	var stall := func(file: String, title: String) -> Node3D: return group(title, spots[file].position, spots[file].rotation.y, place)
	var sell: Node3D = stall.call("stall_sell", "Selling")
	thing("market_sell", "Sell", Vector3(1.1, 1.4, 0.9), Vector3(1.4, 1.4, 1.0), sell)
	var sold := group("Sold", Vector3.ZERO, 0.0, sell); var i := 0
	for crop: String in ["potato", "mustard", "radish", "chilli", "maize", "pumpkin"]:
		model("pile_" + crop, crop, Vector3(-1.2 + 0.62 * (i % 3), 0.75, 0.42 - 0.42 * (i / 3)), i * 1.3, sold, 0.85).visible = false
		i += 1
	thing("market_seeds", "Buy", Vector3(0, 0.6, 0.8), Vector3(2.8, 1.2, 0.9), stall.call("stall_seeds", "Seeds"))
	thing("market_animals", "Buy an animal", Vector3(0.2, 0.7, 1.0), Vector3(2.6, 1.4, 1.2), stall.call("stall_animals", "Animals"))
	var greens: Node3D = stall.call("stall_greens", "Greens_goods"); i = 0
	for kind: String in ["onion", "cauliflower", "tomato", "mustard", "radish", "potato", "ginger", "onion"]:
		model("pile_" + kind, kind, Vector3(-1.3 + 0.85 * (i % 4), 0.03 if i < 4 else 0.42, 0.55 if i < 4 else -0.45), i * 1.7, greens, 1.15); i += 1
	var fruit: Node3D = stall.call("stall_fruit", "Fruit_goods"); i = 0
	for kind: String in ["orange", "lemon", "orange", "pumpkin", "orange", "chilli", "lemon", "maize"]:
		model("pile_" + kind, kind, Vector3(-1.05 + 0.7 * (i % 4), 0.62 if i < 4 else 0.38, -0.05 if i < 4 else 0.55), i * 1.1, fruit); i += 1
	model("tree_shade", "Shade_tree", Vector3(3.6, 0, 2.6), 1.0, place)
	model("seat_ring", "Seat_round_the_tree", Vector3(3.6, 0, 2.6), PI + 0.4, place, 0.72)
	model("weighing_post", "Weighing_post", Vector3(-1.8, 0, -4.6), 0.3, place)
	var board := model("notice_board", "Notice_board", Vector3(-11.2, 0, -3.4), 1.25, place)
	thing("market_board", "Read", board.position + Vector3(0, 1.3, 0), Vector3(1.4, 1.6, 1.4), place)
	model("doko", "Doko", Vector3(-4.2, 0, -5.6), 0.0, place); model("doko", "Doko_2", Vector3(7.2, 0, 4.9), 2.0, place)
	model("flag_line_10m", "Flags", Vector3(-3.0, 3.6, -7.6), 0.25, place)
	lantern(72, "post", Vector3(-12.6, 0, 1.2), 1.2, place)
