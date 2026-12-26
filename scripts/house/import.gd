@tool
extends "res://tools/import_model.gd"
## Imported house models: also looks for materials in art/models/house/, and lets small things fade out far away.

const OUTER := ["outside.glb", "roof.glb"]

func _post_import(scene: Node) -> Object:
	super(scene)
	var thing := get_source_file().contains("/things/"); var mend := get_source_file().contains("/mends/"); var open_air := get_source_file().contains("/mends/outside/")
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = node.mesh
		for i in mesh.get_surface_count():
			var old := mesh.surface_get_material(i)
			for kind: String in ["%s"] if open_air else ["%s", "room_%s"] if not get_source_file().get_file() in OUTER else ["%s", "outer_%s"]:        # room_: matt, outer_: can melt away, see house.py
				var path := "res://art/models/house/%s.tres" % (kind % old.resource_name)
				if ResourceLoader.exists(path): mesh.surface_set_material(i, load(path))
		var leafy := false
		for i in mesh.get_surface_count(): leafy = leafy or mesh.surface_get_material(i).resource_path.ends_with("leaf.tres")
		if node.name in ["Mid", "Far"]:              # stands behind the finer one while that fades away, see house.gd
			node.visibility_range_begin = 24.0 if node.name == "Mid" else 47.0
			node.visibility_range_begin_margin = 3.0
		elif node.name != "Shade":                    # from the valley only "Far" is left
			node.visibility_range_end = 90.0 if open_air else 42.0 if thing and not leafy else 50.0 if get_source_file().contains("room_") else 60.0
			node.visibility_range_end_margin = 5.0
		if node.name != "Shade":
			node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DEPENDENCIES if node.name in ["Mid", "Far"] else GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if node.name in ["Shade", "Stairs"]: node.layers = 1 << 17      # between rooms: lit by the lamps on both sides
		var outdoors := leafy and ["Ivy", "Porch", "Roof", "Weeds", "Gift", "Tihar"].any(func(what: String) -> bool: return node.name.contains(what))
		if outdoors or open_air or not thing and get_source_file().get_file() in OUTER and node.name != "Shade": node.layers = 1 << 19        # outside
		# Shadows are the dearest part of a frame, so only big plain things throw one. Finely made ones have a "Shade" of plain boxes instead.
		if node.name == "Shade": node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		elif not node.name.contains("Door") and node.name != "Lattice" and (not thing or leafy or node.name.contains("Lamp") or node.name.contains("Rug") or mesh.get_aabb().get_longest_axis_size() < 0.6 or scene.has_node("Shade")):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: mesh.shadow_mesh = null          # only a third more to pack and load
	if mend:          # the pieces "1", "2" ... that mend it, in this order: mend.gd
		var whole := Node3D.new(); whole.name = "Whole"; scene.add_child(whole); whole.owner = scene
		for part: Node in scene.get_children(): if String(part.name).is_valid_int(): part.owner = null; scene.remove_child(part); whole.add_child(part); part.owner = scene
	return scene
