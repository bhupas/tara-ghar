extends Node
## Everything you hear. A name is a file name in audio/: fx and step hold numbered variants, loop repeats, music is a mood.
## The scene holds what is always there (birds, wind, river, tyres, music); this decides how loud each one is right now.

## Metres at which a sound is still at full strength. It fades from there and is gone at 25 times as far. Others: 4.
const REACH := {"dog_bark": 14.0, "rooster": 22.0, "goat": 10.0, "cow": 14.0, "cow_bell": 9.0, "crow": 18.0, "owl": 30.0,
	"cuckoo": 30.0, "frog": 7.0, "chicken": 6.0, "duck": 7.0, "hammer": 9.0, "forge": 26.0, "voices": 8.0, "pots": 7.0,
	"door_fall": 12.0, "bell_bike": 9.0, "temple_bell": 120.0, "thunder_far": 120.0, "thunder_near": 120.0, "bus_horn": 40.0, "bus": 12.0,
	"sheep": 12.0, "sheep_bell": 8.0, "crow_many": 25.0, "cat_answer": 30.0, "crowd_happy": 12.0, "splash_colour": 7.0, "machine_turn": 7.0, "machine_done": 12.0,
	"swing_creak": 6.0, "kite_wind": 8.0, "kite_flutter": 14.0, "hand_bell": 20.0, "kids": 20.0, "wash": 5.0, "chirp": 5.0,
	"kettle": 3.0, "pour_tea": 2.5, "log_drop": 6.0, "sweep": 3.0, "hoe": 3.0}
## Milliseconds before one of these is heard again: five presents in one moment are one small sound, and nobody talks over themselves.
const GAPS := {"got": 120, "tick": 60, "plank": 90, "wings": 250, "fond": 400, "voice_man": 900, "voice_woman": 900, "voice_child": 900}
## Nobody speaks words here. Whoever says something hums a little: whose voice it is, and how high (1: as it was made).
const VOICES := {"hajurba": ["man", 0.84], "bir": ["man", 0.9], "hari": ["man", 1.0], "gopal": ["man", 0.95], "ram": ["man", 0.92], "rajan": ["man", 1.16], "lal": ["man", 0.88], "tashi": ["man", 1.04],
	"bhupas": ["man", 1.1], "homecomer": ["man", 1.08], "terracer": ["man", 0.94], "farmer": ["man", 0.97], "buyer": ["man", 1.06], "seedman": ["man", 0.9], "herder": ["man", 1.0], "fruiterer": ["woman", 0.9],
	"cook": ["woman", 0.88], "trader": ["man", 0.96], "idler": ["man", 1.03], "porter": ["woman", 1.0], "kiran": ["man", 1.12], "pasang": ["man", 1.0], "sandeep": ["child", 0.86], "suman": ["child", 0.84], "sagar": ["child", 0.88],
	"maya": ["woman", 0.96], "suntali": ["woman", 1.05], "dolma": ["woman", 0.86], "sarita": ["woman", 1.0], "kamala": ["woman", 0.84], "anju": ["woman", 1.12], "aunt": ["woman", 0.92], "basketwoman": ["woman", 1.02],
	"carrier": ["woman", 1.0], "waterwoman": ["woman", 1.08], "grandmother": ["woman", 0.82], "clothier": ["woman", 0.98], "potwoman": ["woman", 0.94], "shopper": ["woman", 1.1], "nirmala": ["woman", 1.04], "sunita": ["woman", 1.12],
	"asha": ["child", 1.0], "nima": ["child", 0.92], "pema": ["child", 1.08], "sanu": ["child", 1.16], "boy": ["child", 0.96], "girl": ["child", 1.12]}
## The farms, pens and resting places along the roads, and what is heard at each by day: about once in so many seconds.
static var BESIDE: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/roadside.json"))
const AT_WORK := {"goats": {"goat": 25, "sheep_bell": 7}, "buffalo": {"cow": 60, "cow_bell": 10}, "farm": {"wash": 16, "pots": 30}, "wood": {"log_drop": 30}, "harvest": {"basket": 9, "sweep": 11},
	"garden": {"chirp": 9}, "orchard": {"chirp": 6}, "rest": {"chirp": 7}, "hives": {"chirp": 14}, "shrine": {"chirp": 14}}
