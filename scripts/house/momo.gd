class_name MomoCraft extends Craft
## Five momo with Pema: filling on the dough, then nine folds. The ring of light closes round it in a slow beat: folded with the beat a pleat is neat,
## beside it the momo gets ears. Both are good.

const FOLDS := 9
const BEAT := 1.0
const DOUGH := Color(0.80, 0.70, 0.53)

signal pressed

var made: Array = []                   ## five times nine numbers: 0 is neat, up to 1 is an ear
var _phase := 0.0
var _beating := false
var _by_pema := false

func begin() -> void:
	made = []; _by_pema = false; _beating = false; $Ring.visible = false; $Lid.visible = false; $Made.visible = true; $Steam.emitting = false
	for old in $Made.get_children(): $Made.remove_child(old); old.queue_free()
	_all()

func work(delta: float) -> void:
	if not _beating: return
	_phase = fposmod(_phase + delta / BEAT, 1.0)
	$Ring.scale = Vector3.ONE * (lerpf(0.105, 0.052, _phase)); $Ring.transparency = 1.0 - 0.9 * smoothstep(0.0, 0.7, _phase)

func use() -> void: pressed.emit()
func touch(_where: Vector2) -> void: if is_processing(): use()          # with the beat, not when the finger leaves
func tap(_where: Vector2) -> void: pass
func enough() -> void: _by_pema = true; pressed.emit()        ## she folds the rest

func _pressed(quick := 0.12) -> void:
	if _by_pema: await _wait(quick)
	else: await pressed

func _all() -> void:
	await _wait(1.2)
	for n in 5:
		var momo := MeshInstance3D.new(); momo.material_override = $Dough.material_override; momo.layers = $Dough.layers; $Made.add_child(momo)
		var mesh := ArrayMesh.new(); momo.mesh = mesh; var folds := []
		shape(folds, 0.0, mesh); momo.position = $Dough.position; Sound.play("cloth", momo.global_position, -12.0)
		await _to(momo, Vector3.ZERO, 0.45, 0.05)
		_show_keys(); await _pressed()
		$Filling.visible = true; $Filling.position = Vector3(0, 0.1, 0); $Filling.scale = Vector3.ONE
		var drop := create_tween(); drop.tween_property($Filling, "position:y", 0.012, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); await drop.finished
		Sound.play("plop", momo.global_position, -14.0)
		_show_keys("fold"); _phase = 0.0; _beating = true; $Ring.visible = not _by_pema
		while folds.size() < FOLDS:
			await _pressed()
			var beside := minf(_phase, 1.0 - _phase) * 2.0; folds.append(0.0 if _by_pema or beside < 0.34 else snappedf(beside, 0.01))
			_phase = 0.0; $Ring.visible = not _by_pema
			Sound.play("cloth", momo.global_position, -16.0 if folds[-1] == 0.0 else -10.0)
			var fold := create_tween(); fold.tween_method(func(t: float) -> void: shape(folds, folds.size() - 1.0 + t, mesh), 0.0, 1.0, 0.12)
			if folds.size() == 5: $Filling.visible = false
			await fold.finished
		_beating = false; $Ring.visible = false; made.append(folds)
		momo.rotation.y = randf() * TAU
		await _to(momo, $Steamer.position + seat(n), 0.4, 0.1); Sound.play("cup", momo.global_position, -20.0)
	over.emit()

func _to(what: Node3D, to: Vector3, seconds: float, high: float) -> void:
	var from := what.position; var go := create_tween()
	go.tween_method(func(t: float) -> void: what.position = from.lerp(to, t) + Vector3.UP * high * 4.0 * t * (1.0 - t), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
	await go.finished

## where the n-th lies in the steamer, or on a plate
static func seat(n: int, wide := 0.082) -> Vector3: return Vector3(cos(n * TAU / 5.0) * wide, 0.052, sin(n * TAU / 5.0) * wide)

func finish() -> void:
	$Lid.visible = true; var down: Vector3 = $Steamer.position + Vector3(0, 0.075, 0); $Lid.position = down + Vector3(0.1, 0.25, 0.0)
	await _to($Lid, down, 0.7, 0.0); $Made.visible = false; Sound.play("pots", $Lid.global_position, -12.0)
	$Steam.emitting = true; Sound.play("sizzle", $Lid.global_position, -10.0)
	await _wait(3.4)
	$Steam.emitting = false

func keep() -> void: Game.flags.momo_day = Game.day; Game.set_flag("momos", made)

## A round of dough, and how it closes: `done` folds of nine go round it, each gathers its piece of the edge to the top.
static func shape(folds: Array, done: float, mesh := ArrayMesh.new()) -> ArrayMesh:
	const RIM := [[0.0, 0.0, 0.0, 0.004], [0.4, 0.024, 0.032, 0.001], [0.7, 0.041, 0.043, 0.017], [0.88, 0.051, 0.03, 0.034], [1.0, 0.058, 0.009, 0.043]]        # how far out; open: radius; closed: radius, height
	const SIDES := 36
	var points := PackedVector3Array(); var colours := PackedColorArray(); var faces := PackedInt32Array()
	for r in RIM.size():
		var far: float = RIM[r][0]
		for s in SIDES + 1:
			var turn := fposmod(s * float(FOLDS) / SIDES, FOLDS); var mine := int(turn)
			var shut := clampf(done - turn + 0.5, 0.0, 1.0); shut = shut * shut * (3.0 - 2.0 * shut)
			var ear: float = folds[mine] if mine < folds.size() else 0.0
			var pleat := cos(turn * TAU) * far * shut
			var wide := lerpf(RIM[r][1], RIM[r][2] * (1.0 + 0.2 * pleat) + ear * 0.014 * pow(far, 3.0) * sin((turn - mine) * PI), shut)
			var high := lerpf(0.004 + 0.012 * far * far * minf(1.0, done), RIM[r][3] + ear * 0.026 * pow(far, 5.0) * sin((turn - mine) * PI), shut)
			var a := s * TAU / SIDES + shut * far * 0.7
			points.append(Vector3(cos(a) * wide, high, sin(a) * wide)); var c := DOUGH * (1.0 - 0.16 * shut * far * (0.5 - 0.5 * cos(turn * TAU))); c.a = 1.0; colours.append(c)
			if r + 1 < RIM.size() and s < SIDES: var v := r * (SIDES + 1) + s; faces.append_array([v, v + 1, v + SIDES + 1, v + 1, v + SIDES + 2, v + SIDES + 1])
	var tool := SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size(): tool.set_color(colours[i]); tool.add_vertex(points[i])
	for i in faces: tool.add_index(i)
	tool.generate_normals(); mesh.clear_surfaces()
	return tool.commit(mesh)
