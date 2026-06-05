class_name HydroHull
extends Node

const ForceResultScript := preload("res://scripts/util/ForceResult.gd")
const AeroMathScript := preload("res://scripts/util/AeroMath.gd")

@export var displacement_mass_kg := 145.0
@export var rest_draft_m := 0.26
@export var freeboard_m := 0.4
@export var buoyancy_stiffness := 13200.0
@export var buoyancy_damping := 2300.0
@export var forward_drag_coefficient := 5.5
@export var side_drag_coefficient := 150.0
@export var vertical_drag_coefficient := 850.0
@export var roll_righting_stiffness := 3100.0
@export var pitch_righting_stiffness := 3400.0
@export var roll_damping := 1550.0
@export var pitch_damping := 1900.0
@export var yaw_damping := 170.0
@export var max_hull_force := 16500.0
@export var max_hull_torque := 19000.0


func calculate_forces(boat, water: WaterSystem, _delta: float) -> Array[ForceResult]:
	var results: Array[ForceResult] = []
	var water_height: float = water.get_water_height(boat.global_position)
	var depth: float = water_height - boat.global_position.y + rest_draft_m + freeboard_m
	var immersion: float = clampf(depth / maxf(rest_draft_m, 0.001), 0.0, 1.75)

	if immersion > 0.0:
		var buoyancy: float = displacement_mass_kg * 9.81 * immersion
		buoyancy += (depth - rest_draft_m) * buoyancy_stiffness
		buoyancy -= boat.linear_velocity.y * buoyancy_damping
		buoyancy = maxf(0.0, buoyancy)

		var buoyancy_point: Vector3 = boat.global_position
		var cb_node: Node3D = boat.get_node_or_null("ControlPoints/CenterOfBuoyancy") as Node3D
		if cb_node != null:
			buoyancy_point = cb_node.global_position

		results.append(ForceResult.force_at(
			AeroMath.clamp_vector(Vector3.UP * buoyancy, max_hull_force),
			buoyancy_point,
			"buoyancy",
			Color(0.2, 0.75, 1.0)
		))

		var water_velocity: Vector3 = water.get_water_velocity(boat.global_position)
		var relative_velocity: Vector3 = boat.linear_velocity - water_velocity
		var local_velocity: Vector3 = boat.global_transform.basis.inverse() * relative_velocity
		var heel_factor: float = 1.0 + absf(boat.get_heel_angle_rad()) * 1.25
		var rudder_drag_factor: float = 1.0
		if boat.controls != null:
			rudder_drag_factor += boat.controls.rudder_load * 0.75
		var drag_local: Vector3 = Vector3(
			-local_velocity.x * absf(local_velocity.x) * side_drag_coefficient,
			-local_velocity.y * absf(local_velocity.y) * vertical_drag_coefficient,
			-local_velocity.z * absf(local_velocity.z) * forward_drag_coefficient * heel_factor * rudder_drag_factor
		) * immersion

		var drag_point: Vector3 = boat.global_position
		var drag_node: Node3D = boat.get_node_or_null("ControlPoints/HullDragPoint") as Node3D
		if drag_node != null:
			drag_point = _yaw_neutral_water_drag_point(boat, drag_node.global_position)

		results.append(ForceResult.force_at(
			AeroMath.clamp_vector(boat.global_transform.basis * drag_local, max_hull_force),
			drag_point,
			"hull drag",
			Color(0.05, 0.45, 1.0)
		))

		var local_angular: Vector3 = boat.global_transform.basis.inverse() * boat.angular_velocity
		var roll_angle: float = boat.get_heel_angle_rad()
		var pitch_angle: float = boat.get_pitch_angle_rad()
		var righting_torque: Vector3 = -boat.global_transform.basis.z * roll_angle * roll_righting_stiffness * immersion
		righting_torque -= boat.global_transform.basis.x * pitch_angle * pitch_righting_stiffness * immersion
		righting_torque -= boat.global_transform.basis.z * local_angular.z * roll_damping * immersion
		righting_torque -= boat.global_transform.basis.x * local_angular.x * pitch_damping * immersion
		righting_torque = _without_world_yaw(righting_torque)
		var yaw_torque: Vector3 = -Vector3.UP * boat.angular_velocity.y * yaw_damping * immersion
		var torque: Vector3 = righting_torque + yaw_torque

		results.append(ForceResult.pure_torque(
			AeroMath.clamp_vector(torque, max_hull_torque),
			boat.global_position,
			"hull righting",
			Color(0.35, 0.95, 1.0)
		))

	return results


func _yaw_neutral_water_drag_point(boat, source_point: Vector3) -> Vector3:
	var local_offset: Vector3 = boat.global_transform.basis.inverse() * (source_point - boat.global_position)
	var center_of_mass_global: Vector3 = boat.global_position + boat.global_transform.basis * boat.center_of_mass
	var height_above_center_of_mass: float = local_offset.y - boat.center_of_mass.y
	return center_of_mass_global + Vector3.UP * height_above_center_of_mass


func _without_world_yaw(torque: Vector3) -> Vector3:
	return torque - Vector3.UP * torque.dot(Vector3.UP)
