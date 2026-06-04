class_name Foil
extends Node3D

@export var area_m2 := 0.28
@export var cl_slope := 5.2
@export var cl_max := 0.95
@export var stall_angle_degrees := 13.0
@export var cd_base := 0.015
@export var cd_induced := 0.06
@export var cd_stall := 0.65
@export var max_force := 4200.0
@export var min_effective_speed := 0.35

var last_aoa_degrees := 0.0
var last_speed_mps := 0.0
var last_cl := 0.0
var last_cd := 0.0
var last_force := Vector3.ZERO


func calculate_foil_force(
	boat,
	water: WaterSystem,
	control_angle_rad: float,
	debug_name: String,
	debug_color: Color
) -> ForceResult:
	var point: Vector3 = global_position
	var point_velocity: Vector3 = boat.get_point_velocity(point)
	var water_flow: Vector3 = water.get_water_velocity(point) - point_velocity
	var local_flow: Vector3 = boat.global_transform.basis.inverse() * water_flow
	local_flow.y = 0.0

	var speed: float = local_flow.length()
	last_speed_mps = speed
	if speed < min_effective_speed:
		last_aoa_degrees = 0.0
		last_cl = 0.0
		last_cd = 0.0
		last_force = Vector3.ZERO
		return ForceResult.force_at(Vector3.ZERO, point, debug_name, debug_color)

	var flow_dir: Vector3 = local_flow / speed
	var chord_dir: Vector3 = Vector3(sin(control_angle_rad), 0.0, cos(control_angle_rad)).normalized()
	if local_flow.z < 0.0:
		chord_dir = -chord_dir
	var aoa: float = AeroMath.signed_angle_xz(chord_dir, flow_dir)
	var coeffs: Vector2 = AeroMath.lift_drag_coefficients(
		aoa,
		deg_to_rad(stall_angle_degrees),
		cl_slope,
		cl_max,
		cd_base,
		cd_induced,
		cd_stall
	)

	var q: float = 0.5 * water.water_density * speed * speed
	var lift_dir: Vector3 = Vector3.UP.cross(flow_dir).normalized()
	var force_local: Vector3 = (lift_dir * coeffs.x + flow_dir * coeffs.y) * q * area_m2
	force_local = AeroMath.clamp_vector(force_local, max_force)

	last_aoa_degrees = rad_to_deg(aoa)
	last_cl = coeffs.x
	last_cd = coeffs.y
	last_force = boat.global_transform.basis * force_local

	return ForceResult.force_at(last_force, point, debug_name, debug_color)
