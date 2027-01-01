class_name Radio extends AudioStreamPlayer
## Real stations from Nepal (data/radio.json), live. A thread of its own listens, cuts the stream into whole MP3 frames and decodes them, so no picture ever waits for it.

signal changed

const PIECE := 40                    ## frames decoded at a time, about a second
const BEFORE := 10                   ## frames decoded again in front of each piece: a frame may keep a part of itself in the ones before it
const AHEAD := 3.0                   ## seconds in hand before you hear it
const LOUD := -22.0                  ## dB. Some stations send eight times as loud as others
const HERTZ := [[44100, 48000, 32000], [22050, 24000, 16000], [11025, 12000, 8000]]
const KBPS := [[0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320], [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160]]
static var stations: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/radio.json"))

var state := "off"                   ## off, tuning, live, lost
var hushed := false                  ## the story has its own music now
var _want := -1                      ## the station the thread is to hear, -1: none
var _gain := 0.0
var _again := false                 ## it was on when the phone put the game away
var _tape: AudioStreamGenerator
var _ear: AudioStreamGeneratorPlayback
var _thread: Thread

static func station() -> int: return clampi(Game.flags.get("station", 0), 0, stations.size() - 1)

func tune(which: int) -> void:
	Game.flags.station = posmod(which, stations.size()); stop(); volume_linear = 0.0; _gain = 0.0
	_tape = AudioStreamGenerator.new(); _tape.buffer_length = 12.0; stream = _tape; play(); _ear = get_stream_playback(); stream_paused = true
	_want = station(); _tell(_want, "tuning"); set_process(true)
	if not _thread: _thread = Thread.new(); _thread.start(_listen)

func off() -> void:
	_want = -1; stop(); set_process(false); state = "off"; changed.emit()
	if _thread: _thread.wait_to_finish(); _thread = null          # it looks up every 20 ms

func _ready() -> void: set_process(false)
func _exit_tree() -> void: off()
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED: _again = _again or state != "off"; off()          # a phone in the pocket loads nothing
	elif what == NOTIFICATION_APPLICATION_RESUMED and _again: _again = false; tune(station())
func _process(delta: float) -> void: volume_linear = move_toward(volume_linear, 0.0 if hushed else _gain, delta * 0.5)

## How strong the music is this moment, 0 to 1: what the lights of a radio follow.
func beat() -> float: return clampf(inverse_lerp(-34.0, -10.0, AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("Music"), 0)), 0.0, 1.0) if state == "live" else 0.0

func _tell(from: int, what: String) -> void:
	if from != _want: return
	stream_paused = what != "live"
	if state != what: state = what; changed.emit()

# ---- in the thread

func _listen() -> void:
	while _want >= 0:
		var mine := _want; _hear(mine)
		_tell.call_deferred(mine, "lost")
		for i in 200: if _want == mine: OS.delay_msec(20)          # and tries again after four seconds
		if _want == mine: _tell.call_deferred(mine, "tuning")

## Waits while the connection is in one of these states. false: something went wrong, or you turned the knob.
func _wait(web: HTTPClient, mine: int, states: Array) -> bool:
	for i in 750:
		web.poll(); if _want != mine: return false
		if web.get_status() not in states: return web.get_status() in [HTTPClient.STATUS_CONNECTED, HTTPClient.STATUS_BODY]
		OS.delay_msec(20)
	return false

## Until the station is gone or you want another one.
func _hear(mine: int) -> void:
	var url: String = stations[mine].url
	for hop in 4:
		var web := HTTPClient.new(); var part := RegEx.create_from_string("^(https?)://([^/:]+):?(\\d*)(/?.*)$").search(url); if not part: return
		web.connect_to_host(part.get_string(2), int(part.get_string(3)) if part.get_string(3) else -1, TLSOptions.client() if part.get_string(1) == "https" else null)
		if not _wait(web, mine, [HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING]): return
		web.request(HTTPClient.METHOD_GET, part.get_string(4) if part.get_string(4) else "/", ["User-Agent: TaraGhar"])
		if not _wait(web, mine, [HTTPClient.STATUS_REQUESTING]): return
		var to := ""; for line in web.get_response_headers(): if line.to_lower().begins_with("location:"): to = line.substr(9).strip_edges()
		if web.get_response_code() == 200: return _play(web, mine)
		if not to: return
		url = to

