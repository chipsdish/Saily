extends SceneTree

const WaterSystemScript := preload("res://scripts/environment/WaterSystem.gd")
const ILCABoatScript := preload("res://scripts/boat/ILCABoat.gd")
const HydroHullScript := preload("res://scripts/boat/HydroHull.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var water := WaterSystemScript.new() as WaterSystem
	water.wave_height = 0.0
	water.water_level = 0.0
	root.add_child(water)

	var boat := ILCABoatScript.new() as ILCABoat
	boat.name = "TestBoat"
	var test_basis := Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(20.0))
	boat.global_transform = Transform3D(test_basis, Vector3(0.0, 0.34, 0.0))
	boat.linear_velocity = test_basis * Vector3(0.0, 0.0, -4.0)
	boat.angular_velocity = Vector3.ZERO
	root.add_child(boat)

	var points := Node3D.new()
	points.name = "ControlPoints"
	boat.add_child(points)
	_add_marker(points, "HullDragPoint", Vector3(0.0, -0.16, 0.12))
	_add_marker(points, "CenterOfBuoyancy", Vector3(0.0, -0.24, 0.1))

	var hydro := HydroHullScript.new() as HydroHull
	hydro.name = "HydroHull"
	boat.add_child(hydro)

	var yaw_torque := _sum_yaw_torque(boat, hydro.calculate_forces(boat, water, 1.0 / 60.0))
	if absf(yaw_torque) > 0.5:
		push_error("Neutral rudder heeled hull generated yaw torque: %.3f Nm" % yaw_torque)
		quit(1)
		return

	print("PASS neutral rudder heeled hull does not generate yaw torque")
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
