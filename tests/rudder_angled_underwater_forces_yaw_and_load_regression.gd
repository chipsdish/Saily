extends SceneTree

const WaterSystemScript := preload("res://scripts/environment/WaterSystem.gd")
const ILCABoatScript := preload("res://scripts/boat/ILCABoat.gd")
const BoatControlsScript := preload("res://scripts/boat/BoatControls.gd")
const HydroHullScript := preload("res://scripts/boat/HydroHull.gd")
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

	var boat := ILCABoatScript.new() as ILCABoat
	boat.name = "TestBoat"
	var heeled_basis := Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(18.0))
	boat.global_transform = Transform3D(heeled_basis, Vector3(0.0, 0.38, 0.0))
	boat.linear_velocity = heeled_basis * Vector3(-0.7, 0.0, -3.2)
	boat.angular_velocity = Vector3.ZERO
	root.add_child(boat)

	var controls := BoatControlsScript.new() as BoatControls
	controls.name = "BoatControls"
	controls.rudder = 0.35
	controls.rudder_target = 0.35
	controls.rudder_load = 0.0
	boat.add_child(controls)

	var points := Node3D.new()
	points.name = "ControlPoints"
	boat.add_child(points)
	_add_marker(points, "HullDragPoint", Vector3(0.0, -0.16, 0.12))
	_add_marker(points, "CenterOfBuoyancy", Vector3(0.0, -0.24, 0.1))
	_add_marker(points, "DaggerboardForcePoint", Vector3(0.0, -0.48, ILCADimensionsScript.DAGGERBOARD_Z_M))
	_add_marker(points, "RudderForcePoint", Vector3(0.0, ILCADimensionsScript.RUDDER_ROOT_Y_M, ILCADimensionsScript.RUDDER_Z_M))

	var hydro := HydroHullScript.new() as HydroHull
	hydro.name = "HydroHull"
	boat.add_child(hydro)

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
	var hydro_results: Array[ForceResult] = hydro.calculate_forces(boat, water, delta)
	var board_results: Array[ForceResult] = daggerboard.calculate_forces(boat, water, delta)
	var rudder_results: Array[ForceResult] = rudder.calculate_forces(boat, water, controls, delta)
	var results: Array[ForceResult] = []
	results.append_array(hydro_results)
	results.append_array(board_results)
	results.append_array(rudder_results)

	var non_rudder_yaw := _sum_yaw_torque(boat, hydro_results) + _sum_yaw_torque(boat, board_results)
	if absf(non_rudder_yaw) > 0.5:
		push_error("Non-rudder underwater forces should not yaw while rudder is turned: %.3f Nm" % non_rudder_yaw)
		quit(1)
		return

	var rudder_yaw := _sum_yaw_torque(boat, rudder_results)
	if absf(rudder_yaw) < 30.0:
		push_error("Turned rudder should carry yaw torque, got %.3f Nm" % rudder_yaw)
		quit(1)
		return

	if controls.rudder_load <= 0.1:
		push_error("Turned rudder should feel loaded, got %.3f" % controls.rudder_load)
		quit(1)
		return

	var total_force := _sum_force(results)
	if total_force.dot(boat.linear_velocity) >= -0.5:
		push_error("Underwater forces with turned rudder should slow the boat, got force %s velocity %s" % [
			total_force,
			boat.linear_velocity
		])
		quit(1)
		return

	print("PASS turned rudder carries yaw and load while underwater forces slow the boat")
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


func _sum_force(results: Array[ForceResult]) -> Vector3:
	var force := Vector3.ZERO
	for result in results:
		force += result.force
	return force
