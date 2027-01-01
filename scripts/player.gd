class_name Player extends CharacterBody3D
## You: walk, look, climb, sit, ride and use things. Your hands are in hands.gd.

signal aim_changed(thing: Interactable, prompt: String)

const WALK := 1.7
const RUN := 4.2
const REACH := 2.6
const EYES := 1.6
const STEP := 0.32
const DEEP := 1.05            ## metres of water you will not walk into
const FAR := 12.0             ## metres: a finger chooses things as far off as this

@onready var rig: Node3D = $Rig
@onready var camera: Camera3D = $Rig/Camera
@onready var view := camera.fov          ## degrees from top to bottom. Wider, and everything at the edge rushes past

var yaw := 0.0
var pitch := 0.0
var aim: Interactable
var aim_prompt := ""
var seat: Interactable
var bike: Bike
var stood: Variant            ## where you wait while a craft has your body on its own seat, else null. That is where a saved game puts you
var frozen := false           ## while someone talks, a page is open or the screen is dark
var _eye := EYES
var _rise := 0.0              ## how fast your eyes go up
var _swing := 0.0             ## steps you have made: a foot comes down at every whole one
var _swung := 0.0             ## and at the tick before
var _owed := Vector2.ZERO     ## what a finger has turned and your head has not yet
var _seat_eyes := Transform3D()
var _climbing: Tween
var _to: Interactable         ## what a finger chose: you turn to it, walk there and use it
var _dash := false
var _still := 0.0             ## seconds you got no further on the way there

func _ready() -> void:
	add_to_group("player")
	rig.top_level = true
	rig.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	yaw = rotation.y
	rotation.y = 0.0
	_eye = global_position.y + EYES

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and (Touch.on or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		_turn(event.relative * 0.0022)
	elif frozen:
		return
	elif event.is_action_pressed("use"):
		_use()
	elif event.is_action_pressed("jump") and Decor.held: Decor.me.drop()
	elif event.is_action_pressed("jump") and seat: stand_up()
	elif event.is_action_pressed("bell") and bike: ring()

func _turn(by: Vector2) -> void:
	by *= Settings.values.look
	if Touch.on: _owed += by          # a finger moves in coarse little jumps: the head follows a moment later, evenly
	else: _face(by)

func _face(by: Vector2) -> void:
	yaw -= by.x
	pitch = clampf(pitch - by.y, -1.45, 1.45)

## Something heavy on a soft spring that does not swing: where it is and how fast it goes, a moment later.
static func glide(now: Vector2, to: float, quick: float, delta: float) -> Vector2:
	var off := now.x - to; var pull := (now.y + quick * off) * delta; var left := exp(-quick * delta)
	return Vector2(to + (off + pull) * left, (now.y - quick * pull) * left)

func _use() -> void:
	if bike:
		if absf(bike.speed) < 4.0: get_off()
	elif Decor.held: Decor.me.put()
	elif aim:
		var thing := aim; Game.flags["knows_use"] = true          # with a key or with a tap (data/hints.json)
		if thing is Bike.Saddle: get_on(thing.get_parent())
		else:
			Story.use(thing)
			if thing.is_in_group("seats") and not seat: sit(thing)
	elif seat:
		stand_up()

func _process(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick and not frozen: _turn(stick * stick.length() * delta * 2.6)
	if _owed: var some := _owed * (1.0 - exp(-22.0 * delta)); _owed -= some; _face(some)
	if bike:
		bike.carry(self, delta)
	elif seat:
		rig.global_transform = rig.global_transform.interpolate_with(Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), _seat_eyes.origin), 1.0 - exp(-7.0 * delta))
	else:
		var here := get_global_transform_interpolated().origin
		var way := Vector2(_eye, _rise) if absf(_eye - here.y - EYES) < 0.6 else Vector2(here.y + EYES, 0.0)
		way = glide(way, here.y + EYES, 13.0 if is_on_floor() else 40.0, delta); _eye = way.x; _rise = way.y          # the ground is made of flat pieces, stairs of steps: the eyes glide over both
		var fast := Vector2(velocity.x, velocity.z).length() / RUN
		var bob := -cos(lerpf(_swung, _swing, Engine.get_physics_interpolation_fraction()) * TAU) * 0.01 * fast
		rig.global_transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), Vector3(here.x, _eye + bob, here.z))
	RenderingServer.global_shader_parameter_set("player_pos", rig.global_position)
	_look_for_things()
	if _to: _turn_to_it(delta)

## Faster, on foot and by bicycle: while the key is held, or the stick pushed far. On a controller one press lasts until you let go of the stick.
func sprints() -> bool: return Input.is_action_pressed("run") or _dash

