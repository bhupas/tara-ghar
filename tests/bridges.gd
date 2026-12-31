extends Node3D
## The real player walks, and rides the real bicycle, over every bridge both ways, and between the house and the tea shop, where the story sends you.
## 1 goes along the middle of the way. 2 and 3 (two bridges each) come from beside the road, from down the bank and from under the bridge, and know nothing but the star:
## that is how people ride, and most of them once ended below the bridge.
## Run: bash tools/test.sh bridges

const EYES := Vector2(1.42, 1.68)          ## how high your eyes stay over the planks and the road to them: they once dived into every bridge
const UNDER := 0.25          ## feet this far from the height that Ways gives for the deck: beneath the bridge, or floating over it
@onready var player: Player = $Player
@onready var bike: Bike = $Bike
var bad := 0

func _ready() -> void:
	for part in [$World, $House, $Village]: part.propagate_call("set_process", [false])  # only the ground and the walls matter here
	if "2" in OS.get_cmdline_user_args(): await _by_the_star(["bridge", "small_bridge"]); return _end()
	if "3" in OS.get_cmdline_user_args(): await _by_the_star(["south_bridge", "north_bridge"]); return _end()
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
	_end()

func _end() -> void:
	print("BRIDGES ", "PASS" if bad == 0 else "FAIL: %d" % bad)
	get_tree().quit(1 if bad else 0)

## metres before the deck, metres beside its middle
const FROM: Array[Vector2] = [Vector2(28, 0), Vector2(28, 8), Vector2(28, -8), Vector2(14, 6), Vector2(14, -6), Vector2(18, 14), Vector2(18, -14), Vector2(6, 9), Vector2(6, -9), Vector2(-7, 4.5), Vector2(-7, -4.5), Vector2(-7, 3)]
func _by_the_star(ids: Array) -> void:
	for id: String in ids: for turn in 2:
		var ends: Array = Ground.world.bridges[id].map(func(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2])); var a: Vector3 = ends[turn]; var b: Vector3 = ends[1 - turn]
		var out := (a - b).normalized(); var side := Vector3(-out.z, 0, out.x)
		for i in FROM.size():
			if id == "north_bridge" and FROM[i].x < 0.0: continue          # its river lies in a gorge: there is a way up beside it, but the star does not know it
			var start := Ground.on((a + out * FROM[i].x + side * FROM[i].y).x, (a + out * FROM[i].x + side * FROM[i].y).z) + Vector3.UP * 0.3
			await _follow("%s from %s, %s" % [id, "west" if turn else "east", FROM[i]], start, b - out * 30.0, a, i % 4 != 3, i % 2 == 1, FROM[i].x < 0.0)

