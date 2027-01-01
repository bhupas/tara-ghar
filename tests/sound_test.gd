extends Node
## Tests for everything you hear. Run: "$GODOT" --headless --path . res://tests/sound_test.tscn

const NAMES := "door_creak door_fall door_open door_close door shutter stove_door match fire_whoosh log_pick log_drop paper page book cat_mew purr bell_bike hop land brake pour_tea cup kettle chop sizzle stir dig plant water_plants pick_crop stone_set lamp_on lamp_off tap drawer switch sit stand dog_bark dog_pant chicken goat cow duck crow robot_squeak robot_beep robot_sad hammer notebook sleep wake coin thunder_far temple_bell star_chime coins scales sweep water_pot hoe knock bus_horn machine_turn machine_done job_done sheep sheep_bell crow_many kite_wind kite_string swing_creak rice_plant honey coal glass_wipe cloth splash_colour crowd_happy bowls thunder_near cat_answer cat_eats hand_bell " + SMALL
## What answers the small things you do, and what is heard beside the road.
const SMALL := "voice_man voice_woman voice_child got fond tick press plank bike_stand dog_happy milk snip wings chirp wash kids"
const SURFACES := ["grass", "leaves", "dirt", "gravel", "stone", "mud", "snow", "water", "wood"]
const MOODS := ["arrival", "house_dark", "home", "village", "forest", "rain", "night", "kitler", "market",
	"race", "holi", "monsoon", "dashain", "high_pass", "last_lamp", "he_comes", "tihar", "the_end"]

var failed := 0
var log_count := Count.new()
var sound: Node
var camera := Camera3D.new()

class Count extends Logger:
	var crashes := 0
	var warnings := 0
	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _notify: bool, type: int, _traces: Array) -> void:
		if type == ERROR_TYPE_WARNING: warnings += 1
		else: crashes += 1

func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		printerr("  FAILED: ", what)

func _ready() -> void:
	OS.add_logger(log_count)
	add_child(camera)
	camera.make_current()
	var count := 0
	for method in get_method_list():
		if method.name.begins_with("test_" + (OS.get_cmdline_user_args() + PackedStringArray([""]))[0]):
			Game.reset()
			Game.weather = "clear"
			camera.position = Vector3(330, 82, 110)
			sound = load("res://scenes/sound.tscn").instantiate(); sound._here()
			add_child(sound)
			sound.set_process(false)       # the tests move the time themselves
			print(method.name)
			await call(method.name)
			sound.free()
			count += 1
	failed += log_count.crashes
	print("%d tests, %d failed" % [count, failed])
	get_tree().quit(1 if failed else 0)

func wait(seconds: float) -> void:
	for i in int(seconds / 0.1): sound._process(0.1)

func strength(id: String) -> float:
	return (sound.find_child(id, true, false) as Node).volume_linear

## The sound as numbers, left and right by turns.
func samples(stream: AudioStream, from := 0.0, seconds := 1.0) -> PackedFloat32Array:
	var playback := stream.instantiate_playback()
	playback.start(from)
	return playback.mix_audio(1.0, int(seconds * AudioServer.get_mix_rate())).to_byte_array().to_float32_array()

func peak(x: PackedFloat32Array) -> float:
	var all := Array(x)
	return maxf(all.max(), -all.min())

func level(x: PackedFloat32Array) -> float:
	var sum := 0.0
	for v in x: sum += v * v
	return linear_to_db(sqrt(sum / x.size()))

func files(folder: String) -> Array:
	return Array(ResourceLoader.list_directory("res://audio/" + folder)).filter(func(f: String) -> bool: return f.get_extension() in ["ogg", "wav"])

func test_every_name_core_needs() -> void:
	for id in NAMES.split(" "):
		check(sound._shots.has(id), id + " exists")
	for surface: String in SURFACES:
		check(sound._steps.has(surface) and sound._steps[surface].streams_count >= 3, surface + " has three steps or more")
	for id: String in MOODS:
		check(sound._songs.has(id) and sound._songs[id].get_length() >= 35.0 and sound._songs[id].get_length() <= 120.0, id + " lasts 35 to 120 s")