const TYRES := {"dirt": "tyre_dirt", "gravel": "tyre_gravel", "stone": "tyre_stone", "wood": "tyre_stone", "grass": "tyre_grass",
	"leaves": "tyre_grass", "snow": "tyre_grass", "mud": "tyre_wet", "water": "tyre_wet"}
## Seconds from silence to full strength, by the branch of the scene. Loops from loop(): half a second.
const FADES := {"Weather": 3.0, "Roof": 0.4, "Places": 1.0, "Bike": 0.2, "Kitler": 1.5, "Music": 5.0}
const STORY_MOODS := ["arrival", "house_dark", "kitler"]   ## these come back until the story moves on; after all others the music follows place, season, weather and hour
## What a season does to the voices of the valley. Autumn, and what is not named: 1.
const YEAR := {
	"winter": {"birds_dawn": 0.4, "birds_day": 0.4, "insects": 0.0, "bees": 0.0, "crickets": 0.15, "river": 0.7, "stream": 0.6, "falls": 0.8},
	"spring": {"birds_dawn": 1.4, "birds_day": 1.5, "insects": 0.6, "crickets": 0.7},
	"monsoon": {"insects": 1.4, "crickets": 1.2, "river": 1.6, "stream": 1.8, "falls": 1.5},
	"dashain": {"stream": 1.3, "river": 1.2}}
const MUSIC := 0.6
const AMBIENT := 0.45         ## weather, water, insects and far-off life stay behind the music, the voices and your own hands
const TICK := 0.1

var _shots := {}
var _steps := {}
var _songs := {}
var _files := []
var _task := WorkerThreadPool.add_task(_fetch.bind(_files))          ## 250 small files: read beside the title, not before it
var _loops := {}              ## name: its players, one for each place
var _carried := {}            ## player: the Node3D it moves with
var _aim := {}                ## player: the strength it is fading to
var _missing := {}
var _tick := 0.0
var _inside := 0.0            ## 0 outdoors, 1 indoors, smooth
var _under_roof := false
var _levels := {}
var _ride := {}
var _ride_left := 0.0
var _purr := 0.0
var _purr_left := 0.0
var _along := {"river": PackedVector3Array(), "stream": PackedVector3Array(), "falls": PackedVector3Array(), "bees": PackedVector3Array(), "flags": PackedVector3Array(), "leaves": PackedVector3Array()}   ## where a loop is heard, pairs of points: from here to there, or twice the same spot
var _last := {}               ## name: when it was last heard, for GAPS
var _rolled := 0.0            ## metres since the last plank of a bridge
var _homes: Array[Vector3] = []
var _forge: Vector3
var _tea: Vector3
var _school: Vector3
var _mood := ""
var _song := ""               ## the piece that plays or played last
var _now := false             ## a new mood does not wait for the rest to end
var _quiet := 0.0             ## seconds since the last piece ended
var _rest := 60.0
@onready var _singer: AudioStreamPlayer = get_node_or_null("Music/MusicA")
@onready var radio: Radio = get_node_or_null("Radio")          ## the one on the tablet; while it plays the valley has no music of its own

