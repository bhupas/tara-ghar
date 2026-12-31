class_name Bike extends CharacterBody3D
## The bicycle. Hills pull it, grass slows it, bends lean it. Falling off does not exist.

class Saddle extends Interactable:
	func _init() -> void:
		super()
		id = "bike"
		prompt = "Ride"

const DRAG := {"dirt": 0.22, "stone": 0.35, "wood": 0.25, "gravel": 0.7, "grass": 0.9, "leaves": 0.8, "mud": 1.3, "snow": 1.2, "water": 2.6}

const WHEELS := 1.08          ## metres between the wheels

@onready var body: Node3D = $Body
@onready var handle: Node3D = $Body/Handle
@onready var front: Node3D = $Body/Handle/FrontWheel
@onready var back: Node3D = $Body/BackWheel
@onready var pedals: Node3D = $Body/Pedals
@onready var eyes: Node3D = $Body/Eyes
@onready var lamp: SpotLight3D = $Body/Lamp

static var me: Bike

var rider: Player
var speed := 0.0
var steer := 0.0
var lean := 0.0
var tilt := 0.0
var under := "dirt"
var _slope := 0.0             ## what tilt and lean are moving to. The ground is made of flat pieces and the ticks of steps:
var _bend := 0.0              ## what is seen glides over both, in _process
var _tilting := 0.0
var _high := 0.0
var _fore := 0.0              ## how much higher than its middle the ground under each wheel lies: at the edge of a ramp the wheels are elsewhere than the middle
var _aft := 0.0
var _airborne := 0.0
var _pedalling := false
var _push := 0.0              ## how hard you pedal: legs need a moment
var _sight := Vector2.ZERO    ## how high the rider's eyes are, and how fast they rise
var _calm := Vector2.ZERO     ## the tilt as the rider feels it: arms and knees take the bumps

func _ready() -> void:
	add_to_group("bike"); me = self
	var saddle := Saddle.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.7, 1.1, 1.8)
	shape.position.y = 0.6
	saddle.add_child(shape)
	add_child(saddle)
	body.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF          # it is moved every picture
	process_priority = -1                                                    # before the rider's eyes

func _physics_process(delta: float) -> void:
	var here := global_position
	var pedal := 0.0
	var brake := 0.0
	var turn := 0.0
	if rider and not rider.frozen:
		pedal = Input.get_action_strength("forward")
		brake = Input.get_action_strength("back")
		turn = clampf(Input.get_axis("right", "left") + (Ways.helps(here, -global_basis.z) if speed > 0.3 else 0.0), -1.0, 1.0)
	elif absf(speed) < 0.05 and is_on_floor():
		speed = 0.0
		_bend = 0.16          # leans on its stand
		return
	else:
		brake = 0.6
	var rests := 0.4 if Touch.on and rider and Input.get_vector("left", "right", "forward", "back") == Vector2.ZERO else 0.0          # on the glass no thumb means stop, downhill too
	under = Ground.surface(here.x, here.z) if here.y - Ground.height(here.x, here.z) < 0.35 else "wood"
	var ahead := -global_basis.z
	var grounded := is_on_floor()
	if grounded:
		var slope := sin(tilt)          # as both wheels feel it, not the flat piece under the middle: that would pull and let go
		var fast := rider != null and rider.sprints() and pedal > 0.0
		_push = move_toward(_push, pedal, 1.8 * delta)
		speed += _push * 2.8 * maxf(0.0, 1.0 - speed / (12.6 if fast else 4.9)) * delta          # on a flat road that ends at 6.9 and at 3.9 m/s
		speed -= maxf(0.0, speed - (7.0 if fast else 4.0)) * 1.5 * delta          # nobody races down a hill
		speed -= slope * 9.8 * 0.5 * delta
		speed -= signf(speed) * minf(absf(speed), (DRAG.get(under, 0.5) + 0.022 * speed * speed) * delta)
		if speed > 0.1: speed = maxf(0.0, speed - maxf(brake, rests) * 4.5 * delta)
		elif brake > 0.0 and rider: speed = maxf(speed - brake * 2.0 * delta, -1.2)
		elif absf(slope) < 0.3 and pedal == 0.0: speed = move_toward(speed, 0.0, 4.0 * delta)
		if pedal > 0.0 and (slope > 0.25 or under == "water") and slope < 0.69: speed = maxf(speed, pedal * 0.9)          # up a steep bank and out of the water one pushes: nobody stays down at the river
		if Input.is_action_just_pressed("jump") and rider and not rider.frozen:
			velocity.y = 3.4 + minf(speed, 8.0) * 0.08
			grounded = false
			Sound.play("hop", null, -9.0)
		if rider and speed > 2.0 and Input.is_action_just_pressed("back"): Sound.play("brake", null, -13.0)
	if rider and Ground.water_depth(here.x + ahead.x, here.z + ahead.z) > 0.6 and under != "wood" and speed > 0.0:
		speed = 0.0
	speed = clampf(speed, -1.2, 8.5)
	steer = lerpf(steer, turn, 1.0 - exp(-4.5 * delta))
	rotation.y += steer * lerpf(1.5, 0.65, clampf(speed / 7.5, 0.0, 1.0)) * clampf(speed / 1.6, -0.6, 1.0) * delta
	ahead = -global_basis.z
	velocity = Vector3(ahead.x * speed, velocity.y - (0.0 if grounded else 11.0 * delta), ahead.z * speed)
	var longer := Player.steep(self, velocity) if grounded else 1.0; velocity.x *= longer; velocity.z *= longer
	floor_snap_length = 0.0 if velocity.y > 1.0 else 0.35
	var falling := velocity.y
	move_and_slide()
	if is_on_floor():
		if _airborne > 0.35 or falling < -4.0: Sound.play("land", null, -9.0)
		_airborne = 0.0
		velocity.y = 0.0
	else:
		_airborne += delta
	for i in get_slide_collision_count():          # riding into something: slow down along its side
		var normal := get_slide_collision(i).get_normal()
		if normal.y < 0.5:
			speed *= 1.0 - 0.9 * absf(normal.dot(ahead)) * minf(1.0, 12.0 * delta)
			if pedal > 0.0: rotation.y += signf(ahead.cross(normal).y) * (2.5 if absf(normal.dot(ahead)) > 0.1 else 0.0) * delta          # and the wheel turns along it, or you would hang on every post
	if is_on_floor():
		var fore := _floor(front); var aft := _floor(back)
		if fore == INF or aft == INF: _fore = 0.0; _aft = 0.0; _slope = asin(clampf(ahead.slide(get_floor_normal()).normalized().y, -0.7, 0.7))
		else: _slope = clampf(atan2(fore - aft, WHEELS), -0.7, 0.7); _fore = fore - global_position.y; _aft = aft - global_position.y
	_bend = clampf(steer * speed * 0.05, -0.35, 0.35)
	_pedalling = pedal > 0.0
	Sound.bike(absf(speed) if is_on_floor() else 0.0, under, pedal > 0.0)