func test_no_file_is_silent_or_clips() -> void:
	for folder: String in ["fx", "step", "loop", "music"]:
		for file: String in files(folder):
			var stream: AudioStream = load("res://audio/%s/%s" % [folder, file])
			var top := 0.0
			for second in ceili(stream.get_length()):
				top = maxf(top, peak(samples(stream, second)))
			check(top > 0.03 and top < 0.9, "%s/%s peaks at %.2f" % [folder, file, top])

func test_loops_have_no_seam() -> void:
	for file: String in files("loop"):
		var stream: AudioStreamOggVorbis = load("res://audio/loop/" + file)
		check(stream.loop, file + " repeats")
		var start := samples(stream, 0.0, 0.5)
		var end := samples(stream, stream.get_length() - 0.5, 0.499)
		check(absf(level(start) - level(end)) < 6.0, "%s starts at %.1f and ends at %.1f dB" % [file, level(start), level(end)])
		var across := samples(stream, stream.get_length() - 0.1, 0.2)
		var usual := 0.0
		var worst := 0.0
		for i in range(2, across.size()):
			var jump := absf(across[i] - across[i - 2])
			if absi(i - across.size() / 2) < 400: worst = maxf(worst, jump)
			else: usual = maxf(usual, jump)
		check(worst < maxf(usual * 2.0, 0.03), "%s jumps %.3f at the seam, %.3f elsewhere" % [file, worst, usual])

func test_steps_start_fast() -> void:
	var start := Time.get_ticks_usec()
	for i in 20: sound.step("grass")
	var each := (Time.get_ticks_usec() - start) / 20.0
	check(each < 300.0, "a step costs %d microseconds" % each)

func test_play() -> void:
	var before := sound.get_child_count()
	sound.play("cup")
	sound.play("dog_bark", Vector3(300, 80, 100), -3.0)
	sound.step("grass", 1.0)
	check(sound.get_child_count() == before + 3, "three sounds are playing")
	var far: AudioStreamPlayer3D = sound.get_child(before + 1)
	check(far.global_position == Vector3(300, 80, 100) and far.playing, "the dog barks over there")
	Game.weather = "rain"
	sound.step("grass", 1.0)
	check(sound.get_child_count() == before + 5, "rain adds a wet layer to a step")
	await get_tree().create_timer(1.5).timeout
	check(sound.get_child_count() == before, "finished sounds are gone")

func test_every_sound_of_the_story_exists() -> void:
	var before := log_count.warnings; var found := RegEx.create_from_string("sound:([a-z_]+)").search_all(FileAccess.get_file_as_string("res://data/story.json"))
	for one in found: sound.play(one.get_string(1))
	check(found.size() > 20 and log_count.warnings == before, "%d sounds, %d of them missing" % [found.size(), log_count.warnings - before])

func test_unknown_name_warns_once() -> void:
	var before := log_count.warnings
	for i in 3: sound.play("no_such_sound")
	check(log_count.warnings == before + 1, "one warning, no crash")
	sound.mood("no_such_mood")
	sound.loop("no_such_loop", true)
	sound.step("no_such_ground")
	check(log_count.warnings == before + 4, "the others warn as well")

func test_indoors() -> void:
	var room := Area3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(6, 3, 6)
	room.add_child(shape)
	add_child(room)
	room.add_to_group("indoors")
	room.position = Vector3(330, 82, 110)
	Game.weather = "rain"
	var outside := AudioServer.get_bus_index("Outside")
	camera.position.x += 20.0
	wait(5.0)
	check(AudioServer.get_bus_volume_db(outside) == 0.0 and strength("rain") > 0.9 * sound.AMBIENT and strength("rain_roof") == 0.0, "outdoors: rain on leaves, clear")
	camera.position.x -= 20.0
	wait(0.2)
	var part := AudioServer.get_bus_volume_db(outside)
	check(part < 0.0 and part > -8.0, "the change is smooth")
	wait(0.5)
	check(AudioServer.get_bus_volume_db(outside) < -8.0 and AudioServer.get_bus_effect(outside, 0).cutoff_hz < 1000.0, "indoors: outside is dull and quiet")
	check(strength("rain_roof") > 0.6 * sound.AMBIENT, "indoors: rain on the roof")
	check(sound.find_child("rain_roof").bus == &"World" and sound.find_child("rain").bus == &"Outside", "the roof itself is not muffled")
	check(sound._bus(Vector3(331, 82, 111)) == &"Effects" and sound._bus(Vector3(340, 82, 110)) == &"Outside", "a cup in the room is clear, a dog in the yard is not")
	room.free()
	wait(0.6)
	check(AudioServer.get_bus_volume_db(outside) == 0.0, "back outside")