func _ready() -> void:
	Game.lamp_lit.connect(func(_id: int) -> void: Touch.buzz(90, 0.5))
	_find_water(Ground.world.river, "river")
	for stream: Array in Ground.world.streams: _find_water(stream, "stream")
	for home: Dictionary in Ground.world.homes:
		if home.id == "forge": _forge = _spot(home)
		if home.id == "tea": _tea = _spot(home)
		if home.id == "school": _school = _spot(home)
		if not home.id.begins_with("empty"): _homes.append(_spot(home))
	for place: Dictionary in BESIDE:
		if place.kind == "farm": _homes.append(_beside(place))
		var id: String = {"hives": "bees", "shrine": "flags", "rest": "leaves"}.get(place.kind, "")
		if id: _along[id].append_array([_beside(place), _beside(place)])
	for id: String in ["prayer_flags", "pass", "roadside_chautari"]: _along.flags.append_array([_place(id), _place(id)])
	for id: String in ["chautari", "swing_tree", "walnut_tree", "roadside_chautari"]: _along.leaves.append_array([_place(id), _place(id)])
	_along.bees.append_array([_place("honey_hut"), _place("honey_hut")])
	for player in find_children("*", "", true, false):
		if "stream" in player and player != radio: _aim[player] = 0.0
	if _singer:
		$Places/market.position = _place("market")
		$Places/feast.position = _place("market") + Vector3(3, 0, 17)          # the festival ground, see far_place() in tools/village_scene.gd
	else: set_process(false)       # as a bare script, before core loads the scene, it only plays single sounds

static func _fetch(into: Array) -> void:
	var songs := {}
	for file in ResourceLoader.list_directory("res://audio/music"):
		if file.ends_with(".ogg"): songs[file.get_basename()] = load("res://audio/music/" + file)
	into.append_array([_gather("fx", 0.6), _gather("step", 1.2), songs])

## Nobody may touch the three lists before their files are read.
func _here() -> void:
	if _task < 0: return
	WorkerThreadPool.wait_for_task_completion(_task); _task = -1
	_shots = _files[0]; _steps = _files[1]; _songs = _files[2]

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE: _here()

static func _gather(folder: String, semitones: float) -> Dictionary:
	var found := {}
	for file in ResourceLoader.list_directory("res://audio/" + folder):
		if file.get_extension() not in ["ogg", "wav"]: continue
		var id := file.left(file.rfind("_"))
		if not found.has(id):
			found[id] = AudioStreamRandomizer.new()
			found[id].random_pitch_semitones = semitones
		found[id].add_stream(-1, load("res://audio/%s/%s" % [folder, file]))
	return found

func _find_water(points: Array, id: String) -> void:
	for i in range(0, points.size() - 3, 3):
		var a := Vector3(points[i][0], points[i][1], points[i][2])
		var b := Vector3(points[i + 3][0], points[i + 3][1], points[i + 3][2])
		var steep := id == "river" and a.y - b.y > 0.5 * Vector2(a.x - b.x, a.z - b.z).length()
		_along["falls" if steep else id].append_array([a, b])

func _spot(place: Dictionary) -> Vector3:
	return Vector3(place.x, place.y + 1.5, place.z)

func _beside(place: Dictionary) -> Vector3: return Ground.on(place.x, place.z) + Vector3.UP * 1.5

func _place(id: String) -> Vector3:
	var p: Array = Ground.world.places[id]
	return Vector3(p[0], p[1] + 1.5, p[2])

# ---- what others call

## One sound, in the world at a spot or close by. A random variant, never twice the same way.
func play(id: String, at: Variant = null, db := 0.0, pitch := 1.0) -> void:
	_here()
	if id in GAPS:
		if Time.get_ticks_msec() - _last.get(id, -9999) < GAPS[id]: return
		_last[id] = Time.get_ticks_msec()
	if _shots.has(id): _once(_shots[id], at, db, REACH.get(id, 4.0), pitch)
	else: _miss("sound", id)
	var eye := get_viewport().get_camera_3d()
	if id in Touch.FELT and (at == null or eye and eye.global_position.distance_to(at) < 5.0): Touch.buzz.callv(Touch.FELT[id])          # what happens farther off is only heard

## Somebody says something, or greets you: a few hummed syllables from where they are. Who is not to be seen hums from behind the door.
func speak(who: String, at: Variant = null, db := 0.0) -> void:
	if who == "market": who = "suntali"
	if who not in VOICES: return
	if at == null:
		for one in get_tree().get_nodes_in_group("villagers"): if one.who == who and one.visible: at = one.global_position + Vector3.UP * 1.4
	play("voice_" + VOICES[who][0], at, db, VOICES[who][1])

