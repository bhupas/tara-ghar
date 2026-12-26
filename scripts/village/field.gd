class_name Field extends Interactable
## The old field beside the house: 120 squares of one metre. You dig the ones you like, choose a seed, water and pick.
## Hold the key and walk, and every next square gets the same. What stands where is Game.flags.field: {number of the square: {crop, grown, at, wet}}.
## How things grow is the same as in the beds (bed.gd). Drawn with one MultiMesh for each crop and size.

const CORNER := Vector2(311, 92)          ## shaders/world/carpet.gdshader knows it too: no grass on dug squares
const WIDE := 12
const DEEP := 10
const EMPTY := {"crop": "", "grown": 0.0, "at": 0.0, "wet": 0.0}
const SOUNDS := {"dig": "hoe", "plant": "plant", "water": "water_plants", "feed": "sweep", "pick": "pick_crop"}

var here := -1                            ## the square you look at
var _does := ""                           ## what you do as long as the key is held
var _next := ""                           ## what the key would do here: dig, plant, water, feed, pick, or nothing
var _drawn := {}                          ## "radish3", "dry", "soaked": its MultiMesh
var _heights: PackedFloat32Array = []
var _raining := Game.weather == "rain"
var _frame: MeshInstance3D
var _wait := 0.0

func _ready() -> void:
	add_to_group("soil")
	for i in WIDE * DEEP: var p := middle(i); _heights.append(Ground.height(p.x, p.y))
	for crop: String in Bed.FARM.crops: _load("square_" + crop, func(n: int) -> String: return "%s%d" % [crop, n + 1])
	_load("square_soil", func(_n: int) -> String: return "dry"); _load("square_soil", func(_n: int) -> String: return "soaked")
	_drawn.soaked.get_meta("by").set_instance_shader_parameter("soaked", 1.0)
	_frame = MeshInstance3D.new(); _frame.mesh = _corners(); _frame.top_level = true; _frame.visible = false; add_child(_frame)
	Game.weather_changed.connect(_weather); Game.item_changed.connect(func(_item: String, _n: int) -> void: _look())
	Game.loaded.connect(func() -> void: _raining = Game.weather == "rain"; show_all())
	show_all()

static func middle(i: int) -> Vector2: return CORNER + Vector2(i % WIDE + 0.5, i / WIDE + 0.5)
static func squares() -> Dictionary: return Game.flags.get("field", {})

## Squares with something in wet soil, for the story.
static func well_kept() -> int:
	return squares().values().filter(func(s: Dictionary) -> bool: return s.crop and (Game.weather == "rain" or Bed.now() <= s.wet)).size()

func _load(file: String, title: Callable) -> void:
	var model: Node = load("res://art/models/village/%s.glb" % file).instantiate(); var parts := model.find_children("*", "MeshInstance3D", true, false)
	for n in parts.size():
		var many := MultiMesh.new(); many.transform_format = MultiMesh.TRANSFORM_3D; many.mesh = parts[n].mesh; many.instance_count = WIDE * DEEP; many.visible_instance_count = 0
		var by := MultiMeshInstance3D.new(); by.multimesh = many; by.top_level = true; by.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; by.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; by.visible = false
		by.custom_aabb = AABB(Vector3(CORNER.x - 1, global_position.y - 2, CORNER.y - 1), Vector3(WIDE + 2, 6, DEEP + 2)); by.visibility_range_end = 110.0
		many.set_meta("by", by); _drawn[title.call(n)] = many; add_child(by)
	model.free()

func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 2.0
		if squares().values().any(func(s: Dictionary) -> bool: return s.crop != ""): show_all(); if here >= 0: _look()
	var camera := get_viewport().get_camera_3d(); var was := here; here = -1
	if camera and enabled and Game.has_flag("has_seeds") and camera.global_position.distance_squared_to(global_position) < 200.0:
		var from := camera.global_position; var way := -camera.global_basis.z
		if way.y < -0.2:
			var spot := from + way * (global_position.y - from.y) / way.y; var q := Vector2i((Vector2(spot.x, spot.z) - CORNER).floor())
			if Rect2i(0, 0, WIDE, DEEP).has_point(q) and from.distance_to(spot) < 3.2: here = q.y * WIDE + q.x
	if here != was: _look()
	if not Input.is_action_pressed("use"): _does = ""
	elif here != was and _next and _does in ["", _next]: use()

## What can be done with the square in front of you.
func _look() -> void:
	_frame.visible = here >= 0; _next = _can(here) if here >= 0 else ""; prompt = ""
	if here < 0: return
	var p := middle(here); _frame.position = Vector3(p.x, _heights[here] + 0.06, p.y); _frame.scale = Vector3.ONE * (3.0 if _wide(_next) else 1.0)
	var words: Dictionary = Bed.FARM.prompts
	match _next:
		"dig": prompt = words.bare
		"plant": prompt = Bed.plant_words(Bed.seed_in_pocket())
		"water": prompt = words.dry
		"feed": prompt = words.feed % Game.count("compost")
		"pick": prompt = words.ripe % Bed.FARM.crops[squares()[here].crop].many
		_: prompt = Bed.soon(squares()[here]) if squares()[here].crop else words.no_seeds

