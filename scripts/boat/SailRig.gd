class_name SailRig
extends Node3D

@export var sail_area_m2 := 7.06
@export var air_density := 1.225
@export var max_boom_angle_degrees := 88.0
@export var min_boom_angle_degrees := 16.0
@export var min_effective_speed := 0.65
@export var max_sail_force := 3180.0
@export var sail_drive_efficiency := 0.72
@export var center_of_effort_path: NodePath
@export var sail_luff_alignment_degrees := 18.0
@export var luff_max_bow_to_wind_degrees := 90.0
@export var flap_speed := 7.5
@export var luff_enter_rate := 3.4
@export var luff_exit_rate := 1.15
@export var boom_visual_rate := 5.2
@export var boom_max_swing_degrees_per_second := 82.0
@export var gybe_boom_swing_degrees_per_second := 640.0
@export var gybe_visual_rate := 26.0
@export var offwind_projected_drive := 0.56
@export var downwind_boom_hold_degrees := 150.0
@export var gybe_delay_eased_degrees := 50.0
@export var gybe_delay_trimmed_degrees := 22.0

var last_true_wind := Vector3.ZERO
var last_apparent_wind := Vector3.ZERO
var last_apparent_angle_degrees := 0.0
var last_aoa_degrees := 0.0
var last_boom_angle_degrees := 0.0
var last_cl := 0.0
var last_cd := 0.0
var last_force := Vector3.ZERO
var last_bow_to_wind_degrees := 180.0
var last_sail_to_wind_degrees := 90.0
var is_luffing := false
var required_crew_side := -1
var tack_just_changed := false

var _last_boom_side := 1.0
var _flap_time := 0.0
var _luff_amount := 0.0
var _visual_boom_angle := 0.0
var _flap_base_angle := 0.0
var _actual_boom_angle := 0.0
var _gybe_active := false
var _gybe_target_side := 1.0
var _gybe_boom_magnitude := 0.0


func calculate_forces(
	boat,
	wind: WindSystem,
	_delta: float,
	controls: BoatControls
) -> Array[ForceResult]:
	_flap_time += _delta
	tack_just_changed = false

	var center_of_effort: Vector3 = _get_center_of_effort(boat)
	last_true_wind = wind.get_wind_velocity(center_of_effort)

	var point_velocity: Vector3 = boat.get_point_velocity(center_of_effort)
	var apparent_wind: Vector3 = last_true_wind - point_velocity
	last_apparent_wind = apparent_wind

	var local_flow: Vector3 = boat.global_transform.basis.inverse() * apparent_wind
	local_flow.y = 0.0
	var apparent_speed: float = local_flow.length()
	if apparent_speed < min_effective_speed:
		var idle_sheet_limit: float = _calculate_sheet_limit_angle(Vector3.ZERO, controls)
		_update_luffing_state(boat, last_true_wind, idle_sheet_limit)
		_update_actual_boom_angle(idle_sheet_limit, _delta)
		_update_luffing_state(boat, last_true_wind, _actual_boom_angle)
		_update_luff_amount(_delta)
		var idle_boom_angle: float = _calculate_boom_angle(_actual_boom_angle, _luff_amount)
		_update_visuals(idle_boom_angle, controls, _luff_amount, _delta)
		_clear_debug()
		var empty_results: Array[ForceResult] = []
		return empty_results

	var flow_dir: Vector3 = local_flow / apparent_speed
	last_apparent_angle_degrees = rad_to_deg(AeroMath.signed_angle_xz(Vector3(0.0, 0.0, 1.0), flow_dir))
	var sheet_limit_angle: float = _calculate_sheet_limit_angle(flow_dir, controls)
	_update_luffing_state(boat, last_true_wind, sheet_limit_angle)
	_update_actual_boom_angle(sheet_limit_angle, _delta)
	_update_luffing_state(boat, last_true_wind, _actual_boom_angle)
	_update_luff_amount(_delta)
	var boom_angle: float = _calculate_boom_angle(_actual_boom_angle, _luff_amount)
	var chord_dir: Vector3 = Vector3(sin(boom_angle), 0.0, cos(boom_angle)).normalized()
	var aoa: float = AeroMath.signed_angle_xz(chord_dir, flow_dir)

	if _luff_amount >= 0.98:
		last_aoa_degrees = rad_to_deg(aoa)
		last_boom_angle_degrees = rad_to_deg(boom_angle)
		last_cl = 0.0
		last_cd = 0.0
		last_force = Vector3.ZERO
		_update_visuals(boom_angle, controls, _luff_amount, _delta)
		var luff_results: Array[ForceResult] = []
		return luff_results

	var drive_amount: float = 1.0 - _luff_amount
	var camber: float = get_camber(controls)
	var twist_degrees: float = get_twist_degrees(controls)
	var depower: float = 1.06 - controls.cunningham * 0.12 - controls.outhaul * 0.07 - maxf(twist_degrees - 12.0, 0.0) * 0.006
	depower = clampf(depower, 0.66, 1.16)

	var cl_max: float = 1.02 + camber * 2.55 - controls.cunningham * 0.12
	var stall_angle: float = deg_to_rad(13.0 + camber * 55.0 - controls.cunningham * 2.5)
	var cd_base: float = 0.035 + camber * 0.75 + maxf(twist_degrees - 10.0, 0.0) * 0.003
	var coeffs: Vector2 = AeroMath.lift_drag_coefficients(
		aoa,
		stall_angle,
		5.7,
		cl_max,
		cd_base,
		0.075,
		0.92
	)

	var q: float = 0.5 * air_density * apparent_speed * apparent_speed
	var effective_area: float = sail_area_m2 * depower
	var lift_dir: Vector3 = Vector3.UP.cross(flow_dir).normalized()
	var reaching_power_boost: float = _calculate_reaching_power_boost()
	var force_local: Vector3 = (lift_dir * coeffs.x + flow_dir * coeffs.y) * q * effective_area * drive_amount * reaching_power_boost
	force_local += _calculate_offwind_drive(flow_dir, boom_angle, q, effective_area, drive_amount)
	force_local *= sail_drive_efficiency
	force_local = AeroMath.clamp_vector(force_local, max_sail_force)

	last_aoa_degrees = rad_to_deg(aoa)
	last_boom_angle_degrees = rad_to_deg(boom_angle)
	last_cl = coeffs.x
	last_cd = coeffs.y
	last_force = boat.global_transform.basis * force_local

	_update_visuals(boom_angle, controls, _luff_amount, _delta)

	var application_point: Vector3 = _yaw_neutral_application_point(boat, center_of_effort)
	var results: Array[ForceResult] = []
	results.append(ForceResult.force_at(
		last_force,
		application_point,
		"mainsail",
		Color(1.0, 0.25, 0.1)
	))
	return results