## One footstep. speed 1 is walking.
func step(surface: String, speed := 1.0) -> void:
	_here()
	if not _steps.has(surface): return _miss("ground", surface)
	var db := linear_to_db(clampf(speed, 0.3, 1.6)) - 11.0          # you hear them, but the valley is louder
	_once(_steps[surface], null, db)
	if Game.weather == "rain" and not _under_roof and surface not in ["snow", "water"]:
		_once(_steps.wet, null, db - 5.0)

## Call it every frame while riding; it stops by itself. metres per second.
func bike(speed: float, surface: String, pedalling := false) -> void:
	var pace := clampf(speed / 7.0, 0.0, 1.2)
	var tyre: String = "tyre_wet" if Game.weather == "rain" and not _under_roof else TYRES.get(surface, "tyre_dirt")
	_ride = {tyre: sqrt(pace) * 0.17, "ride_wind": pace * pace * 0.12, "chain" if pedalling else "freewheel": minf(pace, 0.35) * 0.4}
	_ride_left = 0.25
	if surface == "wood": _rolled += absf(speed) * get_physics_process_delta_time()
	if _rolled > 1.1: _rolled = randf_range(0.0, 0.3); play("plank")
	if not is_processing(): return
	for player: AudioStreamPlayer in $Bike.get_children():
		player.pitch_scale = 0.75 + 0.4 * pace

## Kitler is this many metres away. Fades some seconds after the last call.
func purr(distance: float) -> void:
	_purr = maxf(exp(-distance / 26.0) - 0.03, 0.0)      # still a tenth of it at 55 m, gone at 90
	_purr_left = 4.0

## A sound that lasts: "stove", "kitchen", "tap", "bus". at is a spot, or a Node3D that carries it along.
## Two spots more than 2 m apart are two sounds. Off without a spot stops all.
func loop(id: String, on: bool, at: Variant = null, pitch := 1.0) -> void:
	var carrier: Node3D = at if at is Node3D else null
	if carrier: at = carrier.global_position
	for player: Node in _loops.get(id, []):
		if at == null or not player is Node3D or (_carried.get(player) == carrier if carrier else player.global_position.distance_to(at) < 2.0):
			_aim[player] = float(on)
			player.pitch_scale = pitch
			if on:
				if at != null and player is Node3D: player.global_position = at
				return
	if not on: return
	var path := "res://audio/loop/%s.ogg" % id
	if not ResourceLoader.exists(path): return _miss("loop", id)
	var player := _player(load(path), at, 0.0, REACH.get(id, 4.0))
	player.volume_linear = 0.0
	player.pitch_scale = pitch
	if carrier: _carried[player] = carrier
	_loops.get_or_add(id, []).append(player)
	_aim[player] = 1.0

## The music for this part of the story. "" is silence. Everyday moods start the everyday music, which then follows the place.
func mood(id: String) -> void:
	if id != "" and not ResourceLoader.exists("res://audio/music/%s.ogg" % id): return _miss("mood", id)
	if id == _mood: return
	_mood = id
	_now = id != ""

# ---- how it works

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	_ride_left -= delta
	_purr_left -= delta
	_tick -= delta
	if _tick <= 0.0:
		_tick = TICK
		_levels = {}
		if camera: _listen(camera.global_position)
		if _purr_left > 0.0 and _purr > 0.85 and fmod(_purr_left, 1.4) > 0.3: Touch.buzz(25, 0.15)          # within three metres you feel him purr, breath by breath
		_aims()
	var inside := move_toward(_inside, float(_under_roof), delta / 0.4)
	if inside != _inside:
		_inside = inside
		_walls()
	for player: Node3D in _carried:
		if is_instance_valid(_carried[player]): player.global_position = _carried[player].global_position
	_sing(delta, camera)
	_fade(delta)