func _physics_process(delta: float) -> void:
	_dash = (_dash or KeyLine.pad and Input.is_action_just_pressed("run")) and Input.get_vector("left", "right", "forward", "back") != Vector2.ZERO
	if seat or bike:
		return
	var wish := Vector2.ZERO if frozen else Input.get_vector("left", "right", "forward", "back")
	var here := global_position
	var on_ground := here.y - Ground.height(here.x, here.z) < 0.4
	var depth := Ground.water_depth(here.x, here.z) if on_ground else 0.0
	var pace := (RUN if sprints() else WALK) * (1.0 - 0.45 * clampf(depth, 0.0, 1.0))
	var go := Basis(Vector3.UP, yaw) * Vector3(wish.x, 0, wish.y) * pace
	if _to:
		var there := (_to.centre() - here) * Vector3(1, 0, 1)
		if there.length() > 1.0: go = there.normalized() * (RUN if there.length() > 5.0 else WALK)
	if on_ground and go and Ground.water_depth(here.x + go.x * 0.2, here.z + go.z * 0.2) > maxf(DEEP, depth):
		go = Vector3.ZERO          # nobody drowns here; you simply stop at the edge of the deep part
	var ease := 1.0 - exp(-(2.0 if not is_on_floor() else 5.0 if go else minf(8.0, 24.0 / maxf(velocity.length(), 1.0))) * delta)          # you set off gently and stop a little sooner; out of a sprint it takes a step more
	velocity.x = lerpf(velocity.x, go.x, ease)
	velocity.z = lerpf(velocity.z, go.z, ease)
	if is_on_floor():
		if Input.is_action_just_pressed("jump") and not frozen and not Decor.held:
			velocity.y = 4.2
			Sound.play("hop", null, -14.0)
	else:
		velocity.y -= 11.0 * delta
	var falling := velocity.y
	_climb(delta)
	var longer := steep(self, velocity); velocity.x *= longer; velocity.z *= longer
	move_and_slide()
	velocity.x /= longer; velocity.z /= longer
	if is_on_floor() and falling < -5.0: Sound.play("land", null, -10.0)
	if here.y < Ground.height(here.x, here.z) - 3.0:       # should never happen; puts you back on your feet if it does
		global_position = Ground.on(here.x, here.z) + Vector3.UP
		velocity = Vector3.ZERO
	var speed := Vector2(velocity.x, velocity.z).length()
	_swung = _swing
	if is_on_floor() and speed > 0.3:
		_swing += speed * delta / (0.65 + 0.17 * speed)          # who runs takes longer steps
		if floorf(_swing) > floorf(_swung): Sound.step(surface(), 1.7 if speed > 2.4 else 1.0)

## On a slope the way is this much longer than on the map. The ground is made of flat pieces: with the same speed on each of them you would get on in little pushes.
static func steep(body: CharacterBody3D, way: Vector3) -> float:
	var flat := Vector3(way.x, 0, way.z)
	return clampf(flat.length() / maxf(flat.slide(body.get_floor_normal()).length(), 0.001), 1.0, 1.4) if body.is_on_floor() and flat.length() > 0.1 else 1.0

## Lifts you over a low step: free above it, free in front of it, floor below it.
func _climb(delta: float) -> void:
	var ahead := Vector3(velocity.x, 0, velocity.z) * delta
	if not is_on_floor() or ahead.length() < 0.004 or not test_move(global_transform, ahead * 2.0):
		return
	var up := global_transform.translated(Vector3.UP * STEP)
	var far := ahead.normalized() * maxf(ahead.length(), 0.12)          # less, and a round body leans on the edge of the step as on a steep slope
	if test_move(global_transform, Vector3.UP * STEP) or test_move(up, far):
		return
	var hit := KinematicCollision3D.new()
	if test_move(up.translated(far), Vector3.DOWN * STEP, hit) and hit.get_normal().y > 0.75:
		global_position.y += STEP - hit.get_travel().length() + 0.005

func surface() -> String:
	var here := global_position
	if here.y - Ground.height(here.x, here.z) < 0.25:
		return Ground.surface(here.x, here.z)
	return "wood"

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from, to, 1 | 2 | 4, [get_rid()])
	ray.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	while hit and hit.collider is Interactable and Story.prompt(hit.collider) == "":          # nothing to do there: it does not hide what is behind it, or in the same place
		ray.exclude = ray.exclude + [hit.rid]; hit = get_world_3d().direct_space_state.intersect_ray(ray)
	return hit

## What lies under a finger: the thing itself, or the nearest one beside the fingertip that nothing hides.
func under(glass: Vector2) -> Interactable:
	if bike or frozen or Decor.held: return null
	var from := camera.global_position; var hit := _ray(from, from + camera.project_ray_normal(glass) * FAR); var best: Interactable; var near := 90.0
	if hit and _usable(hit.collider): return hit.collider
	for thing: Interactable in get_tree().get_nodes_in_group("things"):
		var at := thing.centre()
		if from.distance_to(at) > FAR or camera.is_position_behind(at) or not _usable(thing): continue
		var off := camera.unproject_position(at).distance_to(glass); hit = _ray(from, at)
		if off < near and (not hit or hit.collider == thing or hit.position.distance_to(at) < 0.9): best = thing; near = off
	return best

func _usable(what: Object) -> bool: return what is Interactable and what != seat and not what.is_in_group("quiet") and what.is_visible_in_tree() and Story.prompt(what) != ""

func go_to(thing: Interactable) -> void: _to = thing; _still = 0.0

