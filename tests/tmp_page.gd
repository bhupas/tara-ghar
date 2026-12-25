extends Node
func _ready() -> void:
	Game.save_path = "user://tmp_page"; Settings.path = Game.save_path + ".cfg"; Main.fresh = true
	var main: Main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	while main.ui.mode != "letter": await get_tree().process_frame
	main.ui.closed.emit(); await get_tree().create_timer(0.5).timeout; main.ui.mode = "play"; main.player.get_off()
	for flag: String in ["door_fell", "stove_lit", "met_maya", "has_seeds", "has_jars", "has_mat", "grew_radish", "grew_potato", "sold_by_night"]: Game.flags[flag] = true
	Game.flags.order_3 = 5
	Story.step = Story.steps[-1]; Game.flags.step = "live"; Game.flags.season = "spring"; Game.lamps = range(1, 60); Game.day = 20; Game.hour = 9.0; Game.flags.tally = {"radish": 34, "potato": 21, "mustard": 8, "pumpkin": 3}; Game.flags.earned = 1840
	Game.flags["pet_hen_1"] = {"love": 21}; Game.flags["pet_goat_1"] = {"love": 9}
	var f := {}; for i in 120: f[i] = {"crop": Bed.FARM.crops.keys()[(i % 12) / 2 + 6 * (i / 60)], "grown": 1.0, "at": Bed.now(), "wet": Bed.now() + (1.0 if i % 12 < 6 else -1.0)}
	Game.flags.field = f; Game.loaded.emit(); Farm.morning()
	for item: String in ["hen", "hen", "goat", "seed_radish", "milk", "milk", "milk", "milk", "egg", "egg", "tomato", "tomato", "garlic", "chilli", "chilli", "radish", "radish", "radish", "pumpkin", "compost", "hay", "rice", "bean", "bean"]: Game.give(item)
	main.player.put(Vector3(309.8, Ground.height(309.8, 103.5) + 0.2, 103.5), 0.0); main.player.yaw = -0.75; main.player.pitch = -0.3; await _shot("field")
	main.ui.mode = "book"; await _shot("map"); main.ui.turn_page(); await _shot("page"); main.ui.turn_page(); await _shot("makes"); main.ui.mode = "play"
	Story._open_talk(Farm.talk("make_hearth")); await get_tree().create_timer(2.0).timeout; main.ui._next(); await _shot("hearth"); Story.finish_talk(5)
	Story._open_talk(Farm.talk("board")); for i in 9: await get_tree().create_timer(0.5).timeout; if main.ui.answers.get_child_count() == 0: main.ui._next()
	await _shot("board"); Story.finish_talk(3); Story._open_talk(Farm.talk("crate")); await get_tree().create_timer(2.0).timeout; main.ui._next(); await _shot("crate"); get_tree().quit()
func _shot(what: String) -> void: await get_tree().create_timer(0.7).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://build/shots/tmp_%s.png" % what)
