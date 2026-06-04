class_name Daggerboard
extends "res://scripts/boat/Foil.gd"


func _ready() -> void:
	area_m2 = 0.34
	cl_max = 1.05
	stall_angle_degrees = 12.0
	cd_base = 0.012
	cd_induced = 0.045
	max_force = 5600.0


func calculate_forces(boat, water: WaterSystem, _delta: float) -> Array[ForceResult]:
	var results: Array[ForceResult] = []
	var foil_result: ForceResult = calculate_foil_force(
		boat,
		water,
		0.0,
		"daggerboard",
		Color(0.15, 1.0, 0.45)
	)
	foil_result.application_point = _yaw_neutral_application_point(boat)
	results.append(foil_result)
	return results


func _yaw_neutral_application_point(boat) -> Vector3:
	var local_offset: Vector3 = boat.global_transform.basis.inverse() * (global_position - boat.global_position)
	var center_of_mass_global: Vector3 = boat.global_position + boat.global_transform.basis * boat.center_of_mass
	var height_above_center_of_mass: float = local_offset.y - boat.center_of_mass.y
	return center_of_mass_global + Vector3.UP * height_above_center_of_mass