func get_camber(controls: BoatControls) -> float:
	return lerpf(0.045, 0.145, 1.0 - controls.outhaul)


func get_draft_position(controls: BoatControls) -> float:
	return lerpf(0.48, 0.36, controls.cunningham)


func get_twist_degrees(controls: BoatControls) -> float:
	var leech_tension: float = clampf(controls.vang * 0.68 + controls.mainsheet * 0.32, 0.0, 1.0)
	return lerpf(26.0, 4.0, leech_tension)


func _calculate_sheet_limit_angle(flow_dir: Vector3, controls: BoatControls) -> float:
	_update_boom_side_from_flow(flow_dir, controls)
	var eased: float = deg_to_rad(max_boom_angle_degrees)
	var trimmed: float = deg_to_rad(min_boom_angle_degrees)
	return _last_boom_side * lerpf(eased, trimmed, controls.mainsheet)


func _update_boom_side_from_flow(flow_dir: Vector3, controls: BoatControls) -> void:
	if absf(flow_dir.x) <= 0.08:
		return

	var desired_side: float = signf(flow_dir.x)
	if desired_side == _last_boom_side:
		_set_boom_side(desired_side)
		return

	var running_downwind: bool = flow_dir.z < -0.55
	if not running_downwind:
		_set_boom_side(desired_side)
		return

	var delay_degrees: float = lerpf(gybe_delay_eased_degrees, gybe_delay_trimmed_degrees, controls.mainsheet)
	var lateral_threshold: float = sin(deg_to_rad(delay_degrees))
	if absf(flow_dir.x) >= lateral_threshold:
		_set_boom_side(desired_side)


func _update_actual_boom_angle(sheet_limit_angle: float, delta: float) -> void:
	var target_angle: float = _calculate_wind_limited_boom_angle(sheet_limit_angle)
	var swing_rate: float = boom_max_swing_degrees_per_second
	if _is_downwind_gybe_to(target_angle):
		swing_rate = gybe_boom_swing_degrees_per_second
	var max_step: float = deg_to_rad(swing_rate) * delta
	_actual_boom_angle = _move_angle_toward(_actual_boom_angle, target_angle, max_step)
	if _gybe_active and signf(_actual_boom_angle) == _gybe_target_side:
		var gybe_error: float = absf(absf(_actual_boom_angle) - _gybe_boom_magnitude)
		if gybe_error <= deg_to_rad(5.0):
			_gybe_active = false


