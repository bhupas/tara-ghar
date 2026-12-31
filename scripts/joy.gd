class_name Joy
## Small pictures that say what words need not: hearts over an animal you stroke, gold stars over a ripe harvest. One cloud of each, made when first needed.
const PICTURES := {"heart": [preload("res://art/ui/icons/heart.svg"), Color(0.93, 0.36, 0.38)], "star": [preload("res://art/ui/icons/star_four.svg"), Color(1.0, 0.80, 0.36)]}
static var _clouds := {}

static func rise(by: Node, what: String, at: Vector3, many := 5, wide := 0.2) -> void:
	var cloud: CPUParticles3D = _clouds.get(what) if is_instance_valid(_clouds.get(what)) else null
	if cloud == null:
		cloud = CPUParticles3D.new(); _clouds[what] = cloud; cloud.top_level = true; cloud.one_shot = true; cloud.emitting = false; cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.lifetime = 1.8; cloud.explosiveness = 0.35; cloud.mesh = QuadMesh.new(); cloud.mesh.size = Vector2.ONE * 0.11
		var paint := StandardMaterial3D.new(); paint.albedo_texture = PICTURES[what][0]; paint.albedo_color = PICTURES[what][1]; paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; paint.billboard_keep_scale = true; cloud.mesh.material = paint
		cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; cloud.direction = Vector3.UP; cloud.spread = 14.0; cloud.gravity = Vector3.ZERO; cloud.initial_velocity_min = 0.22; cloud.initial_velocity_max = 0.42
		cloud.scale_amount_min = 0.6; cloud.scale_amount_max = 1.15; cloud.scale_amount_curve = Curve.new()          # they pop out, float up and shrink away
		for point: Vector2 in [Vector2(0, 0), Vector2(0.14, 1), Vector2(0.62, 0.85), Vector2(1, 0)]: cloud.scale_amount_curve.add_point(point)
		if what == "heart": cloud.angle_min = -14.0; cloud.angle_max = 14.0
		else: cloud.angular_velocity_min = -70.0; cloud.angular_velocity_max = 70.0
		by.get_tree().current_scene.add_child(cloud)
	cloud.global_position = at; cloud.amount = many; cloud.emission_box_extents = Vector3(wide, 0.05, wide); cloud.restart()

## A soft hop, squashed first: it is glad.
static func hop(body: Node3D) -> void:
	if body.has_meta("hop") and (body.get_meta("hop") as Tween).is_running(): return
	var size := body.scale; var tween := body.create_tween(); body.set_meta("hop", tween)
	for step: Array in [[1.05, 0.88, 0.1], [0.96, 1.09, 0.13], [1.02, 0.96, 0.12], [1.0, 1.0, 0.12]]: tween.tween_property(body, "scale", size * Vector3(step[0], step[1], step[0]), step[2]).set_trans(Tween.TRANS_SINE)