func test_the_valley_by_the_hour() -> void:
	var yard := Vector3(330, 82, 110)
	var at := func(hour: float, where := yard) -> Dictionary:
		Game.hour = hour
		return sound.levels(where)
	check(at.call(6.5).birds_dawn > 0.5 and at.call(6.5).crickets < 0.1, "birds in the morning")
	check(at.call(13.0).insects > 0.8 and at.call(13.0).birds_dawn == 0.0, "insects at midday")
	check(at.call(23.0).crickets > 0.5 and at.call(23.0).birds_day == 0.0 and at.call(2.0).crickets > 0.5, "crickets at night")
	check(at.call(23.0, Vector3(316, 81, 141)).crickets > at.call(23.0, Vector3(250, 81, 141)).crickets, "more of them at the pond")
	check(at.call(13.0, Vector3(-520, 474, -820)).wind > at.call(13.0).wind + 0.5, "wind on the pass")
	var square := Vector3(-66, 48, 122)
	check(at.call(9.0, square).market == 1.0 and at.call(13.0, square).market == 0.0 and at.call(16.5, square).market == 1.0 and at.call(20.0, square).market == 0.0, "the market has its hours")
	Game.weather = "rain"
	check(at.call(6.5).birds_dawn < 0.2 and at.call(6.5).rain == 1.0, "rain quiets the birds")

func test_water_is_where_the_river_is() -> void:
	camera.position = Vector3(45, 60, -590)
	wait(0.2)
	check((sound.find_child("falls") as Node3D).global_position.distance_to(camera.position) < 40.0, "the waterfall roars at the waterfall")
	var point: Array = Ground.world.river[400]
	camera.position = Vector3(point[0], point[1] + 2.0, point[2])
	wait(0.2)
	check((sound.find_child("river") as Node3D).global_position.distance_to(camera.position) < 4.0, "the river runs in the river")
	var market: Array = Ground.world.places.market
	check((sound.find_child("market") as Node3D).global_position.distance_to(Vector3(market[0], market[1], market[2])) < 3.0, "the murmur is at the market")

func test_loop_fades() -> void:
	var kitchen := Vector3(325, 82, 118)
	sound.loop("tap", true, kitchen)
	sound.loop("tap", true, kitchen + Vector3(0, 3, 0))
	wait(0.2)
	var taps: Array = sound._loops.tap
	check(taps.size() == 2 and taps[0].playing and taps[0].volume_linear < 0.9, "it comes softly")
	wait(1.0)
	sound.loop("tap", false, kitchen)
	wait(1.0)
	check(not taps[0].playing and taps[1].volume_linear > 0.9, "only the closed tap stops")
	sound.loop("tap", false)
	wait(1.0)
	check(not taps[1].playing, "without a place, all of them stop")

func test_the_bus_carries_its_engine() -> void:
	var bus := Node3D.new(); add_child(bus); bus.position = Vector3(300, 82, 110)
	sound.loop("bus", true, bus)
	wait(1.0)
	bus.position.x += 40.0
	sound.loop("bus", true, bus, 1.4)
	wait(0.1)
	var engines: Array = sound._loops.bus
	check(engines.size() == 1 and engines[0].playing and engines[0].global_position == bus.global_position, "one engine, where the bus is")
	check(is_equal_approx(engines[0].pitch_scale, 1.4), "faster is higher")
	sound.loop("bus", false, bus)
	wait(1.0)
	check(not engines[0].playing, "and it stops")
	bus.free()
	wait(0.2)

func test_bike_and_purr_stop_by_themselves() -> void:
	sound.bike(6.0, "gravel")
	wait(0.2)
	check(strength("tyre_gravel") > 0.08 and strength("freewheel") > 0.0 and strength("tyre_dirt") == 0.0, "tyres on gravel")
	wait(1.0)
	check(strength("tyre_gravel") == 0.0, "no bike, no tyres")
	sound.purr(2.0)
	wait(2.0)
	var near := strength("purr")
	sound.purr(8.0)
	wait(2.0)
	check(near > strength("purr") and strength("purr") > 0.0, "fainter when he is further away")
	sound.purr(60.0)
	wait(2.0)
	check(strength("purr") > 0.05, "on a quiet night you hear him from 60 m")
	wait(8.0)
	check(strength("purr") == 0.0, "and it fades")
	var felt := []; Touch.on = true; Touch.motor = func(ms: int, _strength: float) -> void: felt.append(ms)
	sound.purr(2.0); wait(3.0); check(felt.size() > 10 and felt.size() < 30, "close to him a phone purrs too, breath by breath (%d)" % felt.size())
	felt.clear(); sound.purr(8.0); wait(3.0); check(felt.is_empty(), "from further away it only sounds"); Touch.on = false; Touch.motor = Input.vibrate_handheld