## How high the ground, the planks or a step lie under a wheel.
func _floor(wheel: Node3D) -> float:
	var at := global_transform * Vector3(0.0, 0.0, -WHEELS / 2.0 if wheel == front else WHEELS / 2.0); var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 0.6, collision_mask, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position.y if hit else INF

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var stiff := 12.0 * maxf(1.0, speed / 5.0)          # who rides faster is on the ramp sooner
	_tilting += (stiff * stiff * (_slope - tilt) - 2.0 * stiff * _tilting) * dt          # a spring that does not swing. Softer than this, and the front wheel goes into a ramp before the bicycle lifts it
	tilt += _tilting * dt
	lean = lerpf(lean, _bend, 1.0 - exp(-4.0 * delta))
	var stands := clampf((_fore + _aft) / 2.0, -0.2, 0.2); var real := get_global_transform_interpolated().origin.y + stands
	_high += (sin(tilt) * speed if _airborne == 0.0 else velocity.y) * delta
	_high = clampf(lerpf(_high, real, 1.0 - exp(-6.0 * delta)), real - 0.03, real + 0.12)
	body.position.y = _high - real + stands; var up := sin(tilt) * WHEELS / 2.0
	if _airborne == 0.0: body.position.y += clampf(maxf(_fore - up, _aft + up) - body.position.y, 0.0, 0.3)          # no wheel is ever drawn in the ground
	body.rotation = Vector3(tilt, 0.0, lean)
	handle.rotation.y = steer * lerpf(0.55, 0.12, clampf(speed / 7.0, 0.0, 1.0))
	var roll := speed * delta / 0.33
	front.rotate_x(-roll); back.rotate_x(-roll)
	if _pedalling: pedals.rotate_x(-roll * 0.4)
	lamp.light_energy = lerpf(lamp.light_energy, maxf(smoothstep(17.9, 18.9, Game.hour), smoothstep(6.4, 5.6, Game.hour)) * (6.0 if rider else 1.6), 1.0 - exp(-3.0 * delta)); lamp.visible = lamp.light_energy > 0.02          # on its stand it burns low: so you find it in the dark

## Moves the rider's eyes with the bicycle: a little lean, and the head turns freely. They are not fixed to it: tied to the saddle, a metre and a half up, every bump threw them forwards and back.
func carry(p: Player, delta: float) -> void:
	p.global_position = global_position
	p.yaw = clampf(wrapf(p.yaw, -PI, PI), -2.4, 2.4)
	if speed > 2.0 and (not Touch.looking if Touch.on else Input.get_last_mouse_velocity().length() < 5.0) and Input.get_vector("look_left", "look_right", "look_up", "look_down") == Vector2.ZERO:
		p.yaw = lerpf(p.yaw, steer * 0.25, 1.0 - exp(-1.2 * delta))
	var here := get_global_transform_interpolated(); var way := Basis(Vector3.UP, here.basis.get_euler().y)
	var quick := maxf(1.0, pow(speed / 4.7, 2.0))          # who rides faster comes to the next slope sooner: the eyes must not be late for it
	_calm = Player.glide(_calm, tilt, 2.5 * quick, delta)
	var seat := here.origin + way * Basis.from_euler(Vector3(_calm.x, 0.0, lean)) * eyes.position
	var high := seat.y + (_fore + _aft) / 2.0
	_sight.x += sin(tilt) * speed * delta          # up and down a long hill they keep their height. With the calmer tilt they went on sinking where a road meets a bridge
	_sight = Player.glide(_sight if absf(_sight.x - high) < 0.6 else Vector2(high, 0.0), high, 7.0 * quick if _airborne == 0.0 else 30.0, delta)
	p.rig.global_transform = Transform3D(way * Basis.from_euler(Vector3(p.pitch + _calm.x * 0.45, p.yaw, lean * 0.35)), Vector3(seat.x, _sight.x, seat.z))
