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

func village() -> void:
	top = Node3D.new(); top.name = "Village"; top.set_script(load("res://scripts/village/village.gd"))
	var homes := group("Homes")
	for home: Dictionary in world.homes:
		if home.id in HOME_MODEL:
			var place := group("Home_" + home.id, Vector3(home.x, home.y, home.z), home.yaw, homes)
			model(HOME_MODEL[home.id], "House", Vector3.ZERO, 0.0, place)
