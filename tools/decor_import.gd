@tool
extends "res://tools/import_model.gd"
## Things for the house (tools/decor.py): the matt materials of its rooms; only what is big throws a shadow.

func _post_import(scene: Node) -> Object:
	super(scene)
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count():
			for kind: String in ["%s", "room_%s"]:
				var path := "res://art/models/house/%s.tres" % (kind % node.mesh.surface_get_material(i).resource_name)
				if ResourceLoader.exists(path): node.mesh.surface_set_material(i, load(path))
		node.visibility_range_end = 42.0; node.visibility_range_end_margin = 5.0; node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		var size := node.mesh.get_aabb().size
		if size[size.max_axis_index()] < 0.6 or size[size.min_axis_index()] < 0.08: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.mesh.shadow_mesh = null
	return scene
