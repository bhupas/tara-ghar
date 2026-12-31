class_name Craft extends Node3D
## A quiet piece of work with the hands: pottery.gd, weaving.gd and momo.gd. Nothing can go wrong, and what you made stays in the house (kept.gd).
## Story.moment(id) begins it, the talk `talk` ends it. It needs only use, jump, left, right, forward, back, the look stick, and a hand on the mouse
## or a finger on the glass. The words are in data/crafts.json.

signal over

@export var id := ""
@export var who := ""              ## sits or stands beside you, at the marker Beside
@export var place := ""            ## a marker of scenes/people.tscn, for work outside this house
@export var talk := ""
@export var lens := 48.0

var words: Dictionary
var ui: UI
var player: Player
var him: Person
var hand := Vector2.ZERO           ## how far the mouse, finger or stick has moved since the last frame; 1 is about the height of the screen
var keys := Vector2.ZERO           ## the four directions, held
var _moved := Vector2.ZERO

func _ready() -> void:
	words = Story._read("crafts")[id]
	Story.moment.connect(func(what: String) -> void: if what == id: play())
	_active(false)

func _active(on: bool) -> void: visible = on; $Words.visible = on; set_process(on); set_process_input(on)

func play() -> void:
	await get_tree().process_frame          # the talk that began it has to close first
	player = get_tree().get_first_node_in_group("player"); ui = player.get_node("../UI")
	var people := player.get_node("../People"); him = people.villagers.filter(func(one: Person) -> bool: return one.who == who)[0]
	var body := player.global_position; var yaw := player.yaw; var wide := player.camera.fov
	ui.mode = "game"; Game.clock_runs = false; him.borrowed = true
	await ui.fade(1.0, 0.5)
	if place: global_transform = Day.spot(place, people)
	him.steps.clear(); him._put($Beside.global_transform); him.snap("stand"); him.show(); him.look_at_player(true)
	player.stood = body; player.put($Seat/Eyes.global_position - Vector3.UP * player.EYES, 0.0); player.sit($Seat);          # people look at where your eyes are when you stand
	player.pitch = $Seat/Eyes.rotation.x; player.camera.fov = lens
	if player._climbing: player._climbing.kill()          # you are there at once
	player._seat_eyes = $Seat/Eyes.global_transform; player.rig.global_transform = player._seat_eyes
	begin(); _active(true); _show_keys()
	await _wait(0.3); await ui.fade(0.0, 0.8)
	await over
	set_process(false); set_process_input(false); $Words.visible = false
	await finish()
	var face := player._seat_eyes.origin.direction_to(him.global_position + Vector3.UP * him.eye_height())          # and what do they say?
	var look := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	look.tween_property(player, "pitch", asin(face.y), 0.9); look.tween_property(player, "yaw", lerp_angle(player.yaw, atan2(-face.x, -face.z), 1.0), 0.9)
	him.act("nod"); await _wait(1.9)
	await ui.fade(1.0, 0.6)
	_active(false); him.look_at_player(false); him.free_again()
	player.camera.fov = wide; player.stand_up(true); player.put(body, yaw); player.stood = null
	Game.clock_runs = true; Game.pass_time(0.5); ui.mode = "play"; keep()          # not before: a flag may let somebody speak
	await ui.fade(0.0, 0.8)
	Story.say(talk)

# ---- what each of them does in its own way

func begin() -> void: pass
func work(_delta: float) -> void: pass
func use() -> void: pass
func enough() -> void: over.emit()        ## jump
func finish() -> void: pass              ## a last look at it
func keep() -> void: pass                ## into Game.flags

func _process(delta: float) -> void:
	if ui.mode != "game": return
	keys = Input.get_vector("left", "right", "forward", "back")
	hand = _moved + Input.get_vector("look_left", "look_right", "look_up", "look_down") * delta * 0.7; _moved = Vector2.ZERO
	if Input.is_action_just_pressed("use"): use()
	elif Input.is_action_just_pressed("jump"): enough()
	work(delta)

func _input(event: InputEvent) -> void:
	if ui.mode != "game" or event is not InputEventMouseMotion or event.device == InputEvent.DEVICE_ID_EMULATION: return
	_moved += event.relative * Settings.values.look * 0.0012
	get_viewport().set_input_as_handled()          # your head stays still

## a finger that taps anywhere (touch.gd)
func tap(_where: Vector2) -> void: if is_processing(): use()
func touch(_where: Vector2) -> void: pass                    ## it lands

func _show_keys(use_word := "use", jump_word := "jump") -> void:
	$Words/Keys.text = words.hand + "      " + words[use_word] + "      " + words[jump_word]

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds, false).timeout