func test_music() -> void:
	var a: AudioStreamPlayer = sound.find_child("MusicA")
	var b: AudioStreamPlayer = sound.find_child("MusicB")
	var playing := func(id: String) -> bool:
		return [a, b].any(func(p: AudioStreamPlayer) -> bool: return p.playing and p.stream == sound._songs[id] and p.volume_linear > 0.4)
	wait(1.0)
	check(not a.playing and not b.playing, "silent until a mood is set")
	sound.mood("arrival")
	wait(1.0)
	check(playing.call("arrival"), "arrival plays")
	sound.mood("kitler")
	wait(1.0)
	check(a.playing and b.playing, "the two pieces cross")
	wait(9.0)
	check(playing.call("kitler") and not playing.call("arrival"), "then only the new one")
	sound._singer.stop()
	wait(20.0)
	check(not a.playing and not b.playing, "music rests")
	wait(130.0)
	check(playing.call("kitler"), "a story mood comes back until the story moves on")
	sound.mood("home")
	wait(10.0)
	sound._singer.stop()
	Game.hour = 9.0
	camera.position = Vector3(-66, 48, 122)
	wait(40.0)
	check(playing.call("market"), "everyday music follows the place")
	sound.mood("")
	wait(10.0)
	check(not a.playing and not b.playing, "silence when asked")

func test_choice_of_music() -> void:
	var yard := Vector3(330, 82, 110)
	Game.hour = 12.0
	check(sound.choice(yard) == "home", "home at Tara Ghar")
	check(sound.choice(Vector3(-152, 70, 34)) == "village", "village among the houses")
	Game.hour = 23.0
	check(sound.choice(yard) == "night", "night")
	Game.weather = "rain"
	check(sound.choice(yard) == "rain", "rain")
	Game.flags.season = "monsoon"
	Game.hour = 12.0
	check(sound.choice(yard) == "monsoon", "the long rain has its own music")
	Game.weather = "clear"
	check(sound.choice(yard) == "home", "but not on a dry day")
	check(sound.choice(Vector3(-520, 474, -820)) == "high_pass", "thin air on the pass")
	Game.flags.season = "dashain"
	check(sound.choice(Vector3(-152, 70, 34)) == "dashain", "Dashain in the village")
	Game.flags.season = "tihar"
	Game.hour = 20.0
	check(sound.choice(yard) == "tihar", "Tihar in the evening")
	Game.hour = 23.5
	check(sound.choice(yard) == "night", "and later the night")
	Game.hour = 12.0
	Game.flags.holi_day = true
	check(sound.choice(Vector3(-63, 48, 139)) == "holi" and sound.choice(yard) == "home", "Holi on the festival ground")

func test_a_big_scene_plays_once_and_life_goes_on() -> void:
	Game.hour = 12.0
	sound.mood("race")
	wait(1.0)
	check(sound._song == "race" and sound._singer.playing, "the race has its music")
	sound._singer.stop()
	wait(135.0)
	check(sound._song == "home" and sound._singer.playing, "afterwards the everyday music, also if nobody asks for it")

