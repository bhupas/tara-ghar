@tool
extends "res://tools/import_model.gd"
## Village models: also uses the materials in art/models/village/, and a node called Roof_to80 vanishes beyond 80 m, Far_from80 appears there.

func _post_import(scene: Node) -> Object:
	super(scene)
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count():
			var path := "res://art/models/village/%s.tres" % node.mesh.surface_get_material(i).resource_name
			if ResourceLoader.exists(path): node.mesh.surface_set_material(i, load(path))
			if path.ends_with("flame.tres"): node.extra_cull_margin = 0.5          # the fire is larger than its card
		for part in node.name.split("_"):
			if part.begins_with("to") and part.substr(2).is_valid_int(): node.visibility_range_end = float(part.substr(2)); node.visibility_range_end_margin = 4.0; node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			if part.begins_with("from") and part.substr(4).is_valid_int(): node.visibility_range_begin = float(part.substr(4)) - 5.0; node.visibility_range_begin_margin = 0.5        # there before the other begins to fade
			if part == "shadowonly": node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			if part.begins_with("Stage"): node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF        # eight beds of crops, too many leaves for a second pass
			if part == "noshadow": node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: node.mesh.shadow_mesh = null          # nothing would ever draw it
	return scene
