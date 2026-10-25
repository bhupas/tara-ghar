@tool
extends Node3D
## The village keeps its hours: windows go dark one by one, kitchens smoke at 6 and 18 h, grain and laundry are out on dry days.

const WINDOW := preload("res://art/models/village/window.tres")
const SMOKE := preload("res://art/models/village/smoke.tres")
var smoking := true
var out := true
var waiting: Array[Node]        ## mats and washing still to be taken in or put out

func _ready() -> void:
	if Engine.is_editor_hint(): return
	var clock := Timer.new(); clock.wait_time = 0.5; clock.autostart = true; clock.timeout.connect(look); add_child(clock)
	Game.loaded.connect(look)
	look()

## twice a second, and only what has changed
func look() -> void:
	WINDOW.set_shader_parameter("hour", Game.hour)
	var fire := maxf(cooking(Game.hour, 6.0), cooking(Game.hour, 18.0))
	if fire > 0.0: SMOKE.set_shader_parameter("strength", fire)
	if smoking != (fire > 0.0):
		smoking = fire > 0.0
		get_tree().call_group("kitchen_smoke", "set_visible", smoking)
	if out != out_now(Game.hour, Game.weather):
		out = not out
		waiting = get_tree().get_nodes_in_group("out_by_day")
	if waiting.is_empty(): return
	var camera := get_viewport().get_camera_3d()
	waiting = waiting.filter(func(thing: Node3D) -> bool:
		if camera and not unseen(camera, thing): return true
		thing.visible = out
		return false)

## 0 to 1: how much the kitchens smoke around this hour
static func cooking(hour: float, meal: float) -> float:
	return clampf(1.6 - absf(hour - meal), 0.0, 1.0)

static func out_now(hour: float, weather: String) -> bool:
	return hour > 7.5 and hour < 17.8 and weather != "rain"

## mats and washing are taken in only when nobody is looking
static func unseen(camera: Camera3D, thing: Node3D) -> bool:
	return camera.global_position.distance_to(thing.global_position) > 60.0 or not camera.is_position_in_frustum(thing.global_position)
