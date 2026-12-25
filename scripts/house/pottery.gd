class_name Pottery extends Craft
## A pot on Hari's wheel. The hand goes up and down the wall; pushed in or drawn out, the clay follows it; stroked upwards, the wall grows.
## Water makes it soft and smooth, and dry clay is slow and keeps the marks of the fingers.

const RINGS := 11
const SIDES := 18
const CLAY := Color(0.34, 0.13, 0.06)
const LOW := 0.06
const HIGH := 0.27

var radii := PackedFloat32Array()
var marks := PackedFloat32Array()      ## left by dry fingers
var tall := LOW
var wet := 1.0
var at := 0.6                          ## where the hand is, 0 the foot, 1 the rim
var _mesh := ArrayMesh.new()
@onready var paint: ShaderMaterial = $Turning/Pot.material_override

func begin() -> void:
	radii.resize(RINGS); marks.resize(RINGS); marks.fill(0.0); tall = 0.07; wet = 1.0; at = 0.6
	for i in RINGS: radii[i] = 0.092 - 0.03 * pow(i / 10.0, 2.0)
	$Turning/Pot.mesh = _mesh; _draw_pot()

func work(delta: float) -> void:
	$Turning.rotation.y += delta * 8.0
	wet = move_toward(wet, 0.0, delta / 12.0)
	paint.set_shader_parameter("rough", lerpf(0.7, 0.2, wet))
	var move := hand + keys * delta * 0.45
	if move: _press(move.x * 0.16, -move.y * 0.3)
	var calm := 1.0 - exp(-delta * 2.5 * wet)
	for i in RINGS: marks[i] *= 1.0 - calm
	if move: for i in range(1, RINGS - 1): radii[i] += ((radii[i - 1] + radii[i + 1]) * 0.5 - radii[i]) * calm * 0.5
	$Turning/Finger.position.y = at * tall; $Turning/Finger.scale = Vector3.ONE * (_radius(at) + 0.004)
	if (move or wet > 0.0) and Engine.get_process_frames() % 2: _draw_pot()          # a new mesh costs about a millisecond

func _press(out: float, up: float) -> void:
	var soft := 0.4 + 0.6 * wet
	var was := tall
	if up > 0.0 or at > 0.85: tall = clampf(tall + up * 0.42 * soft, LOW, HIGH)          # stroked upwards it grows; pressed on the rim it settles
	at = clampf(at + up / was, 0.0, 1.0)
	for i in RINGS:
		var near := exp(-pow((i / 10.0 - at) / 0.17, 2.0))
		radii[i] = clampf(radii[i] * pow(was / tall, 0.35) + out * soft * near, 0.045 if i == 0 else 0.026, 0.135)          # it has only so much clay
		marks[i] = clampf(marks[i] + absf(out) * near * (1.0 - wet) * randf_range(-0.3, 0.3), -0.005, 0.005)

func _radius(t: float) -> float: return lerpf(radii[int(t * 9.99)], radii[int(t * 9.99) + 1], t * 9.99 - int(t * 9.99))

func use() -> void: wet = 1.0; Sound.play("water_pot", $Turning.global_position, -8.0)

func numbers() -> Array:
	var all := []
	for i in RINGS: all.append(snappedf(radii[i] + marks[i], 0.0001))
	return all + [snappedf(tall, 0.0001)]

func finish() -> void:
	$Turning/Finger.visible = false
	var slow := create_tween(); slow.tween_property($Turning, "rotation:y", $Turning.rotation.y + 4.0, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await slow.finished
	$Turning/Finger.visible = true

func keep() -> void: paint.set_shader_parameter("rough", 0.7); Game.set_flag("pot", numbers())          # dry now, also the one on your shelf

func _draw_pot() -> void: shape(numbers(), _mesh, wet)

## The pot from its twelve numbers: eleven radii and how tall it is. It leans a little, as Hari says.
static func shape(pot: Array, mesh := ArrayMesh.new(), damp := 0.0) -> ArrayMesh:
	var high: float = pot[RINGS]; var line: Array[Vector3] = []          # radius, height, light: up the outside, over the rim, down the inside
	for i in 21:
		var k := i / 2; var a: float = pot[maxi(k - 1, 0)]; var b: float = pot[k]; var c: float = pot[mini(k + 1, 10)]; var d: float = pot[mini(k + 2, 10)]
		line.append(Vector3(b if i % 2 == 0 else cubic_interpolate(b, c, a, d, 0.5), high * i / 20.0, 0.55 + 0.45 * minf(1.0, i / 5.0)))
	line.push_front(Vector3(0.0, 0.0, 0.4))
	for i in range(10, 0, -1): line.append(Vector3(maxf(0.012, pot[i] - 0.008), high * i / 10.0 + (0.002 if i == 10 else 0.0), 0.3 + 0.5 * pow(i / 10.0, 2.0)))
	line.append(Vector3(0.0, high * 0.08, 0.3))
	var points := PackedVector3Array(); var normals := PackedVector3Array(); var colours := PackedColorArray(); var faces := PackedInt32Array()
	for r in line.size():
		var along := line[mini(r + 1, line.size() - 1)] - line[maxi(r - 1, 0)]; var out := Vector2(along.y, -along.x).normalized(); var p := line[r]
		var lean := p.y * p.y * 0.4
		for s in SIDES + 1:
			var a := s * TAU / SIDES; var way := Vector3(cos(a), 0.0, sin(a))
			points.append(way * p.x + Vector3(lean, p.y, 0.0)); normals.append(way * out.x + Vector3.UP * out.y)
			var c := CLAY * ((1.0 - 0.35 * damp) * (1.0 + 0.09 * sin(a + p.y * 60.0))); c.a = p.z; colours.append(c)
			if r + 1 < line.size() and s < SIDES: var v := r * (SIDES + 1) + s; faces.append_array([v, v + 1, v + SIDES + 1, v + 1, v + SIDES + 2, v + SIDES + 1])
	var all := []; all.resize(Mesh.ARRAY_MAX); all[Mesh.ARRAY_VERTEX] = points; all[Mesh.ARRAY_NORMAL] = normals; all[Mesh.ARRAY_COLOR] = colours; all[Mesh.ARRAY_INDEX] = faces
	mesh.clear_surfaces(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return mesh