## Any other wish of yours ends it, and so does something in the way.
func _turn_to_it(delta: float) -> void:
	if not is_instance_valid(_to) or frozen or bike or Touch.looking or Input.get_vector("left", "right", "forward", "back"): _to = null; return
	var to := _to.centre() - camera.global_position; var ease := 1.0 - exp(-9.0 * delta); var way := to.normalized()
	yaw = lerp_angle(yaw, atan2(-to.x, -to.z), ease); pitch = lerpf(pitch, asin(way.y), ease)
	_still = _still + delta if Vector2(velocity.x, velocity.z).length() < 0.4 else 0.0
	if aim != _to and _still < 1.0: return
	if to.length() < REACH + 0.6: aim = _to; _use()
	_to = null

func _look_for_things() -> void:
	var found: Interactable = null
	if not bike and not frozen and not Decor.held:
		var space := get_world_3d().direct_space_state
		var from := camera.global_position
		var to := from - camera.global_basis.z * REACH
		var hit := _ray(from, to)
		var quiet: Interactable = hit.collider if hit and hit.collider is Interactable and hit.collider.is_in_group("quiet") else null          # a floor to sweep, a rug of your own: only when nothing else is near
		if hit and hit.collider is Interactable and not quiet:
			found = hit.collider
		else:                      # a little forgiving: something close beside the exact middle also counts
			var near := PhysicsShapeQueryParameters3D.new()
			var ball := SphereShape3D.new()
			ball.radius = 0.28
			near.shape = ball
			near.collision_mask = 4
			near.collide_with_areas = true
			near.collide_with_bodies = false
			near.transform.origin = (hit.position if hit else to) + camera.global_basis.z * 0.15
			for other in space.intersect_shape(near, 8):
				if other.collider is Interactable and other.collider != seat and not other.collider.is_in_group("quiet") and Story.prompt(other.collider) != "": found = other.collider
			if found == null: found = quiet
	var prompt := Story.prompt(found) if found and found != seat else ""
	if prompt == "": found = null
	if found != aim or prompt != aim_prompt:
		aim = found
		aim_prompt = prompt
		aim_changed.emit(aim, prompt)

func sit(thing: Interactable) -> void:
	var eyes := thing.get_node_or_null("Eyes") as Node3D
	if eyes == null: return
	seat = thing
	_seat_eyes = eyes.global_transform
	yaw = _seat_eyes.basis.get_euler().y
	pitch = 0.0
	velocity = Vector3.ZERO
	Sound.play("sit", null)
	if rig.global_position.distance_to(_seat_eyes.origin) > 3.0: _climb_to(_seat_eyes.origin)

func stand_up(at_once := false) -> void:
	if seat == null or (not at_once and _climbing and _climbing.is_running()): return
	if _climbing: _climbing.kill()
	var up := global_position + Vector3.UP * EYES
	if not at_once and rig.global_position.distance_to(up) > 3.0: await _climb_to(up).finished
	seat = null
	_eye = global_position.y + EYES
	Sound.play("stand", null)

## A seat far above, with a ladder: straight up first and then over the edge of the roof, and the same way back.
func _climb_to(to: Vector3) -> Tween:
	var from := rig.global_position
	var foot := global_position
	var over := Vector3(foot.x, maxf(from.y, to.y) + 0.8, foot.z)
	_climbing = create_tween().set_trans(Tween.TRANS_SINE)
	_climbing.tween_method(func(k: float) -> void: _seat_eyes.origin = from.lerp(over, k).lerp(over.lerp(to, k), k), 0.0, 1.0, 2.8)
	for i in 5: get_tree().create_timer(0.3 + 0.5 * i).timeout.connect(func() -> void: Sound.step("wood"))
	return _climbing

## Turns your head to something.
func face(at: Vector3) -> void:
	var to := camera.global_position.direction_to(at); var turn := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	turn.tween_property(self, "yaw", yaw + angle_difference(rig.global_rotation.y, atan2(-to.x, -to.z)), 0.5)
	turn.tween_property(self, "pitch", asin(to.y) - 0.05, 0.5)

## Whoever is near looks up.
func ring() -> void: Sound.play("bell_bike", null); get_tree().call_group("villagers", "hear", global_position)

func get_on(b: Bike) -> void:
	bike = b
	b.rider = self; Sound.play("bike_stand")
	yaw = 0.0
	pitch = -0.12
	$Shape.disabled = true

func get_off() -> void:
	var b := bike
	yaw = b.rotation.y + yaw
	bike = null
	b.rider = null; Sound.play("bike_stand")
	$Shape.disabled = false
	for side: float in [-0.8, 0.8, 0.0]:
		var spot := b.global_transform * Vector3(side, 0.15, 0.2)
		if side == 0.0 or not test_move(Transform3D(Basis(), b.global_position + Vector3.UP * 0.3), spot - b.global_position):
			put(spot, yaw)
			break

func put(at: Vector3, facing: float) -> void:
	stand_up(true)
	global_position = at
	velocity = Vector3.ZERO
	yaw = facing
	pitch = 0.0
	_eye = at.y + EYES; _rise = 0.0; _owed = Vector2.ZERO
	reset_physics_interpolation()
