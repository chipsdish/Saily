class_name BoatControls
extends Node

const ILCADimensionsScript := preload("res://scripts/boat/ILCADimensions.gd")

@export var rudder_rate := 2.9
@export var rudder_follow_rate := 6.0
@export var rudder_center_snap_zone := 0.12
@export var rudder_center_return_rate := 1.6
@export var rudder_center_snap_epsilon := 0.012
@export var loaded_rudder_rate_scale := 0.34
@export var trim_rate := 0.32
@export var hike_rate := 1.35
@export var fore_aft_rate := 0.8
@export var seated_hike_amount := 1.8
@export var center_hike_amount := 0.08

var rudder := 0.0
var rudder_target := 0.0
var mainsheet := 0.48
var outhaul := 0.45
var cunningham := 0.25
var vang := 0.45
var hike := -0.72
var crew_side := -1
var hike_amount := 0.72
var crew_fore_aft := ILCADimensionsScript.CREW_FORE_AFT_DEFAULT_M
var beam_reach_requested := false
var rudder_load := 0.0
var rudder_control_side := -1
var pending_rudder_control_side := -1
var waiting_for_rudder_release := false


func _ready() -> void:
	_ensure_default_input_map()


func update_from_input(delta: float, upwind_rudder_sign: float = 1.0) -> void:
	var crossed_boat: bool = Input.is_action_just_pressed("cross_boat")
	var tiller_input: float = Input.get_axis("rudder_left", "rudder_right")
	if crossed_boat:
		crew_side *= -1
		pending_rudder_control_side = crew_side
		if absf(tiller_input) > 0.01:
			waiting_for_rudder_release = true
		else:
			rudder_control_side = pending_rudder_control_side
			waiting_for_rudder_release = false

	if waiting_for_rudder_release and absf(tiller_input) <= 0.01:
		rudder_control_side = pending_rudder_control_side
		waiting_for_rudder_release = false

	if not crossed_boat and absf(tiller_input) > 0.01:
		var push_input: float = -tiller_input * float(rudder_control_side)
		var actual_rudder_input: float = push_input * upwind_rudder_sign
		var rudder_rate_scale: float = lerpf(1.0, loaded_rudder_rate_scale, rudder_load)
		rudder_target = clampf(rudder_target + actual_rudder_input * rudder_rate * rudder_rate_scale * delta, -1.0, 1.0)
	elif not crossed_boat and absf(rudder_target) < rudder_center_snap_zone:
		rudder_target = move_toward(rudder_target, 0.0, rudder_center_return_rate * delta)
		if absf(rudder_target) < rudder_center_snap_epsilon:
			rudder_target = 0.0
	rudder = lerpf(rudder, rudder_target, clampf(delta * rudder_follow_rate, 0.0, 1.0))

	mainsheet = _trim_axis(mainsheet, "sheet_out", "sheet_in", delta)
	outhaul = _trim_axis(outhaul, "outhaul_ease", "outhaul_tighten", delta)
	cunningham = _trim_axis(cunningham, "cunningham_ease", "cunningham_tighten", delta)
	vang = _trim_axis(vang, "vang_ease", "vang_tighten", delta)

	var hike_input: float = Input.get_axis("hike_in", "hike_out")
	var fore_aft_modifier: bool = Input.is_key_pressed(KEY_SHIFT)
	if fore_aft_modifier:
		var fore_aft_input: float = -hike_input * float(crew_side)
		crew_fore_aft = clampf(
			crew_fore_aft + fore_aft_input * fore_aft_rate * delta,
			ILCADimensionsScript.CREW_FORE_AFT_MIN_M,
			ILCADimensionsScript.CREW_FORE_AFT_MAX_M
		)
	else:
		var outward_hike_input: float = hike_input * float(crew_side)
		hike_amount = clampf(hike_amount + outward_hike_input * hike_rate * delta, center_hike_amount, seated_hike_amount)
	var target_hike: float = float(crew_side) * hike_amount
	hike = move_toward(hike, target_hike, hike_rate * delta)

	if Input.is_action_just_pressed("beam_reach_reset"):
		beam_reach_requested = true


func consume_beam_reach_request() -> bool:
	if not beam_reach_requested:
		return false
	beam_reach_requested = false
	return true


func set_rudder_load(load: float) -> void:
	rudder_load = clampf(load, 0.0, 1.0)


func _trim_axis(value: float, ease_action: StringName, tighten_action: StringName, delta: float) -> float:
	var axis := Input.get_axis(ease_action, tighten_action)
	return clampf(value + axis * trim_rate * delta, 0.0, 1.0)


func _ensure_default_input_map() -> void:
	_add_key_action("rudder_left", KEY_A)
	_add_key_action("rudder_right", KEY_D)
	_add_key_action("sheet_in", KEY_W)
	_add_key_action("sheet_out", KEY_S)
	_add_key_action("hike_in", KEY_Q)
	_add_key_action("hike_out", KEY_E)
	_add_key_action("outhaul_ease", KEY_Z)
	_add_key_action("outhaul_tighten", KEY_X)
	_add_key_action("cunningham_ease", KEY_C)
	_add_key_action("cunningham_tighten", KEY_V)
	_add_key_action("vang_ease", KEY_B)
	_add_key_action("vang_tighten", KEY_N)
	_add_key_action("cross_boat", KEY_F)
	_add_key_action("beam_reach_reset", KEY_R)


func _add_key_action(action_name: StringName, physical_keycode: int) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, 0.2)

	for event in InputMap.action_get_events(action_name):
		if event is InputEventKey and event.physical_keycode == physical_keycode:
			return

	var key := InputEventKey.new()
	key.physical_keycode = physical_keycode
	InputMap.action_add_event(action_name, key)
