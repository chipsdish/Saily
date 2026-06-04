extends SceneTree

const WaterSystemScript := preload("res://scripts/environment/WaterSystem.gd")
const WindSystemScript := preload("res://scripts/environment/WindSystem.gd")
const ILCABoatScript := preload("res://scripts/boat/ILCABoat.gd")
const BoatControlsScript := preload("res://scripts/boat/BoatControls.gd")
const HydroHullScript := preload("res://scripts/boat/HydroHull.gd")
const SailRigScript := preload("res://scripts/boat/SailRig.gd")
const DaggerboardScript := preload("res://scripts/boat/Daggerboard.gd")
const RudderScript := preload("res://scripts/boat/Rudder.gd")
const CrewWeightScript := preload("res://scripts/boat/CrewWeight.gd")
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
	var windward_heeled_basis := Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(-22.0))
	boat.global_transform = Transform3D(windward_heeled_basis, Vector3(0.0, 0.4, 0.0))
	boat.linear_velocity = windward_heeled_basis * Vector3(-0.85, 0.0, -3.4)
	boat.angular_velocity = Vector3.ZERO

	var controls := BoatControlsScript.new() as BoatControls
	controls.name = "BoatControls"
	controls.rudder = 0.0
	controls.rudder_target = 0.0
	controls.mainsheet = 0.48
	controls.crew_side = 1
	controls.rudder_control_side = 1
	controls.pending_rudder_control_side = 1
	controls.hike_amount = controls.seated_hike_amount
	controls.hike = controls.seated_hike_amount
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

	var crew_weight := CrewWeightScript.new() as CrewWeight
	crew_weight.name = "CrewWeight"
	boat.add_child(crew_weight)

	root.add_child(boat)
	await process_frame

	boat._update_dynamic_center_of_mass()

	var delta := 1.0 / 60.0
	for _frame in range(120):
		sail.calculate_forces(boat, wind, delta, controls)

	var hydro_results: Array[ForceResult] = hydro.calculate_forces(boat, water, delta)
	var sail_results: Array[ForceResult] = sail.calculate_forces(boat, wind, delta, controls)
	var board_results: Array[ForceResult] = daggerboard.calculate_forces(boat, water, delta)
	var rudder_results: Array[ForceResult] = rudder.calculate_forces(boat, water, controls, delta)
	var results: Array[ForceResult] = []
	results.append_array(hydro_results)
	results.append_array(sail_results)
	results.append_array(board_results)
	results.append_array(rudder_results)

	var yaw_torque := _sum_yaw_torque_about_body_center_of_mass(boat, results)
	if absf(yaw_torque) > 0.5:
		push_error("Windward heel with neutral rudder generated yaw torque about COM: %.3f Nm, hull %.3f, sail %.3f, board %.3f, rudder %.3f, COM %s" % [
			yaw_torque,
			_sum_yaw_torque_about_body_center_of_mass(boat, hydro_results),
			_sum_yaw_torque_about_body_center_of_mass(boat, sail_results),
			_sum_yaw_torque_about_body_center_of_mass(boat, board_results),
			_sum_yaw_torque_about_body_center_of_mass(boat, rudder_results),
			boat.center_of_mass
		])
		quit(1)
		return

	print("PASS windward heel with neutral rudder creates no yaw around dynamic center of mass")
	quit(0)


func _add_marker(parent: Node, marker_name: String, local_position: Vector3) -> void:
	var marker := Node3D.new()
	marker.name = marker_name
	marker.position = local_position
	parent.add_child(marker)


func _sum_yaw_torque_about_body_center_of_mass(boat: ILCABoat, results: Array[ForceResult]) -> float:
	var yaw_torque := 0.0
	var center_of_mass_global: Vector3 = boat.global_position + boat.global_transform.basis * boat.center_of_mass
	for result in results:
		yaw_torque += result.torque.y
		if result.force.length_squared() > 0.0001:
			var offset: Vector3 = result.application_point - center_of_mass_global
			yaw_torque += offset.cross(result.force).y
	return yaw_torque