func test_the_year() -> void:
	var yard := Vector3(330, 82, 110)
	var at := func(season: String, hour: float, where := yard) -> Dictionary:
		Game.flags.season = season
		Game.hour = hour
		return sound.levels(where)
	check(at.call("winter", 23.0).crickets < at.call("autumn", 23.0).crickets * 0.3 and at.call("winter", 13.0).insects == 0.0, "winter is still")
	check(at.call("spring", 6.5).birds_dawn > at.call("autumn", 6.5).birds_dawn and at.call("winter", 6.5).birds_dawn < at.call("autumn", 6.5).birds_dawn, "most birds in spring, fewest in winter")
	var ground := Vector3(-63, 48, 139)
	check(at.call("spring", 18.0, ground).feast == 0.0, "no feast without a feast day")
	Game.flags.holi_day = true
	check(at.call("spring", 18.0, ground).feast == 1.0 and at.call("spring", 12.0, ground).feast == 0.0, "drum and laughter after 17 h on Holi")
	Game.flags.erase("holi_day"); Game.flags.tihar = true
	check(at.call("tihar", 19.0, ground).feast == 1.0 and at.call("tihar", 23.5, ground).feast == 0.0, "and at Tihar, until people sleep")
	check((sound.find_child("feast") as Node3D).global_position.distance_to(Ground.on(ground.x, ground.z)) < 4.0, "it comes from the festival ground")
	camera.position = Vector3(point_of(400).x, point_of(400).y + 2.0, point_of(400).z)
	Game.hour = 12.0; Game.flags.season = "monsoon"; wait(0.2); var full: float = sound._levels.river
	Game.flags.season = "winter"; wait(0.2)
	check(full > sound._levels.river, "the river is full in the monsoon")

func point_of(i: int) -> Vector3:
	var p: Array = Ground.world.river[i]
	return Vector3(p[0], p[1], p[2])

## How often this was started in so many seconds of small things.
func heard(id: String, seconds: float, ear: Vector3) -> int:
	var before := sound.get_child_count()
	for i in int(seconds / 0.1): sound._life(ear)
	var times := 0
	while sound.get_child_count() > before:
		var one: Node = sound.get_child(before)
		times += int(one.stream == sound._shots[id])
		one.free()
	return times

func test_small_things_of_the_year() -> void:
	seed(5)
	var pond := Vector3(318, 82, 145)
	Game.hour = 23.0
	Game.flags.season = "winter"
	check(heard("frog", 20.0, pond) == 0, "no frogs in winter")
	Game.flags.season = "autumn"
	var some := heard("frog", 20.0, pond)
	Game.flags.season = "monsoon"
	var many := heard("frog", 20.0, pond)
	check(some > 3 and many > some, "frogs at the pond (%d), more in the monsoon (%d)" % [some, many])
	Game.hour = 12.0
	var wood := Vector3(300, 98, -190)
	check(heard("cuckoo", 60.0, wood) > 0, "the cuckoo calls from spring to the monsoon")
	Game.flags.season = "winter"
	check(heard("cuckoo", 60.0, wood) == 0, "and is gone in winter")
	Game.hour = 19.0
	Game.flags.season = "tihar"
	check(heard("hand_bell", 20.0, Vector3(-120, 60, 60)) == 0, "no bells before the night of Lakshmi")
	Game.flags.tihar_night = true
	check(heard("hand_bell", 20.0, Vector3(-120, 60, 60)) > 1, "then from every house")

## The loudest 0.4 seconds of a sound as it is played, in dB. Not how loud the ear finds it: only to compare.
func loudest(id: String) -> float:
	var most := -99.0; var all: AudioStreamRandomizer = sound._shots[id]
	for i in all.streams_count:
		var stream := all.get_stream(i)
		for part in ceili(stream.get_length() / 0.2): most = maxf(most, level(samples(stream, part * 0.2, 0.4)))
	return most

func test_small_sounds_stay_small() -> void:
	var hands := minf(loudest("page"), loudest("cup"))
	for id in SMALL.split(" "):
		if id not in ["wash", "kids"]: check(loudest(id) < hands - 2.0, "%s: %.1f dB, a page or a cup: %.1f" % [id, loudest(id), hands])          # those two are far away and get quieter in _maybe

func test_many_at_once_are_one() -> void:
	var before := sound.get_child_count()
	for i in 5: sound.play("got")
	check(sound.get_child_count() == before + 1, "five presents in one moment: one sound")
	await get_tree().create_timer(0.2).timeout
	sound.play("got")
	check(sound.get_child_count() >= before + 1 and sound.get_child(-1).playing, "and the next one is heard again")

