extends Node
## Walks and rides through the real valley and measures what the eyes go through: how evenly you get on, and how much the picture trembles.
## Trembling is what is left of the eyes' way when the slow part of it (a third of a second) is taken away, in points of a 1080 screen.
## Run: bash tools/test.sh feel          (or "$GODOT" --headless --fixed-fps 144 --path . res://tests/feel.tscn for a fast screen)

const MOST := {"walk": [1.75, 15.0, 8.0, 3.0], "sprint": [3.3, 24.0, 13.0, 4.0], "ride": [4.0, 8.0, 5.0, 4.0], "ride fast": [5.3, 10.0, 6.0, 5.0]}          ## metres a second, push, millimetres up and down, forwards and back

var main: Main
var player: Player
var log := []          ## [seconds, where the eyes are, yaw, pitch, roll]
var on := false
var wrong := 0
var t := 0.0

func _ready() -> void:
	process_priority = 100
	Game.save_path = "user://feel_save"; Settings.path = "user://feel_save.cfg"; Main.fresh = true
	main = load("res://scenes/main.tscn").instantiate(); add_child(main); player = main.player
	while main.ui.mode != "letter": await get_tree().process_frame
	Game.flags.dreamt = true          # the dream of New Year's Day has a test of its own (moments.gd)
	main.ui.mode = "play"; main.ui.get_node("Letter").visible = false; main.ui.get_node("Fade").color.a = 0.0; player.frozen = false
	for part in [main.get_node("People")]: part.propagate_call("set_process", [false])
	if player.bike: player.get_off()
	await _run("walk, road", false, "arrival", 20, 12.0, false)
	await _run("sprint, road", false, "arrival", 20, 12.0, true)
	await _run("walk, village", false, "ring", 4, 12.0, false)
	await _run("ride, road", true, "arrival", 20, 16.0, false)
	await _run("ride fast, road", true, "arrival", 20, 16.0, true)
	await _run("ride, village", true, "ring", 4, 16.0, false)
	print("FEEL ", "PASS" if wrong == 0 else "FAIL"); get_tree().quit(mini(wrong, 1))

func _process(delta: float) -> void:
	if not on: return
	t += delta; var e := player.rig.global_basis.get_euler(); log.append([t, player.rig.global_position, e.y, e.x, e.z])

func _run(what: String, rides: bool, road_name: String, i: int, seconds: float, fast: bool) -> void:
	var road: Array = Ground.world.roads[road_name]; var at := Vector3(road[i][0], road[i][1] + 0.3, road[i][2]); var to := Vector3(road[i + 2][0], at.y, road[i + 2][2]); var way := (to - at).normalized()
	if rides: main.bike.global_position = at; main.bike.look_at(to); main.bike.speed = 0.0; main.bike.velocity = Vector3.ZERO; main.bike.reset_physics_interpolation(); player.get_on(main.bike)
	else: player.put(at, atan2(-way.x, -way.z))
	for k in 90: await get_tree().process_frame
	log = []; t = 0.0; on = true
	if fast: Input.action_press("run")
	Input.action_press("forward", 1.0)
	while t < seconds:
		await get_tree().process_frame
		var me: Vector3 = main.bike.global_position if rides else player.global_position
		while Vector2(road[i][0] - me.x, road[i][2] - me.z).length() < 4.0: i += 1
		var aim := atan2(me.x - road[i][0], me.z - road[i][2]); var step := get_process_delta_time()
		if rides: var turn := clampf(angle_difference(main.bike.rotation.y, aim) * 1.5, -1.0, 1.0); Input.action_press("left", maxf(turn, 0.0)); Input.action_press("right", maxf(-turn, 0.0))
		else: player.yaw = lerp_angle(player.yaw, aim, 1.0 - exp(-2.0 * step))
	var stop := log.size(); for a: String in ["forward", "run", "left", "right"]: Input.action_release(a)
	while t < seconds + 3.0: await get_tree().process_frame
	on = false; _tell(what, stop)
	if rides: player.get_off()

func _tell(what: String, stop: int) -> void:
	var n := log.size(); var speed := []; var dt: float = log[1][0] - log[0][0]
	for k in range(1, n): speed.append(Vector2(log[k][1].x - log[k - 1][1].x, log[k][1].z - log[k - 1][1].z).length() / (log[k][0] - log[k - 1][0]))
	var goes := speed.slice(int(4.0 / dt), stop - 1); var mean: float = goes.reduce(func(a: float, b: float) -> float: return a + b) / goes.size()
	var up := 0; while up < stop - 1 and speed[up] < mean * 0.9: up += 1
	var down := stop; while down < n - 2 and speed[down] > mean * 0.1: down += 1
	var push := 0.0; var brake := 0.0; var span := int(0.05 / dt)          # over a twentieth of a second
	for k in range(span, stop): push = maxf(push, (speed[k] - speed[k - span]) / (span * dt))
	for k in range(stop, n - 1): brake = maxf(brake, (speed[k - span] - speed[k]) / (span * dt))
	var from := int(3.0 / dt); var point := 540.0 / tan(deg_to_rad(player.camera.fov / 2.0)); var out := []
	for part in 3: out.append(_rough(range(from, stop).map(func(k: int) -> float: return log[k][2 + part]), dt) * point)
	var high := _rough(range(from, stop).map(func(k: int) -> float: return log[k][1].y), dt) * 1000.0; var gone := [0.0]
	for one: float in goes: gone.append(gone[-1] + one * dt)
	var along := _rough(gone, dt) * 1000.0; var most: Array = MOST[what.get_slice(",", 0)]
	print("%-16s %.2f m/s  there after %.2f s, stands after %.2f s, push %.1f, brake %.1f m/s2 | trembles: up and down %.1f mm, forwards and back %.1f mm, turning %.2f, nodding %.2f, rolling %.2f points" % [what, mean, up * dt, (down - stop) * dt, push, brake, high, along, out[0], out[1], out[2]])
	if mean > most[0] or maxf(push, brake) > most[1] or high > most[2] or along > most[3] or maxf(out[1], out[2]) > 1.0: wrong += 1; print("WRONG: %s. At most %s" % [what, most])

## The root of the mean square of what a third of a second does not smooth away.
func _rough(line: Array, dt: float) -> float:
	var half := int(0.17 / dt); var sum := 0.0; var count := 0; var run := 0.0
	for k in 2 * half + 1: run += line[k]
	for k in range(half, line.size() - half - 1):
		sum += pow(line[k] - run / (2 * half + 1), 2.0); count += 1; run += line[k + half + 1] - line[k - half]
	return sqrt(sum / count)