## What every sound of the scene is fading to.
func _aims() -> void:
	for player: Node in _aim:
		var id := player.name
		if player.get_parent().name == "Bike": _aim[player] = _ride.get(id, 0.0) if _ride_left > 0.0 else 0.0
		elif id == "purr": _aim[player] = _purr if _purr_left > 0.0 else 0.0
		elif player.get_parent().name in ["Weather", "Roof", "Places"]: _aim[player] = _levels.get(id, 0.0) * AMBIENT

## Outside, heard through the walls.
func _walls() -> void:
	var bus := AudioServer.get_bus_index("Outside")
	AudioServer.set_bus_volume_db(bus, -9.0 * _inside)
	AudioServer.set_bus_effect_enabled(bus, 0, _inside > 0.0)
	AudioServer.get_bus_effect(bus, 0).cutoff_hz = 20000.0 * pow(0.045, _inside)

func _fade(delta: float) -> void:
	for player: Node in _aim:
		var now := move_toward(player.volume_linear, _aim[player], delta / FADES.get(player.get_parent().name, 0.5))
		if now != player.volume_linear: player.volume_linear = now
		if now == 0.0:
			if player.playing: player.stop()
		elif not player.playing and player.stream.loop:
			player.play(randf() * player.stream.get_length())

func _listen(ear: Vector3) -> void:
	_under_roof = indoors(ear)
	_levels = levels(ear)
	for id: String in _along:
		var spot := _nearest(_along[id], ear)
		$Places.get_node(id).global_position = spot
		_levels[id] = _levels.get(id, YEAR.get(_season(), {}).get(id, 1.0)) if ear.distance_to(spot) < $Places.get_node(id).max_distance else 0.0
	for id: String in _loops:
		for player: Node in _loops[id]:
			if player is AudioStreamPlayer3D: player.bus = _bus(player.global_position)
	_life(ear)

## Inside one of the boxes in the group "indoors", or this close to one.
func indoors(at: Vector3, margin := 0.0) -> bool:
	for area in get_tree().get_nodes_in_group("indoors"):
		for part in area.get_children():
			if part is CollisionShape3D and part.shape is BoxShape3D:
				var p: Vector3 = (part.global_transform.affine_inverse() * at).abs() - part.shape.size / 2.0
				if maxf(p.x, maxf(p.y, p.z)) <= margin: return true
	return false

func _nearest(lines: PackedVector3Array, ear: Vector3) -> Vector3:
	var best := Vector3.INF
	for i in range(0, lines.size(), 2):
		var p := Geometry3D.get_closest_point_to_segment(ear, lines[i], lines[i + 1])
		if p.distance_squared_to(ear) < best.distance_squared_to(ear): best = p
	return best

## 1 between these hours, 0 outside them, with a soft change.
func _during(from: float, to: float, soft := 0.6) -> float:
	return smoothstep(from - soft, from + soft, Game.hour) * (1.0 - smoothstep(to - soft, to + soft, Game.hour))

func _is(from: float, to: float) -> bool:
	return Game.hour >= from and Game.hour < to

## How loud weather, animals and people in general are for somebody who stands here now.
func levels(ear: Vector3) -> Dictionary:
	var rain := float(Game.weather == "rain")
	var cheer: float = {"mist": 0.6, "overcast": 0.7, "rain": 0.15}.get(Game.weather, 1.0)
	var forest := Ground.kind(ear.x, ear.z).b
	var warm := 1.0 - smoothstep(180.0, 320.0, ear.y)
	var high := smoothstep(110.0, 350.0, ear.y)
	var pond := 1.0 - smoothstep(10.0, 70.0, ear.distance_to(_pond()))
	var feast := (Game.has_flag("holi_day") or Game.has_flag("tihar")) and _is(17.0, 22.5)
	var now := {
		"birds_dawn": _during(5.2, 8.5) * cheer * lerpf(0.6, 1.0, forest),
		"birds_day": _during(8.5, 18.0) * cheer * lerpf(0.4, 1.0, forest),
		"insects": _during(10.5, 16.5, 1.0) * cheer * warm,
		"crickets": (1.0 - _during(5.0, 18.8)) * warm * lerpf(1.0, 0.3, rain) * lerpf(0.6, 1.0, pond),
		"wind": minf(0.1 + 0.8 * high + 0.15 * rain, 1.0),
		"trees": forest * lerpf(0.4, 0.8, high),
		"rain": rain,
		"rain_roof": rain * float(_under_roof) * 0.7,
		"market": float(_market_open()) * lerpf(1.0, 0.5, rain),
		"feast": float(feast),
		"bees": _during(8.0, 17.0, 1.0) * warm * (1.0 - rain),
		"flags": lerpf(0.5, 1.0, maxf(high, rain)),
		"leaves": 0.6,
	}
	var year: Dictionary = YEAR.get(_season(), {})
	for id: String in year:
		if now.has(id): now[id] *= year[id]
	return now