func test_everybody_has_a_voice() -> void:
	for who: String in Day.people: check(who == "kanchha" or who in sound.VOICES, who + " has a voice")
	for who: String in Story.names: check(who in ["note", "you", "kanchha", "market", "voice"] or who in sound.VOICES, who + " has a voice")
	for who: String in sound.VOICES: check(sound._shots.has("voice_" + sound.VOICES[who][0]) and (sound.VOICES[who][0] == "child" or not Day.people.get(who, {}).get("child", false)), who + " sounds as old as they are")
	check(sound.VOICES.hajurba[1] < sound.VOICES.rajan[1], "an old man is lower than a young one")
	var before := sound.get_child_count()
	for who: String in ["note", "you", "kanchha"]: sound.speak(who)
	check(sound.get_child_count() == before, "nobody hums the words nobody says")
	sound.speak("hajurba"); sound.speak("hajurba")
	check(sound.get_child_count() == before + 1 and is_equal_approx(sound.get_child(-1).pitch_scale, sound.VOICES.hajurba[1]), "one line, one voice, as high as his")
	sound.speak("asha", Vector3(331, 82, 110))
	check(sound.get_child(-1) is AudioStreamPlayer3D and sound.get_child(-1).global_position == Vector3(331, 82, 110), "it comes from where she stands")

func test_planks_of_a_bridge() -> void:
	var before := sound.get_child_count()
	for i in 60: sound.bike(4.0, "dirt")
	check(sound.get_child_count() == before, "no planks on a road")
	for i in 60: sound.bike(4.0, "wood")
	check(sound.get_child_count() > before, "a bridge has some")

func test_places_by_the_road() -> void:
	seed(7)
	var spot := func(kind: String) -> Vector3:
		for place: Dictionary in sound.BESIDE: if place.kind == kind: return Ground.on(place.x, place.z) + Vector3.UP * 1.6
		return Vector3.INF
	Game.hour = 12.0
	check(heard("sheep_bell", 60.0, spot.call("goats")) > 2, "small bells at a goat pen")
	check(heard("wash", 90.0, spot.call("farm")) > 0, "washing at a farm")
	Game.hour = 23.0
	check(heard("sheep_bell", 60.0, spot.call("goats")) == 0 and heard("wash", 60.0, spot.call("farm")) == 0, "at night they sleep")
	var strong := func(id: String, at: Vector3) -> float: camera.position = at; wait(3.0); return strength(id)
	Game.hour = 12.0
	check(strong.call("bees", spot.call("hives")) > 0.1, "bees at the hives")
	Game.hour = 23.0; check(strong.call("bees", spot.call("hives")) == 0.0, "but not at night")
	Game.hour = 12.0; Game.flags.season = "winter"; check(strong.call("bees", spot.call("hives")) == 0.0, "nor in winter")
	check(strong.call("flags", spot.call("shrine")) > 0.1 and strong.call("flags", Vector3(330, 82, 110)) == 0.0, "flags flutter at a shrine, not in the yard")
	check(strong.call("leaves", spot.call("rest")) > 0.1, "leaves over a resting place")

func test_school() -> void:
	seed(3)
	var school := Vector3.ZERO
	for home: Dictionary in Ground.world.homes: if home.id == "school": school = Vector3(home.x, home.y, home.z)
	Game.hour = 10.0; check(heard("kids", 90.0, school + Vector3(60, 0, 0)) > 0, "children at school")
	Game.hour = 20.0; check(heard("kids", 90.0, school + Vector3(60, 0, 0)) == 0, "who are at home in the evening")

func test_buses() -> void:
	for bus: String in ["Master", "Music", "World", "Effects"]:
		check(AudioServer.get_bus_index(bus) >= 0, bus + " can be turned up and down")
	check(AudioServer.get_bus_effect(0, 1) is AudioEffectHardLimiter, "nothing clips")
	var was := Settings.phone
	for phone: bool in [true, false]:
		Settings.phone = phone; Settings.apply(get_tree())
		check(AudioServer.is_bus_effect_enabled(0, 0) == phone, "the tone for small speakers is for phones only")
	Settings.phone = was

