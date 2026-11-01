extends Node3D
## The real player walks, and rides the real bicycle, over every bridge both ways, and between the house and the tea shop, where the story sends you.
## Run: bash tools/test.sh bridges

const UNDER := 0.25          ## feet this far from the height that Ways gives for the deck: beneath the bridge, or floating over it
@onready var player: Player = $Player
@onready var bike: Bike = $Bike
var bad := 0

func _ready() -> void:
	for part in [$World, $House, $Village]: part.propagate_call("set_process", [false])  # only the ground and the walls matter here
	var lines: Array = Ground.world.roads.values() + Ground.world.paths
	for n in lines.size():
		for p: Array in lines[n]:
			if Ways.height(p[0], p[2]) - Ground.height(p[0], p[2]) > UNDER and p[1] < Ways.height(p[0], p[2]) - UNDER and n >= Ground.world.roads.size():
				_say("path %d" % (n - Ground.world.roads.size()), "leads beneath a bridge at %.1f, %.1f" % [p[0], p[2]]); break
	for id: String in Ground.world.bridges:
		var ends: Array = Ground.world.bridges[id].map(func(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2]))
		var out: Vector3 = (ends[0] - ends[1]).normalized() * 30.0
		await _both(id, Ways.route(ends[0] + out, ends[1] - out))
	var tea: Dictionary = Ground.world.homes.filter(func(h: Dictionary) -> bool: return h.id == "tea")[0]
	await _both("house to tea shop", Ways.route(Vector3(300, 78, 128), Vector3(tea.x + 6.0, tea.y, tea.z + 6.0)))
	print("BRIDGES ", "PASS" if bad == 0 else "FAIL: %d" % bad)
	get_tree().quit(1 if bad else 0)

func _both(what: String, way: PackedVector3Array) -> void:
	if way.size() < 5: _say(what, "no way there"); return
	var over := false
	for p in way: over = over or Ways.height(p.x, p.z) > Ground.height(p.x, p.z) + UNDER
	if not over: _say(what, "the way does not cross a bridge"); return
	var back := way.duplicate(); back.reverse()
	for riding: bool in [false, true]:
		await _go(what + (", riding" if riding else ", walking"), way, riding)
		await _go(what + (", riding back" if riding else ", walking back"), back, riding)

func _go(what: String, way: PackedVector3Array, riding: bool) -> void:
	var start := Vector3(way[0].x, Ways.height(way[0].x, way[0].z) + 0.3, way[0].z)
	if riding:
		bike.global_position = start; bike.velocity = Vector3.ZERO; bike.speed = 0.0
		bike.look_at(Vector3(way[2].x, start.y, way[2].z)); bike.reset_physics_interpolation(); player.get_on(bike)
	else:
		if player.bike: player.get_off()
		player.global_position = start; player.velocity = Vector3.ZERO
		bike.global_position = Vector3(330, 90, 200)
	for i in 20: await get_tree().physics_frame
	Input.action_press("run"); Input.action_press("forward")
	var i := 1; var time := 0.0; var still := 0.0; var problem := ""; var last := start
	while problem == "":
		await get_tree().physics_frame
		time += 1.0 / 60.0
		var at := bike.global_position if riding else player.global_position
		while i < way.size() and Vector2(way[i].x - at.x, way[i].z - at.z).length() < (1.6 + bike.speed * 0.35 if riding else 0.8): i += 1
		if i == way.size(): break
		if riding:
			var aim := bike.global_transform.affine_inverse() * Vector3(way[i].x, at.y, way[i].z)
			var turn := clampf(atan2(-aim.x, -aim.z) * 2.5, -1.0, 1.0)
			Input.action_press("left", maxf(turn, 0.0)); Input.action_press("right", maxf(-turn, 0.0))
			Input.action_press("forward", 0.0 if absf(turn) > 0.7 and bike.speed > 4.0 else 1.0)
			Input.action_press("back", 0.7 if bike.speed > (3.0 if absf(turn) > 0.5 else 7.0) else 0.0)
		else: player.yaw = atan2(at.x - way[i].x, at.z - way[i].z)
		still += 1.0 / 60.0
		if at.distance_to(last) > 0.6: last = at; still = 0.0
		var deck := Ways.height(at.x, at.z)
		if deck > Ground.height(at.x, at.z) + 1.0:
			if at.y < deck - UNDER: problem = "went below the bridge"
			elif at.y > deck + UNDER: problem = "is above the deck"
		if still > 5.0: problem = "stuck"
		if problem: problem += " at %.1f, %.1f, %.1f (deck or ground %.1f), towards %.1f, %.1f" % [at.x, at.y, at.z, Ways.height(at.x, at.z), way[i].x, way[i].z]
	for key in ["forward", "back", "left", "right", "run"]: Input.action_release(key)
	if problem: _say(what, problem)
	else: print("  %s: fine, %.0f s" % [what, time])

func _say(what: String, problem: String) -> void:
	bad += 1
	print("WRONG %s: %s" % [what, problem])
