extends SceneTree

const WaterSystemScript := preload("res://scripts/environment/WaterSystem.gd")
const WindSystemScript := preload("res://scripts/environment/WindSystem.gd")
const ILCABoatScript := preload("res://scripts/boat/ILCABoat.gd")
const BoatControlsScript := preload("res://scripts/boat/BoatControls.gd")
const HydroHullScript := preload("res://scripts/boat/HydroHull.gd")
const SailRigScript := preload("res://scripts/boat/SailRig.gd")
const DaggerboardScript := preload("res://scripts/boat/Daggerboard.gd")
const RudderScript := preload("res://scripts/boat/Rudder.gd")
const ILCADimensionsScript := preload("res://scripts/boat/ILCADimensions.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var water := WaterSystemScript.new() as WaterSystem
	water.wave_height = 0.0
	water.water_level = 0.0
	water.current_velocity = Vector3.ZERO
	root.add_child(water)

	var wind := WindSystemScript.new() as WindSystem
	wind.base_wind_speed_mps = 7.0
	wind.wind_to_degrees = -90.0
	wind.gust_fraction = 0.0
	wind.turbulence_mps = 0.0
	wind.direction_shift_degrees = 0.0
	wind.vertical_gradient_per_meter = 0.0
	root.add_child(wind)

	var boat := ILCABoatScript.new() as ILCABoat
	boat.name = "TestBoat"
	boat.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.4, 0.0))
	boat.linear_velocity = Vector3(-0.8, 0.0, -3.2)
	boat.angular_velocity = Vector3.ZERO
	root.add_child(boat)

	var controls := BoatControlsScript.new() as BoatControls
	controls.name = "BoatControls"
	controls.rudder = 0.0
	controls.rudder_target = 0.0
	controls.mainsheet = 0.48
	controls.hike = 0.0
	controls.hike_amount = controls.center_hike_amount
	controls.crew_fore_aft = ILCADimensionsScript.CREW_FORE_AFT_CENTER_M
	boat.add_child(controls)

	var points := Node3D.new()
	points.name = "ControlPoints"
	boat.add_child(points)
	_add_marker(points, "SailForcePoint", Vector3(0.0, 2.56, ILCADimensionsScript.SAIL_FORCE_Z_M))
	_add_marker(points, "HullDragPoint", Vector3(0.0, -0.16, 0.12))
	_add_marker(points, "CenterOfBuoyancy", Vector3(0.0, -0.24, 0.1))
	_add_marker(points, "DaggerboardForcePoint", Vector3(0.0, -0.48, ILCADimensionsScript.DAGGERBOARD_Z_M))
	_add_marker(points, "RudderForcePoint", Vector3(0.0, ILCADimensionsScript.RUDDER_ROOT_Y_M, ILCADimensionsScript.RUDDER_Z_M))

	var hydro := HydroHullScript.new() as HydroHull
	hydro.name = "HydroHull"
	boat.add_child(hydro)

	var sail := SailRigScript.new() as SailRig
	sail.name = "SailRig"
	sail.position = Vector3(0.0, 0.28, ILCADimensionsScript.MAST_Z_M)
	boat.add_child(sail)

	var daggerboard := DaggerboardScript.new() as Daggerboard
	daggerboard.name = "Daggerboard"
	daggerboard.position = Vector3(0.0, -0.48, ILCADimensionsScript.DAGGERBOARD_Z_M)
	boat.add_child(daggerboard)

	var rudder := RudderScript.new() as Rudder
	rudder.name = "Rudder"
	rudder.position = Vector3(0.0, ILCADimensionsScript.RUDDER_ROOT_Y_M, ILCADimensionsScript.RUDDER_Z_M)
	boat.add_child(rudder)

	await process_frame

	var delta := 1.0 / 60.0
	for _frame in range(120):
		sail.calculate_forces(boat, wind, delta, controls)

	var hydro_results: Array[ForceResult] = hydro.calculate_forces(boat, water, delta)
	var sail_results: Array[ForceResult] = sail.calculate_forces(boat, wind, delta, controls)
	var daggerboard_results: Array[ForceResult] = daggerboard.calculate_forces(boat, water, delta)
	var rudder_results: Array[ForceResult] = rudder.calculate_forces(boat, water, controls, delta)
	var results: Array[ForceResult] = []
	results.append_array(hydro_results)
	results.append_array(sail_results)
	results.append_array(daggerboard_results)
	results.append_array(rudder_results)

	var yaw_torque := _sum_yaw_torque(boat, results)
	var downwind_turn_sign := _downwind_turn_sign(boat, wind)
	var lee_helm_torque := yaw_torque * downwind_turn_sign
	if lee_helm_torque > 0.5:
		push_error("Flat boat with neutral rudder turns downwind: yaw %.3f Nm, lee %.3f Nm, hull %.3f, sail %.3f, board %.3f, rudder %.3f" % [
			yaw_torque,
			lee_helm_torque,
			_sum_yaw_torque(boat, hydro_results),
			_sum_yaw_torque(boat, sail_results),
			_sum_yaw_torque(boat, daggerboard_results),
			_sum_yaw_torque(boat, rudder_results)
		])
		quit(1)
		return

	print("PASS flat boat with neutral rudder does not turn downwind")
	quit(0)


func _add_marker(parent: Node, marker_name: String, local_position: Vector3) -> void:
	var marker := Node3D.new()
	marker.name = marker_name
	marker.position = local_position
	parent.add_child(marker)


func _sum_yaw_torque(boat: ILCABoat, results: Array[ForceResult]) -> float:
	var yaw_torque := 0.0
	var center_of_mass_global: Vector3 = boat.global_position + boat.global_transform.basis * boat.center_of_mass
	for result in results:
		yaw_torque += result.torque.y
		if result.force.length_squared() > 0.0001:
			var offset: Vector3 = result.application_point - center_of_mass_global
			yaw_torque += offset.cross(result.force).y
	return yaw_torque


func _downwind_turn_sign(boat: ILCABoat, wind: WindSystem) -> float:
	var bow_dir: Vector3 = -boat.global_transform.basis.z
	var wind_to: Vector3 = wind.get_base_wind_velocity().normalized()
	var signed_angle := AeroMath.signed_angle_xz(bow_dir, wind_to)
	if absf(signed_angle) < 0.0001:
		return 0.0
	return signf(signed_angle)