## tests/radio.mp3 in lumps, as the net brings it: cut and decoded in pieces it must be the same sound, to the last bit.
func test_radio_has_no_seams() -> void:
	seed(5); var all := FileAccess.get_file_as_bytes("res://tests/radio.mp3"); var data := PackedByteArray([7, 255, 9]); var cuts := PackedInt32Array(); var at := 0
	while at < all.size(): var some := randi_range(1, 3000); data.append_array(all.slice(at, at + some)); at += some; Radio.cut(data, cuts)
	cuts.remove_at(0)          # what the encoder wrote about the file: no station sends that
	var head := Radio.frame(data, cuts[0]); var size: int = head[2]; var n := Radio.PIECE; var last := (cuts.size() - 1 - Radio.BEFORE) / n * n + Radio.BEFORE
	var whole := Radio.decode(data.slice(cuts[0], cuts[last]), head[1]); var joined := PackedVector2Array()
	for i in range(Radio.BEFORE, last, n): var piece := Radio.decode(data.slice(cuts[i - Radio.BEFORE], cuts[i + n]), head[1]); joined.append_array(piece.slice(piece.size() - n * size))
	var worst := 0.0; var off := whole.size() - joined.size(); for i in joined.size(): worst = maxf(worst, joined[i].distance_to(whole[off + i]))
	check(cuts.size() > 150 and joined.size() == (last - Radio.BEFORE) * size and worst == 0.0, "%d frames, %d samples joined, worst difference %f" % [cuts.size(), joined.size(), worst])

## A small station of our own: first it sends you on to another address, then it plays. And one that has closed.
func test_radio() -> void:
	var door := TCPServer.new(); door.listen(8642, "127.0.0.1"); var all := FileAccess.get_file_as_bytes("res://tests/radio.mp3"); var was := Radio.stations; var guests: Array[StreamPeerTCP] = []
	Radio.stations = [{"name": "Ours", "url": "http://127.0.0.1:8642/old"}, {"name": "Nobody", "url": "http://127.0.0.1:8642/gone"}]
	var radio: Radio = sound.radio; var states := []; radio.changed.connect(func() -> void: states.append(radio.state))
	var run := func(until: String, seconds: float) -> void:
		for i in int(seconds * 20):
			if door.is_connection_available(): guests.append(door.take_connection())
			for guest in guests:
				guest.poll(); if guest.get_status() != StreamPeerTCP.STATUS_CONNECTED or not guest.get_available_bytes(): continue
				var asked := guest.get_utf8_string(guest.get_available_bytes())
				if "/gone" in asked: guest.put_data("HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n".to_utf8_buffer())
				elif "/old" in asked: guest.put_data("HTTP/1.1 302 Found\r\nLocation: http://127.0.0.1:8642/new\r\nContent-Length: 0\r\n\r\n".to_utf8_buffer())
				else: guest.put_data("HTTP/1.0 200 OK\r\nConnection: close\r\nContent-Type: audio/mpeg\r\n\r\n".to_utf8_buffer() + all)
			sound._process(0.05); await get_tree().create_timer(0.05).timeout; if radio.state == until: return
	sound.mood("home"); wait(6.0); check(sound._singer.playing and sound._singer.volume_linear > 0.5, "the valley has music")
	radio.tune(0); await run.call("live", 6.0); check(states == ["tuning", "live"] and not radio.stream_paused, "a station is found at its new address: %s" % [states])
	await run.call("", 1.5); check(radio.volume_linear > 0.1 and radio.get_playback_position() > 0.5, "and heard, %.2f loud" % radio.volume_linear); wait(6.0); check(not sound._singer.playing, "the valley's music makes room")
	sound.mood("race"); wait(0.3); await run.call("", 1.5); check(radio.volume_linear == 0.0 and sound._song == "race" and sound._singer.playing, "a big moment has its own music")
	sound.mood("home"); radio.tune(1); await run.call("lost", 4.0); check(radio.state == "lost" and Radio.station() == 1, "nobody there: %s" % radio.state)
	radio.tune(0); radio.notification(NOTIFICATION_APPLICATION_PAUSED); check(radio.state == "off" and not radio._thread, "a phone in the pocket loads nothing")
	radio.notification(NOTIFICATION_APPLICATION_RESUMED); await run.call("live", 6.0); check(radio.state == "live" and Radio.station() == 0, "and it is back with the game")
	radio.off(); radio.notification(NOTIFICATION_APPLICATION_PAUSED); radio.notification(NOTIFICATION_APPLICATION_RESUMED); check(radio.state == "off" and not radio.playing, "off is off"); Radio.stations = was

func test_every_station_can_be_asked() -> void:
	for one: Dictionary in Radio.stations: check(one.url.begins_with("http") and one.name and one.where and one.at > 88.0 and one.at < 108.0, "%s is complete" % one.name)
