class_name CrewWeight
extends Node

const ILCADimensionsScript := preload("res://scripts/boat/ILCADimensions.gd")

@export var crew_mass_kg := 82.0
@export var max_hike_lever_m := 2.38
@export var center_of_mass_lever_scale := 0.68
@export var seated_lever_m := 0.18
@export var crew_z_offset_m := 0.0
@export var torque_gain := 0.82
@export var max_crew_torque := 2625.0

var last_hike_lever := 0.0
var last_center_of_mass_offset := Vector3.ZERO
var last_torque := Vector3.ZERO


func get_local_center_of_mass_offset(controls: BoatControls) -> Vector3:
	var hike_fraction: float = clampf(absf(controls.hike) / maxf(controls.seated_hike_amount, 0.001), 0.0, 1.0)
	var signed_lever: float = signf(controls.hike) * hike_fraction * lerpf(seated_lever_m, max_hike_lever_m, hike_fraction)
	var fore_aft_offset: float = controls.crew_fore_aft - ILCADimensionsScript.CREW_FORE_AFT_CENTER_M
	last_hike_lever = signed_lever
	last_center_of_mass_offset = Vector3(signed_lever * center_of_mass_lever_scale, 0.15, crew_z_offset_m + fore_aft_offset)
	return last_center_of_mass_offset


func calculate_forces(
	boat,
	controls: BoatControls,
	_delta: float
) -> Array[ForceResult]:
	get_local_center_of_mass_offset(controls)
	last_torque = Vector3.ZERO
	var results: Array[ForceResult] = []
	return results
