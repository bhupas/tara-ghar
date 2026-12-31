class_name Bed extends Interactable
## A vegetable bed: clear, dig, plant, water, pick. Its state is the flag named like the bed, for example Game.flags.bed_3:
## step wild, bare, dug or growing; crop; watered; grown 0..1 at the time `at`; wet = dry again after that time (both in days).
## Dry crops grow slowly, they never die. Ripe crops wait for you.

static var FARM: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/farm.json"))
const NEW := {"step": "wild", "crop": "", "watered": false, "grown": 0.0, "at": 0.0, "wet": 0.0}
const WET_FOR := 1.0        ## days
const DRY_PACE := 0.35
const MODEL := "res://art/models/village/crop_%s.glb"

var plant: Node3D           ## the crop model; its children Stage1 to Stage4 are shown in turn
var clock := Timer.new()    ## runs only while something grows here
var raining := Game.weather == "rain"

func _ready() -> void:
	add_to_group("soil")
	clock.wait_time = 2.0; clock.timeout.connect(tick); add_child(clock)
	Game.weather_changed.connect(_weather)
	Game.item_changed.connect(func(_i, _n) -> void: _show())
	Game.loaded.connect(func() -> void: raining = Game.weather == "rain"; _show())
	_show()

func state() -> Dictionary:
	return Game.flags.get(id, NEW)

static func now() -> float:
	return Game.day + Game.hour / 24.0

## 0 to 1 at this moment, if it rained (or not) since `at`
func grown(rain := Game.weather == "rain") -> float:
	return pace(state(), rain) if state().crop else 0.0

static func pace(s: Dictionary, rain: bool) -> float:
	var passed := maxf(now() - s.at, 0.0)
	var wet := passed if rain else clampf(s.wet - s.at, 0.0, passed)
	return minf(s.grown + (wet + (passed - wet) * DRY_PACE) / s.get("days", FARM.crops[s.crop].days), 1.0)

## Days this crop needs at this time of the year: twice as many when it is not its season.
static func days(crop: String) -> float: return FARM.crops[crop].days * (1.0 if Farm.grows_now(crop) else 2.0)

## "Radishes, ripe tomorrow", if they are watered until then.
static func soon(s: Dictionary) -> String:
	var left: float = (1.0 - pace(s, Game.weather == "rain")) * s.get("days", FARM.crops[s.crop].days); var name: String = FARM.crops[s.crop].many; name = name[0].to_upper() + name.substr(1)
	return FARM.prompts.today % name if left < 0.6 else FARM.prompts.in_a_day % name if left < 1.3 else FARM.prompts.in_days % [name, roundi(left)]

static func plant_words(crop: String) -> String: return FARM.prompts["dug" if Farm.grows_now(crop) else "slow"] % [FARM.crops[crop].many, Game.count("seed_" + crop)]

## Compost gives half as much again.
static func harvest(s: Dictionary, usual: int) -> int:
	var n := ceili(usual * 1.5) if s.get("fed", false) else usual
	Farm.count(s.crop, n, "grew"); return n

func _change(what: Dictionary) -> void:
	var s := state().duplicate()
	s.merge(what, true)
	Game.set_flag(id, s)
	_show()

## the soil dries by itself
func tick() -> void:
	if state().watered and Game.weather != "rain" and now() > state().wet:
		_change({"grown": grown(), "at": now(), "watered": false})
	else:
		_show()

## rain waters the bed when it starts, and again when it stops
func _weather(weather: String) -> void:
	if weather == "rain" or raining: soak()
	raining = weather == "rain"

## Water from the sky, or in the morning from the bamboo channel.
func soak() -> void: _change({"grown": grown(raining), "at": now(), "wet": now() + WET_FOR, "watered": true}.merged({"days": days(state().crop)} if state().crop else {}))

static func seeds() -> Array: return FARM.crops.keys().filter(func(crop: String) -> bool: return Game.count("seed_" + crop) > 0)

## The key for other seeds: the next kind you have.
static func other_seed() -> void:
	var mine := seeds()
	if mine: Game.flags.seed = mine[(mine.find(seed_in_pocket()) + 1) % mine.size()]; Game.item_changed.emit("seed_" + Game.flags.seed, Game.count("seed_" + Game.flags.seed))

## the seed you chose, or the one you have most of
static func seed_in_pocket() -> String:
	if Game.count("seed_" + Game.flags.get("seed", "")) > 0: return Game.flags.seed
	var best := ""
	for crop: String in FARM.crops:
		if Game.count("seed_" + crop) > (Game.count("seed_" + best) if best else 0): best = crop
	return best