func _follow(what: String, start: Vector3, to: Vector3, face: Vector3, riding: bool, runs: bool, beneath: bool) -> void:
	if player.bike and not riding: player.get_off()
	bike.velocity = Vector3.ZERO; bike.speed = 0.0; bike.global_position = start if riding else Vector3(330, 90, 200)
	if riding: bike.look_at(Vector3(face.x, start.y, face.z)); bike.reset_physics_interpolation(); player.get_on(bike)
	else: player.global_position = start; player.velocity = Vector3.ZERO
	for i in 20: await get_tree().physics_frame
	var lead := Guide.Lead.new(); var star := to; var time := 0.0; var still := 0.0; var last := start; var problem := ""; var n := 0; var over := false; var hangs := 0; var back := 0.0
	Input.action_press("forward"); if runs: Input.action_press("run")
	while problem == "":
		await get_tree().physics_frame; time += 1.0 / 60.0; n += 1
		var at := bike.global_position if riding else player.global_position; var deck := Ways.height(at.x, at.z)
		if Vector2(to.x - at.x, to.z - at.z).length() < 12.0: break
		if n % 12 == 1: star = lead.to(at, to, Guide.LEAD * (1.5 if riding else 1.0))          # as often as the guide looks
		if riding:
			var aim := bike.global_transform.affine_inverse() * Vector3(star.x, at.y, star.z); var turn := clampf(atan2(-aim.x, -aim.z) * 2.5, -1.0, 1.0)
			if still > 1.5 and back <= 0.0: back = 1.3; still = 0.0; hangs += 1; Input.action_release("forward"); Input.action_press("back")          # hangs on something: a little back, as anybody would
			elif back > 0.0: back -= 1.0 / 60.0; turn = -turn; if back <= 0.0: Input.action_release("back"); Input.action_press("forward"); still = 0.0
			Input.action_press("left", maxf(turn, 0.0)); Input.action_press("right", maxf(-turn, 0.0))
		else: player.yaw = atan2(at.x - star.x, at.z - star.z)
		still += 1.0 / 60.0
		if at.distance_to(last) > 0.6: last = at; still = 0.0
		if deck > Ground.height(at.x, at.z) + 1.0:
			if absf(at.y - deck) < UNDER: over = true
			elif at.y < deck - UNDER and over: problem = "fell through the deck"
			elif at.y < deck - UNDER and not beneath: problem = "went below the bridge"
		if still > 5.0 or hangs > 5: problem = "stuck"
		elif time > 70.0: problem = "does not find it"
		if problem == "stuck":
			var ask := PhysicsShapeQueryParameters3D.new(); ask.shape = SphereShape3D.new(); ask.shape.radius = 0.6; ask.transform.origin = at + Vector3.UP * 0.7; ask.collision_mask = 1
			problem += " on " + ", ".join(get_world_3d().direct_space_state.intersect_shape(ask, 6).map(func(hit: Dictionary) -> String: return str(hit.collider.get_path()).right(60)))
		if problem: problem += " at %.1f, %.1f, %.1f, the star at %.1f, %.1f" % [at.x, at.y, at.z, star.x, star.z]
	for key in ["forward", "back", "left", "right", "run"]: Input.action_release(key)
	if problem == "" and not over: problem = "crossed the river without the bridge"
	if problem: _say(what + (", riding" if riding else ", walking"), problem)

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
		if riding and time > 1.0 and absf(at.y - deck) < 0.1: _measure(at)
		if still > 5.0: problem = "stuck"
		if problem: problem += " at %.1f, %.1f, %.1f (deck or ground %.1f), towards %.1f, %.1f" % [at.x, at.y, at.z, Ways.height(at.x, at.z), way[i].x, way[i].z]
	for key in ["forward", "back", "left", "right", "run"]: Input.action_release(key)
	if riding: print("  %s: eyes %.2f to %.2f m over the ground, wheels %.2f m in it" % [what, _eyes.x, _eyes.y, _sunk])
	if riding and (_eyes.x < EYES.x or _eyes.y > EYES.y): _say(what, "the eyes go up and down: %.2f to %.2f m, lowest at %.0f, %.0f" % [_eyes.x, _eyes.y, _low.x, _low.z])
	if riding and _sunk > 0.05: _say(what, "a wheel is drawn %.2f m in the ground" % _sunk)
	_eyes = Vector2(9, 0); _sunk = 0.0
	if problem: _say(what, problem)
	else: print("  %s: fine, %.0f s" % [what, time])

var _eyes := Vector2(9, 0); var _low := Vector3.ZERO; var _sunk := 0.0
func _measure(at: Vector3) -> void:
	var eyes := player.camera.global_position; var high := eyes.y - _ground(eyes)
	if high < _eyes.x: _low = at
	_eyes = Vector2(minf(_eyes.x, high), maxf(_eyes.y, high))
	for wheel: Node3D in [bike.front, bike.back]: _sunk = maxf(_sunk, _ground(wheel.global_position + Vector3.UP * 0.6) - wheel.global_position.y + 0.33)
func _ground(from: Vector3) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 6.0, 1, [bike.get_rid(), player.get_rid()])); return hit.position.y if hit else from.y - 1.5

func _say(what: String, problem: String) -> void:
	bad += 1
	print("WRONG %s: %s" % [what, problem])