func _can(i: int) -> String:
	if not squares().has(i): return "dig"
	var s: Dictionary = squares()[i]; var rain := Game.weather == "rain"
	if s.crop == "": return "plant" if Bed.seed_in_pocket() else ""
	if Bed.pace(s, rain) >= 1.0: return "pick"
	if not rain and Bed.now() > s.wet: return "water"
	return "feed" if not s.get("fed", false) and Game.count("compost") else ""

## With the right tool from the market one press does the squares all round as well.
func _wide(does: String) -> bool: return Bed.FARM.tools.keys().any(func(tool: String) -> bool: return does in Bed.FARM.tools[tool] and Game.has_flag("tool_" + tool))

func rests() -> bool: return _next == ""
func chooses() -> bool: return _next == "plant" and Bed.seeds().size() > 1

func use() -> void:
	if _next == "": return
	_does = _next; var p := middle(here); Sound.play(SOUNDS[_does], Vector3(p.x, _heights[here], p.y)); Bed.puff(self, _does, Vector3(p.x, _heights[here] + 0.1, p.y), 1.2 if _wide(_does) else 0.35); get_tree().call_group("hands", "act", {"dig": "hoe", "feed": "put"}.get(_does, _does))
	var all := {}; var got := {}; var round := 1 if _wide(_does) else 0; var seed := Bed.seed_in_pocket(); var most := Game.count("seed_" + seed) if _does == "plant" else Game.count("compost") if _does == "feed" else 9
	for y in range(-round, round + 1): for x in range(-round, round + 1):
		var q := Vector2i(here % WIDE + x, here / WIDE + y); var i := q.y * WIDE + q.x
		if not Rect2i(0, 0, WIDE, DEEP).has_point(q) or _can(i) != _does or all.size() >= most: continue
		var s: Dictionary = squares().get(i, EMPTY).duplicate(); all[i] = s
		match _does:
			"plant": s.merge({"crop": seed, "grown": 0.0, "at": Bed.now(), "days": Bed.days(seed), "fed": false}, true)
			"water": s.merge({"grown": Bed.pace(s, false), "at": Bed.now(), "days": Bed.days(s.crop), "wet": Bed.now() + Bed.WET_FOR}, true)
			"feed": s.fed = true
			"pick": got[s.crop] = got.get(s.crop, 0) + Bed.harvest(s, int(Bed.FARM.crops[s.crop].square)); s.crop = ""
	_change(all)
	if _does == "plant": Game.take("seed_" + seed, all.size())
	if _does == "feed": Game.take("compost", all.size()); Game.set_flag("composted")
	for crop: String in got: Game.give(crop, got[crop])
	super()

func _change(what: Dictionary) -> void:
	Game.set_flag("field", squares().merged(what, true)); show_all(); _look()

## Rain waters everything when it starts, and again when it stops.
func _weather(weather: String) -> void:
	if weather == "rain" or _raining: soak()
	_raining = weather == "rain"; show_all(); _look()

func soak() -> void:
	var all := {}
	for i: int in squares(): var s: Dictionary = squares()[i]; all[i] = s.merged({"grown": Bed.pace(s, _raining) if s.crop else 0.0, "at": Bed.now(), "wet": Bed.now() + Bed.WET_FOR}.merged({"days": Bed.days(s.crop)} if s.crop else {}), true)
	if all: _change(all)

func show_all() -> void:
	var count := {}; var bits := [0, 0, 0, 0]; var rain := Game.weather == "rain"
	for i: int in squares():
		var s: Dictionary = squares()[i]; bits[i / 30] |= 1 << (i % 30)
		var p := middle(i); var at := Transform3D(Basis.from_euler(Vector3(0, PI if (i * 7) % 3 == 1 else 0.0, 0)), Vector3(p.x, _heights[i], p.y))
		_put(count, "soaked" if rain or Bed.now() <= s.wet else "dry", at)
		if s.crop == "": continue
		var g := Bed.pace(s, rain); var stage := clampi(1 + int(g * 3.0), 1, 4)
		_put(count, "%s%d" % [s.crop, stage], at.scaled_local(Vector3.ONE * (1.0 if stage == 4 else lerpf(0.8, 1.15, fposmod(g * 3.0, 1.0)))))
	for what: String in _drawn: _drawn[what].visible_instance_count = count.get(what, 0); _drawn[what].get_meta("by").visible = what in count
	RenderingServer.global_shader_parameter_set("dug", Vector4i(bits[0], bits[1], bits[2], bits[3]))

func _put(count: Dictionary, what: String, at: Transform3D) -> void:
	_drawn[what].set_instance_transform(count.get_or_add(what, 0), at); count[what] += 1

## Four golden corners round the square.
func _corners() -> Mesh:
	var tool := SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn in 4:
		var b := Basis(Vector3.UP, turn * PI / 2.0)
		for r: Rect2 in [Rect2(-0.48, -0.48, 0.22, 0.035), Rect2(-0.48, -0.48, 0.035, 0.22)]:
			for c: Vector2 in [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position, r.end, r.position + Vector2(0, r.size.y)]: tool.add_vertex(b * Vector3(c.x, 0.12, c.y))
	var gold := StandardMaterial3D.new(); gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; gold.albedo_color = Color(1.0, 0.82, 0.4, 0.8); gold.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gold.no_depth_test = true; gold.cull_mode = BaseMaterial3D.CULL_DISABLED; gold.disable_fog = true
	tool.set_material(gold); return tool.commit()
