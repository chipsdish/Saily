extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const ILCABoatScript := preload("res://scripts/boat/ILCABoat.gd")
const BoatControlsScript := preload("res://scripts/boat/BoatControls.gd")
const WindSystemScript := preload("res://scripts/environment/WindSystem.gd")
const WaterSystemScript := preload("res://scripts/environment/WaterSystem.gd")
const ILCADimensionsScript := preload("res://scripts/boat/ILCADimensions.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var main := MainScene.instantiate()
	root.add_child(main)
	await process_frame
	await physics_frame

	var boat := main.get_node("Boat_ILCA") as ILCABoat
	var controls := boat.get_node("BoatControls") as BoatControls
	var wind := main.get_node("WindSystem") as WindSystem
	var water := main.get_node("WaterSystem") as WaterSystem

	_make_conditions_deterministic(wind, water)
	_place_boat_on_starboard_beam_reach(boat, controls, water)

	for _settle_frame in range(30):
		await physics_frame

	boat.angular_velocity = Vector3.ZERO
	controls.rudder = 0.0
	controls.rudder_target = 0.0
	controls.hike_amount = controls.center_hike_amount
	controls.hike = float(controls.crew_side) * controls.center_hike_amount
	await physics_frame

	var initial_bow := _bow_direction_xz(boat)
	var max_heading_change_degrees := 0.0
	var max_yaw_speed_degrees := 0.0
	var max_force_yaw_torque := 0.0
	var max_force_yaw_breakdown := ""

	for _hike_frame in range(120):
		controls.hike_amount = controls.seated_hike_amount
		controls.rudder = 0.0
		controls.rudder_target = 0.0
		await physics_frame
		var heading_change_degrees: float = absf(rad_to_deg(AeroMath.signed_angle_xz(initial_bow, _bow_direction_xz(boat))))
		max_heading_change_degrees = maxf(max_heading_change_degrees, heading_change_degrees)
		max_yaw_speed_degrees = maxf(max_yaw_speed_degrees, absf(rad_to_deg(boat.angular_velocity.y)))
		var force_yaw_torque: float = absf(_sum_yaw_torque_about_body_center_of_mass(boat, boat.debug_forces))
		if force_yaw_torque > max_force_yaw_torque:
			max_force_yaw_torque = force_yaw_torque
			max_force_yaw_breakdown = _yaw_torque_breakdown(boat, boat.debug_forces)

	if max_heading_change_degrees > 4.0 or max_yaw_speed_degrees > 18.0:
		push_error("Hiking out with neutral rudder caused sudden yaw: heading %.2f deg, yaw speed %.2f deg/s, force yaw %.2f Nm, breakdown %s, COM %s, hike %.2f" % [
			max_heading_change_degrees,
			max_yaw_speed_degrees,
			max_force_yaw_torque,
			max_force_yaw_breakdown,
			boat.center_of_mass,
			controls.hike
		])
		quit(1)
		return

	print("PASS hiking out with neutral rudder does not cause sudden yaw: heading %.2f deg, yaw speed %.2f deg/s" % [
		max_heading_change_degrees,
		max_yaw_speed_degrees
	])
	quit(0)


func _make_conditions_deterministic(wind: WindSystem, water: WaterSystem) -> void:
	wind.base_wind_speed_mps = 7.0
	wind.wind_to_degrees = -90.0
	wind.gust_fraction = 0.0
	wind.turbulence_mps = 0.0
	wind.direction_shift_degrees = 0.0
	wind.vertical_gradient_per_meter = 0.0
	wind.current_shift_degrees = 0.0
	water.wave_height = 0.0
	water.water_level = 0.0
	water.current_velocity = Vector3.ZERO


func _place_boat_on_starboard_beam_reach(boat: ILCABoat, controls: BoatControls, water: WaterSystem) -> void:
	var leeward_heeled_basis := Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(18.0))
	boat.global_transform = Transform3D(leeward_heeled_basis, Vector3(0.0, water.water_level + 0.4, 0.0))
	boat.linear_velocity = leeward_heeled_basis * Vector3(-0.35, 0.0, -3.4)
	boat.angular_velocity = Vector3.ZERO
	boat.center_of_mass = boat.center_of_mass_local
	boat.last_dynamic_center_of_mass = boat.center_of_mass_local
	controls.crew_side = 1
	controls.rudder_control_side = 1
	controls.pending_rudder_control_side = 1
	controls.rudder = 0.0
	controls.rudder_target = 0.0
	controls.mainsheet = 0.48
	controls.hike_amount = controls.center_hike_amount
	controls.hike = float(controls.crew_side) * controls.center_hike_amount
	controls.crew_fore_aft = ILCADimensionsScript.CREW_FORE_AFT_CENTER_M


func _bow_direction_xz(boat: ILCABoat) -> Vector3:
	return AeroMath.safe_normalized(AeroMath.xz(-boat.global_transform.basis.z))


func _sum_yaw_torque_about_body_center_of_mass(boat: ILCABoat, results: Array[ForceResult]) -> float:
	var yaw_torque := 0.0
	var center_of_mass_global: Vector3 = boat.global_position + boat.global_transform.basis * boat.center_of_mass
	for result in results:
		yaw_torque += result.torque.y
		if result.force.length_squared() > 0.0001:
			var offset: Vector3 = result.application_point - center_of_mass_global
			yaw_torque += offset.cross(result.force).y
	return yaw_torque


func _yaw_torque_breakdown(boat: ILCABoat, results: Array[ForceResult]) -> String:
	var parts: Array[String] = []
	var center_of_mass_global: Vector3 = boat.global_position + boat.global_transform.basis * boat.center_of_mass
	for result in results:
		var yaw_torque: float = result.torque.y
		if result.force.length_squared() > 0.0001:
			var offset: Vector3 = result.application_point - center_of_mass_global
			yaw_torque += offset.cross(result.force).y
		if absf(yaw_torque) > 0.1:
			parts.append("%s %.2f" % [result.debug_name, yaw_torque])
	return ", ".join(parts)