func _season() -> String: return Game.flags.get("season", "autumn")

func _pond() -> Vector3:
	return Vector3(Ground.world.pond[0], Ground.world.pond[1], Ground.world.pond[2])

func _market_open() -> bool:
	return _is(7.0, 11.0) or _is(15.0, 18.0)

## The small things that happen now and then.
func _life(ear: Vector3) -> void:
	var dry := Game.weather != "rain"
	var day := _is(6.0, 18.3)
	var season := _season()
	var forest := Ground.kind(ear.x, ear.z).b > 0.5
	var away := ear + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(40.0, 90.0)
	var near := Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
	var home: Vector3 = _homes[0]
	for h in _homes:
		if h.distance_squared_to(ear) < home.distance_squared_to(ear): home = h
	if _is(4.5, 7.5): _maybe("rooster", 14, _homes.pick_random(), ear)
	if Game.has_flag("bell_rung") and (_is(5.4, 6.2) or _is(17.8, 18.6)): _maybe("temple_bell", 20, _place("temple"), ear)
	if _is(8.0, 11.5) or _is(13.0, 17.0): _maybe("forge", 7, _forge, ear)
	_maybe("dog_bark", 35, _homes.pick_random(), ear)
	if not dry and not (season == "monsoon" and Game.hour > 16.5): _maybe("thunder_far", 75, away, ear)          # then season.gd brings the thunder
	if day and dry:
		_maybe("crow", 60, away, ear)
		if forest and season in ["spring", "monsoon"]: _maybe("cuckoo", 15, away, ear)
	if day and dry:
		var place: Dictionary = BESIDE[0]
		for one: Dictionary in BESIDE:
			if Vector2(one.x - ear.x, one.z - ear.z).length_squared() < Vector2(place.x - ear.x, place.z - ear.z).length_squared(): place = one
		for id: String in AT_WORK[place.kind]: _maybe(id, AT_WORK[place.kind][id], _beside(place) + near * 0.5, ear, AMBIENT * (0.5 if id in ["goat", "cow", "log_drop"] else 1.0))
		if _is(9.0, 15.4): _maybe("kids", 22, _school, ear)
		_maybe("wash", 45, home + near, ear)
	if _is(6.5, 20.0):
		_maybe("kettle", 40, _tea, ear)
		_maybe("pour_tea", 30, _tea, ear)
		_maybe("cup", 16, _tea, ear)
	if randf() < TICK / 8.0: _chat(ear)
	if day:
		_maybe("chicken", 18, home + near, ear)
		_maybe("goat", 30, home + near * 3.0, ear)
		_maybe("cow", 70, home + near * 3.0, ear)
		_maybe("cow_bell", 25, home + near * 3.0, ear)
	else:
		_maybe("owl", 50, away, ear)
		if season != "winter": _maybe("frog", 1.5, _pond() + near, ear)
	if season == "monsoon" and ear.y < 200.0 and (not day or not dry): _maybe("frog", 0.7, ear.lerp(away, 0.4), ear)          # every rice field is a pond
	if Game.has_flag("tihar_night") and _is(17.0, 22.0): _maybe("hand_bell", 3, _homes.pick_random(), ear)
	if _is(17.8, 20.5):
		_maybe("voices", 9, home, ear)
		_maybe("pots", 8, home, ear)
	if _market_open():
		var stall := _place("market") + near * 1.5
		_maybe("basket", 4, stall, ear)
		_maybe("coins", 9, stall, ear)
		_maybe("scales", 14, stall, ear)
		_maybe("chicken", 20, stall, ear)

