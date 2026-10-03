@tool
extends Node3D
## The village keeps its hours: windows go dark one by one, kitchens smoke at 6 and 18 h, grain and laundry are out on dry days.

const WINDOW := preload("res://art/models/village/window.tres")
const SMOKE := preload("res://art/models/village/smoke.tres")
var wait := 0.0

func _ready() -> void:
	_process(1.0)

func _process(delta: float) -> void:
	wait -= delta
	if wait > 0.0 or Engine.is_editor_hint(): return
	wait = 0.5
	WINDOW.set_shader_parameter("hour", Game.hour)
	var fire := maxf(cooking(Game.hour, 6.0), cooking(Game.hour, 18.0))
	SMOKE.set_shader_parameter("strength", fire)
	get_tree().call_group("kitchen_smoke", "set_visible", fire > 0.0)
	var camera := get_viewport().get_camera_3d()
	for thing: Node3D in get_tree().get_nodes_in_group("out_by_day"):
		var out := out_now(Game.hour, Game.weather)
		if thing.visible != out and (camera == null or wait_unseen(camera, thing)): thing.visible = out

## 0 to 1: how much the kitchens smoke around this hour
static func cooking(hour: float, meal: float) -> float:
	return clampf(1.6 - absf(hour - meal), 0.0, 1.0)

static func out_now(hour: float, weather: String) -> bool:
	return hour > 7.5 and hour < 17.8 and weather != "rain"

## mats and washing are taken in only when nobody is looking
static func wait_unseen(camera: Camera3D, thing: Node3D) -> bool:
	return camera.global_position.distance_to(thing.global_position) > 60.0 or not camera.is_position_in_frustum(thing.global_position)