func _show() -> void:
	var s := state()
	var words: Dictionary = FARM.prompts
	if clock.is_stopped() == (s.step == "growing"): clock.start() if s.step == "growing" else clock.stop()
	match s.step:
		"wild", "bare": prompt = words[s.step]
		"dug":
			var crop := seed_in_pocket()
			prompt = plant_words(crop) if crop else words.no_seeds
		"growing": prompt = words.ripe % FARM.crops[s.crop].many if grown() >= 1.0 else words.dry if not s.watered else words.feed % Game.count("compost") if _hungry() else soon(s)
	if not has_node("Weeds"): return
	$Weeds.visible = s.step == "wild"
	$Bare.visible = s.step in ["wild", "bare"]
	$Dug.visible = s.step in ["dug", "growing"]
	for soil: Node in [$Bare, $Dug]:
		for mesh: MeshInstance3D in soil.find_children("*", "MeshInstance3D", true, false): mesh.set_instance_shader_parameter("soaked", 1.0 if s.watered else 0.0)
	if plant and plant.name != "Crop_" + s.crop:
		plant.free()
		plant = null
	if s.crop == "": return
	if plant == null:
		plant = load(MODEL % s.crop).instantiate()
		plant.name = "Crop_" + s.crop
		$Dug.add_child(plant)
	var g := grown()
	var stage := clampi(1 + int(g * 3.0), 1, 4)          # four sizes; between them the plants stretch, so nothing jumps
	for i in range(1, 5): plant.get_node("Stage%d" % i).visible = i == stage
	plant.scale = Vector3.ONE * (1.0 if stage == 4 else lerpf(0.8, 1.15, fposmod(g * 3.0, 1.0)))

func rests() -> bool: return state().step == "growing" and grown() < 1.0 and state().watered and not _hungry() or state().step == "dug" and seed_in_pocket() == ""
func chooses() -> bool: return state().step == "dug" and seeds().size() > 1

func use() -> void:
	var s := state()
	var sound: String = {"wild": "sweep", "bare": "hoe", "dug": "plant" if seed_in_pocket() else "", "growing": "pick_crop" if grown() >= 1.0 else "water_plants" if not s.watered else "sweep" if _hungry() else ""}[s.step]
	if sound: Sound.play(sound, global_position); puff(self, {"sweep": "feed" if s.step == "growing" else "dig", "hoe": "dig", "plant": "plant", "water_plants": "water", "pick_crop": "pick"}[sound], global_position, 0.9); get_tree().call_group("hands", "act", {"sweep": "put" if s.step == "growing" else "vine", "hoe": "hoe", "plant": "plant", "water_plants": "water", "pick_crop": "pick"}[sound])
	match s.step:
		"wild": _change({"step": "bare"})
		"bare": _change({"step": "dug"})
		"dug":
			var crop := seed_in_pocket()
			if crop:
				Game.take("seed_" + crop)
				_change({"step": "growing", "crop": crop, "grown": 0.0, "at": now(), "days": days(crop), "fed": false})
		"growing":
			if grown() >= 1.0:
				Game.give(s.crop, harvest(s, int(FARM.crops[s.crop].gives)))
				_change({"step": "bare", "crop": "", "grown": 0.0})
			elif not s.watered:
				_change({"grown": grown(), "at": now(), "days": days(s.crop), "wet": now() + WET_FOR, "watered": true})
			elif _hungry(): Game.take("compost"); Game.set_flag("composted"); _change({"fed": true})
	super()

## What flies up when you work here: crumbs of earth, drops, leaves. One cloud for the whole farm.
const PUFFS := {"dust": Color(0.62, 0.60, 0.66), "dig": Color(0.33, 0.20, 0.12), "plant": Color(0.33, 0.20, 0.12), "feed": Color(0.20, 0.13, 0.09), "water": Color(0.62, 0.82, 0.95), "pick": Color(0.45, 0.68, 0.25)}
static var _cloud: CPUParticles3D
static func puff(by: Node, does: String, at: Vector3, wide := 0.3) -> void:
	if does == "pick": Joy.rise(by, "star", at + Vector3.UP * 0.4, 7, wide * 0.7)
	if not is_instance_valid(_cloud):
		_cloud = CPUParticles3D.new(); _cloud.top_level = true; _cloud.one_shot = true; _cloud.emitting = false; _cloud.amount = 22; _cloud.lifetime = 0.7; _cloud.explosiveness = 0.9; _cloud.mesh = BoxMesh.new(); _cloud.mesh.size = Vector3.ONE * 0.05; _cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var paint := StandardMaterial3D.new(); paint.vertex_color_use_as_albedo = true; paint.roughness = 1.0; _cloud.mesh.material = paint
		_cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _cloud.spread = 35.0; _cloud.direction = Vector3.UP; _cloud.gravity = Vector3(0, -7, 0); _cloud.angle_max = 90.0; by.add_child(_cloud)
	_cloud.global_position = at; _cloud.emission_box_extents = Vector3(wide, 0.05, wide); _cloud.color = PUFFS[does]; _cloud.scale_amount_min = 0.12 if does == "dust" else 0.4; _cloud.scale_amount_max = 0.5 if does == "dust" else 1.2          # dust hangs right before your eyes
	var high := 0.9 if does == "water" else 0.0; _cloud.global_position.y += high; _cloud.initial_velocity_min = 0.2 if high else 1.0; _cloud.initial_velocity_max = 0.6 if high else 2.2; _cloud.restart()

func _hungry() -> bool: return not state().get("fed", false) and Game.count("compost") > 0