func _calculate_wind_limited_boom_angle(sheet_limit_angle: float) -> float:
	if _gybe_active:
		return _gybe_target_side * _gybe_boom_magnitude

	var sheet_side: float = signf(sheet_limit_angle)
	if sheet_side == 0.0:
		sheet_side = _last_boom_side
	var sheet_amount: float = absf(sheet_limit_angle)
	if last_bow_to_wind_degrees >= downwind_boom_hold_degrees:
		return _limit_boom_to_stern_corner(sheet_side * sheet_amount)
	var wind_aligned_amount: float = sheet_amount
	if signf(_flap_base_angle) == sheet_side:
		wind_aligned_amount = clampf(absf(_flap_base_angle), 0.0, sheet_amount)
	return _limit_boom_to_stern_corner(sheet_side * minf(sheet_amount, wind_aligned_amount))


func _calculate_boom_angle(powered_angle: float, luff_amount: float) -> float:
	if _gybe_active:
		return powered_angle

	var flap_angle_degrees: float = sin(_flap_time * flap_speed) * 17.0
	flap_angle_degrees += sin(_flap_time * flap_speed * 2.13) * 6.0
	var flap_angle: float = _flap_base_angle + deg_to_rad(flap_angle_degrees)
	return _limit_boom_to_stern_corner(lerp_angle(powered_angle, flap_angle, luff_amount))


func _set_boom_side(side: float) -> void:
	var new_side: float = 1.0
	if side < 0.0:
		new_side = -1.0
	if new_side != _last_boom_side:
		tack_just_changed = true
		if last_bow_to_wind_degrees > luff_max_bow_to_wind_degrees:
			_start_downwind_gybe(new_side)
	_last_boom_side = new_side
	required_crew_side = -1
	if _last_boom_side < 0.0:
		required_crew_side = 1


func _update_luffing_state(boat, wind_velocity: Vector3, sail_angle: float) -> void:
	var wind_from: Vector3 = -AeroMath.safe_normalized(AeroMath.xz(wind_velocity))
	var bow_dir: Vector3 = -boat.global_transform.basis.z
	bow_dir = AeroMath.safe_normalized(AeroMath.xz(bow_dir))
	if wind_from == Vector3.ZERO or bow_dir == Vector3.ZERO:
		last_bow_to_wind_degrees = 180.0
		last_sail_to_wind_degrees = 90.0
		is_luffing = false
		return

	var angle_to_wind: float = absf(rad_to_deg(AeroMath.signed_angle_xz(bow_dir, wind_from)))
	last_bow_to_wind_degrees = angle_to_wind

	var local_wind_from: Vector3 = boat.global_transform.basis.inverse() * wind_from
	local_wind_from.y = 0.0
	local_wind_from = AeroMath.safe_normalized(local_wind_from)
	var wind_angle: float = atan2(local_wind_from.x, local_wind_from.z)
	var reversed_wind_angle: float = wrapf(wind_angle + PI, -PI, PI)
	if _angle_abs_difference(sail_angle, reversed_wind_angle) < _angle_abs_difference(sail_angle, wind_angle):
		_flap_base_angle = reversed_wind_angle
	else:
		_flap_base_angle = wind_angle

	var sail_line: Vector3 = Vector3(sin(sail_angle), 0.0, cos(sail_angle)).normalized()
	var sail_angle_to_wind: float = absf(rad_to_deg(AeroMath.signed_angle_xz(sail_line, local_wind_from)))
	if sail_angle_to_wind > 90.0:
		sail_angle_to_wind = 180.0 - sail_angle_to_wind
	last_sail_to_wind_degrees = sail_angle_to_wind
	var can_luff_on_heading: bool = angle_to_wind <= luff_max_bow_to_wind_degrees
	is_luffing = can_luff_on_heading and sail_angle_to_wind <= sail_luff_alignment_degrees


func _update_luff_amount(delta: float) -> void:
	if last_bow_to_wind_degrees > luff_max_bow_to_wind_degrees:
		_luff_amount = 0.0
		return
	var target_luff_amount: float = 1.0 if is_luffing else 0.0
	var luff_rate: float = luff_enter_rate if is_luffing else luff_exit_rate
	_luff_amount = move_toward(_luff_amount, target_luff_amount, luff_rate * delta)


func _angle_abs_difference(a: float, b: float) -> float:
	return absf(atan2(sin(b - a), cos(b - a)))


func _move_angle_toward(current: float, target: float, max_step: float) -> float:
	var difference: float = atan2(sin(target - current), cos(target - current))
	if absf(difference) <= max_step:
		return target
	return current + signf(difference) * max_step


func _is_downwind_gybe_to(target_angle: float) -> bool:
	if last_bow_to_wind_degrees <= luff_max_bow_to_wind_degrees:
		return false
	if absf(_actual_boom_angle) < deg_to_rad(min_boom_angle_degrees):
		return false
	return signf(_actual_boom_angle) != signf(target_angle)


