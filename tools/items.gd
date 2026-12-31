extends Node3D
## Photographs every thing one can carry, buy or make, each alone and without a background: build/items/<item>.png. tools/items.py says what comes before and after.
## Run: bash tools/shot.sh run=res://tools/items.tscn

const SIDE := 384
const THERE := {"log": "village/log", "slate": "village/slate", "slipper": "village/slipper", "ball": "village/ball", "coal": "village/coal_lump", "comb": "village/comb_wild", "school_book": "village/school_book", "map_piece": "village/map_scrap", "old_blanket": "village/old_blanket",
	"asala": "village/fish_asala", "katle": "village/fish_katle", "sidra": "village/fish_sidra", "hen": "people/hen", "duck": "people/duck", "goat": "people/goat", "sheep": "people/sheep", "buffalo": "people/buffalo",
	"tool_wide_hoe": "hands/hoe", "tool_big_can": "village/watering_can", "tool_big_doko": "village/doko", "has_jars": "village/farm_jars+village/farm_jars_full", "has_mat": "village/farm_mat+village/farm_mat_full", "has_churn": "village/farm_churn", "has_needles": "village/farm_needles+village/farm_needles_full"}
const SIDEWAYS := Vector3(1.0, 0.25, 0.7)
const ANGLE := {"asala": Vector3(1, 0.1, 0.1), "katle": Vector3(1, 0.1, 0.1), "sidra": Vector3(1, 0.1, 0.1), "hen": SIDEWAYS, "duck": SIDEWAYS, "goat": SIDEWAYS, "sheep": SIDEWAYS, "buffalo": SIDEWAYS, "slate": Vector3(0.3, 0.8, 0.9), "map_piece": Vector3(0, 1, 0.1), "seed_bag": Vector3(0.0, 0.1, 1), "has_mat": Vector3(0.3, 0.7, 0.9), "prayer_flags": Vector3(0, 0, 1), "frame": Vector3(0.3, 0.1, 1), "mirror": Vector3(0.3, 0.1, 1), "star_map": Vector3(0.2, 0.1, 1), "scarf_hanging": Vector3(0.2, 0.1, 1), "mask_wall": Vector3(0.3, 0.1, 1)}
const HIDE := ["Rain", "Hood", "Kid", "Shadow"]

func _ready() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var models := {}
	for what: String in THERE: models[what] = THERE[what]
	for what: String in Home.data.things: models["decor_" + what] = Decor.MODELS % what
	for file in DirAccess.get_files_at("res://build/items"): if file.ends_with(".glb"): models[file.get_basename()] = "res://build/items/" + file
	var view := SubViewport.new(); view.size = Vector2i(SIDE, SIDE); view.transparent_bg = true; view.own_world_3d = true; view.msaa_3d = Viewport.MSAA_8X; view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(view)
	var air := WorldEnvironment.new(); air.environment = Environment.new(); air.environment.background_mode = Environment.BG_CLEAR_COLOR; air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; air.environment.ambient_light_color = Color(0.86, 0.86, 1.0); air.environment.ambient_light_energy = 0.75; view.add_child(air)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.85, 0.75, 0); sun.light_color = Color(1, 0.94, 0.82); sun.light_energy = 1.3; sun.shadow_enabled = true; view.add_child(sun)
	var camera := Camera3D.new(); camera.fov = 26; view.add_child(camera); camera.make_current()
	for what: String in models:
		var one := Node3D.new(); view.add_child(one)
		for path: String in models[what].split("+"): one.add_child(_load(path))
		await get_tree().process_frame; var box := AABB(); var first := true
		for part: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
			if "_from" in part.name or HIDE.any(func(word: String) -> bool: return word in part.name): part.visible = false; continue
			part.visibility_range_end = 0.0; var its := part.global_transform * part.mesh.get_aabb(); box = its if first else box.merge(its); first = false
		var from: Vector3 = ANGLE.get(what.trim_prefix("decor_"), Vector3(0.5, 0.55, 1.0)).normalized(); var r := box.size.length() / 2.0
		camera.near = r * 0.05; camera.far = r * 20.0; camera.position = box.get_center() + from * r / sin(deg_to_rad(13.0)); camera.look_at(box.get_center(), Vector3.UP if absf(from.y) < 0.9 else Vector3.FORWARD)
		for frame in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("res://build/items/%s.png" % what); one.free()
	print("ITEMS ", models.size()); get_tree().quit()

## What was made for a picture only is not part of the game: it is read as it is, with the same materials.
func _load(path: String) -> Node3D:
	if not path.begins_with("res://build"): return load(path if path.begins_with("res://") else "res://art/models/%s.glb" % path).instantiate()
	var reader := GLTFDocument.new(); var state := GLTFState.new(); reader.append_from_file(path, state); var scene: Node3D = reader.generate_scene(state)
	for part: Node in scene.find_children("*", "", true, false):
		if part is ImporterMeshInstance3D or part is MeshInstance3D:
			for i in part.mesh.get_surface_count():
				for home: String in ["res://art/models/village/%s.tres", "res://art/materials/%s.tres"]:
					var known := home % part.mesh.surface_get_material(i).resource_name
					if ResourceLoader.exists(known): part.mesh.surface_set_material(i, load(known))
	return scene