func _play(web: HTTPClient, mine: int) -> void:
	var tape := _tape; var ear := _ear; var room := ear.get_frames_available()
	var data := PackedByteArray(); var cuts := PackedInt32Array(); var live := false; var silent := 0; var loud := LOUD
	while _want == mine:
		web.poll(); var more := web.read_response_body_chunk() if web.get_status() == HTTPClient.STATUS_BODY else PackedByteArray()
		var held := (room - ear.get_frames_available()) / tape.mix_rate
		if live and held < 0.1: live = false; _tell.call_deferred(mine, "tuning")          # the net was too slow: first gather again
		if more.is_empty():
			silent += 1; if silent > 400 or web.get_status() != HTTPClient.STATUS_BODY: return
			OS.delay_msec(20); continue
		silent = 0; data.append_array(more); cut(data, cuts)
		while cuts.size() > BEFORE + PIECE and _want == mine:
			var head := frame(data, cuts[0]); var piece := decode(data.slice(cuts[0], cuts[BEFORE + PIECE]), head[1]); piece = piece.slice(maxi(0, piece.size() - PIECE * head[2]))
			tape.mix_rate = head[1]; while _want == mine and not ear.can_push_buffer(piece.size()): OS.delay_msec(20)
			ear.push_buffer(piece); var sum := 0.0; for i in range(0, piece.size(), 50): sum += piece[i].length_squared()
			var now := linear_to_db(sqrt(sum / maxf(piece.size() / 50.0, 1.0) / 2.0) + 0.0001); loud = now if loud == LOUD else lerpf(loud, now, 0.08) if now > -50.0 else loud; set_deferred("_gain", db_to_linear(clampf(LOUD - loud, -20.0, 10.0)))
			var gone := cuts[PIECE]; data = data.slice(gone); cuts = cuts.slice(PIECE); for i in cuts.size(): cuts[i] -= gone
			if not live and (room - ear.get_frames_available()) / tape.mix_rate > AHEAD: live = true; _tell.call_deferred(mine, "live")

## The MP3 frame that begins here: [its bytes, hertz, samples], or [] if none does.
static func frame(data: PackedByteArray, at: int) -> Array:
	if at + 4 > data.size() or data[at] != 0xFF or data[at + 1] & 0xE6 != 0xE2: return []
	var version: int = [2, -1, 1, 0][data[at + 1] >> 3 & 3]; var kbps := data[at + 2] >> 4; var hertz := data[at + 2] >> 2 & 3; if version < 0 or hertz == 3 or kbps in [0, 15]: return []
	var hz: int = HERTZ[version][hertz]; var samples := 576 if version else 1152
	return [samples / 8 * KBPS[mini(version, 1)][kbps] * 1000 / hz + (data[at + 2] >> 1 & 1), hz, samples]

## Adds the start of every frame that is whole by now. A frame counts only if another one follows it.
static func cut(data: PackedByteArray, cuts: PackedInt32Array) -> void:
	var at := 0; if cuts: at = cuts[-1] + frame(data, cuts[-1])[0]
	while at + 4 < data.size():
		var one := frame(data, at)
		if one and at + one[0] + 4 > data.size(): return
		if one and frame(data, at + one[0]): cuts.append(at); at += one[0]
		else: at += 1

static func decode(data: PackedByteArray, hz: int) -> PackedVector2Array:
	var all := PackedVector2Array(); var sound := AudioStreamMP3.load_from_buffer(data); if not sound: return all
	var play_ := sound.instantiate_playback(); play_.start(); var as_it_is := AudioServer.get_mix_rate() / hz * 1.000002          # sample by sample; a hair more, or rounding makes it slower
	while play_.is_playing(): all.append_array(play_.mix_audio(as_it_is, 1152))
	return all