func _start_downwind_gybe(new_side: float) -> void:
	_gybe_active = true
	_gybe_target_side = new_side
	var current_magnitude: float = maxf(absf(_actual_boom_angle), absf(_visual_boom_angle))
	_gybe_boom_magnitude = clampf(maxf(current_magnitude, deg_to_rad(58.0)), deg_to_rad(24.0), deg_to_rad(max_boom_angle_degrees))


func _limit_boom_to_stern_corner(angle: float) -> float:
	var side: float = _last_boom_side
	if side == 0.0:
		side = signf(angle)
	var min_angle: float = deg_to_rad(min_boom_angle_degrees)
	var max_angle: float = deg_to_rad(max_boom_angle_degrees)
	return side * clampf(absf(angle), min_angle, max_angle)


func _calculate_reaching_power_boost() -> float:
	var close_reach_boost: float = 1.0 + 0.12 * smoothstep(38.0, 62.0, last_bow_to_wind_degrees) * (1.0 - smoothstep(82.0, 102.0, last_bow_to_wind_degrees))
	var beam_reach_boost: float = 1.0 + 0.1 * smoothstep(70.0, 92.0, last_bow_to_wind_degrees) * (1.0 - smoothstep(118.0, 142.0, last_bow_to_wind_degrees))
	return close_reach_boost * beam_reach_boost


func _calculate_offwind_drive(
	flow_dir: Vector3,
	boom_angle: float,
	q: float,
	effective_area: float,
	drive_amount: float
) -> Vector3:
	var reach_factor: float = smoothstep(82.0, 142.0, last_bow_to_wind_degrees)
	var forward_flow_factor: float = clampf(-flow_dir.z, 0.0, 1.0)
	var open_fraction: float = clampf(absf(boom_angle) / deg_to_rad(max_boom_angle_degrees), 0.0, 1.0)
	var open_factor: float = smoothstep(0.22, 0.92, open_fraction)
	var run_boost: float = 1.0 + 0.18 * smoothstep(145.0, 178.0, last_bow_to_wind_degrees)
	var drive_coeff: float = reach_factor * forward_flow_factor * open_factor * offwind_projected_drive * run_boost
	return flow_dir * q * effective_area * drive_amount * drive_coeff


func _get_center_of_effort(boat) -> Vector3:
	if center_of_effort_path != NodePath(""):
		var node: Node3D = get_node_or_null(center_of_effort_path) as Node3D
		if node != null:
			return node.global_position

	var fallback: Node3D = boat.get_node_or_null("ControlPoints/SailForcePoint") as Node3D
	if fallback != null:
		return fallback.global_position
	return global_position + boat.global_transform.basis * Vector3(0.0, 2.2, 0.25)


func _yaw_neutral_application_point(boat, source_point: Vector3) -> Vector3:
	var local_offset: Vector3 = boat.global_transform.basis.inverse() * (source_point - boat.global_position)
	var center_of_mass_global: Vector3 = boat.global_position + boat.global_transform.basis * boat.center_of_mass
	var height_above_center_of_mass: float = local_offset.y - boat.center_of_mass.y
	return center_of_mass_global + Vector3.UP * height_above_center_of_mass


func _update_visuals(boom_angle: float, controls: BoatControls, luff_amount: float, delta: float) -> void:
	var visual_rate: float = boom_visual_rate
	if last_bow_to_wind_degrees > luff_max_bow_to_wind_degrees and signf(_visual_boom_angle) != signf(boom_angle):
		visual_rate = gybe_visual_rate
	_visual_boom_angle = lerp_angle(_visual_boom_angle, boom_angle, clampf(delta * visual_rate, 0.0, 1.0))

	var boom_pivot: Node3D = get_node_or_null("BoomPivot") as Node3D
	if boom_pivot != null:
		boom_pivot.rotation.y = _visual_boom_angle

	var sail_visual: SailVisual = get_node_or_null("SailVisual") as SailVisual
	if sail_visual != null:
		var twist_degrees: float = get_twist_degrees(controls)
		var camber: float = get_camber(controls)
		var luff_twist: float = 34.0 + sin(_flap_time * flap_speed * 1.4) * 7.0
		var luff_camber: float = 0.025 + sin(_flap_time * flap_speed * 1.9) * 0.01
		twist_degrees = lerpf(twist_degrees, luff_twist, luff_amount)
		camber = lerpf(camber, luff_camber, luff_amount)
		sail_visual.update_shape(_visual_boom_angle, twist_degrees, camber)


func _clear_debug() -> void:
	last_apparent_angle_degrees = 0.0
	last_aoa_degrees = 0.0
	last_cl = 0.0
	last_cd = 0.0
	last_force = Vector3.ZERO