## Two who talk with each other near you.
func _chat(ear: Vector3) -> void:
	var near := get_tree().get_nodes_in_group("villagers").filter(func(one: Node3D) -> bool: return one.visible and one.pose.get_slice(" ", 0) in ["chat", "bargain", "laugh", "serve"] and one.global_position.distance_to(ear) < 12.0)
	if near: var one: Node3D = near.pick_random(); speak(one.who, one.global_position + Vector3.UP * 1.4, -5.0)

## About once in so many seconds, if it can be heard at all.
func _maybe(id: String, every: float, at: Vector3, ear: Vector3, loud := AMBIENT) -> void:
	if randf() < TICK / every and at.distance_to(ear) < REACH.get(id, 4.0) * 25.0: play(id, at, linear_to_db(loud))

func _bus(at: Variant) -> StringName:
	return &"Effects" if at == null or indoors(at, 0.4) else &"Outside"

func _player(stream: AudioStream, at: Variant, db: float, reach: float, pitch := 1.0) -> Node:
	var player: Node = AudioStreamPlayer.new() if at == null else AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = db
	player.pitch_scale = pitch
	player.bus = _bus(at)
	add_child(player)
	if at != null:
		player.unit_size = reach
		player.max_db = db
		player.max_distance = reach * 25.0
		player.global_position = at
	return player

func _once(stream: AudioStream, at: Variant, db: float, reach := 4.0, pitch := 1.0) -> void:
	var player := _player(stream, at, db, reach, pitch)
	player.finished.connect(player.queue_free)
	player.play()

func _miss(what: String, id: String) -> void:
	if not _missing.has(what + id):
		_missing[what + id] = true
		push_warning("Sound: no %s is called '%s'" % [what, id])

## A piece, a long rest, another piece. A new place may shorten the rest, but never cuts a piece off.
func _sing(delta: float, camera: Camera3D) -> void:
	if _task >= 0 and not WorkerThreadPool.is_task_completed(_task): return
	_here()
	if _mood == "":
		_aim[_singer] = 0.0
		return
	radio.hushed = _mood != "home"          # an hour of the story has its own
	if radio.state == "live" and not radio.hushed: _aim[_singer] = 0.0; return
	if _singer.playing and _aim[_singer] > 0.0:
		_quiet = 0.0
		if not _now: return
	_quiet += delta
	var next := _mood if _now or _mood in STORY_MOODS or camera == null else choice(camera.global_position)
	if not _now and _quiet < _rest and (next == _song or _quiet < 25.0): return
	_aim[_singer] = 0.0
	var before := _singer
	_singer = $Music/MusicB if _singer == $Music/MusicA else $Music/MusicA
	_singer.stream = _songs[next]
	_singer.volume_linear = 0.0 if before.playing else MUSIC
	_singer.play()
	_aim[_singer] = MUSIC
	_song = next
	_now = false
	_rest = randf_range(50.0, 130.0)

## The everyday mood of a spot, now.
func choice(ear: Vector3) -> String:
	var season := _season()
	if Game.weather == "rain": return "monsoon" if season == "monsoon" and _is(5.0, 18.0) else "rain"
	if season == "tihar" and _is(17.0, 22.0): return "tihar"
	if not _is(5.0, 19.5): return "night"
	if ear.y > 330.0: return "high_pass"
	if Game.has_flag("holi_day") and ear.distance_to($Places/feast.global_position) < 70.0: return "holi"
	if _market_open() and ear.distance_to(_place("market")) < 60.0: return "market"
	if ear.distance_to(_place("tara_ghar")) < 90.0: return "home"
	if Ground.kind(ear.x, ear.z).b > 0.5: return "forest"
	return "dashain" if season == "dashain" else "village"
