class_name Rudder
extends "res://scripts/boat/Foil.gd"

const ILCADimensionsScript := preload("res://scripts/boat/ILCADimensions.gd")

@export var max_rudder_angle_degrees := 32.0
@export var centered_rudder_deadband_degrees := 0.5

var last_rudder_angle_degrees := 0.0


func _ready() -> void:
	area_m2 = 0.12
	cl_max = 0.9
	stall_angle_degrees = 14.0
	cd_base = 0.018
	cd_induced = 0.07
	max_force = 2400.0
	min_effective_speed = 0.08


func calculate_forces(
	boat,
	water: WaterSystem,
	controls: BoatControls,
	_delta: float
) -> Array[ForceResult]:
	var rudder_angle: float = controls.rudder * deg_to_rad(max_rudder_angle_degrees)
	last_rudder_angle_degrees = rad_to_deg(rudder_angle)

	var pivot: Node3D = get_node_or_null("RudderPivot") as Node3D
	if pivot != null:
		pivot.rotation.y = rudder_angle
		_update_tiller_extension(boat, pivot, controls)
	else:
		var blade: Node3D = get_node_or_null("Blade") as Node3D
		if blade != null:
			blade.rotation.y = rudder_angle

	if absf(last_rudder_angle_degrees) <= centered_rudder_deadband_degrees:
		last_aoa_degrees = 0.0
		last_speed_mps = 0.0
		last_cl = 0.0
		last_cd = 0.0
		last_force = Vector3.ZERO
		controls.set_rudder_load(0.0)
		var centered_results: Array[ForceResult] = []
		centered_results.append(ForceResult.force_at(
			Vector3.ZERO,
			global_position,
			"rudder",
			Color(1.0, 0.85, 0.25)
		))
		return centered_results

	var foil_result: ForceResult = calculate_foil_force(
		boat,
		water,
		rudder_angle,
		"rudder",
		Color(1.0, 0.85, 0.25)
	)
	controls.set_rudder_load(clampf(last_force.length() / maxf(max_force, 0.001), 0.0, 1.0))

	var results: Array[ForceResult] = []
	results.append(foil_result)
	return results


func _update_tiller_extension(boat, pivot: Node3D, controls: BoatControls) -> void:
	var extension_root: Node3D = get_node_or_null("TillerExtensionRoot") as Node3D
	var extension_mesh: MeshInstance3D = get_node_or_null("TillerExtensionRoot/TillerExtension") as MeshInstance3D
	if extension_root == null or extension_mesh == null:
		return

	var extension_length: float = ILCADimensionsScript.TILLER_EXTENSION_LENGTH_M
	var main_attach: Vector3 = pivot.transform * Vector3(
		0.0,
		ILCADimensionsScript.MAIN_TILLER_LOCAL_Y_M + ILCADimensionsScript.TILLER_EXTENSION_STACK_Y_OFFSET_M,
		ILCADimensionsScript.TILLER_EXTENSION_ATTACH_Z_M
	)
	var desired_hand_point: Vector3 = _get_camera_hand_point(boat, controls)
	var direction_to_hand: Vector3 = desired_hand_point - main_attach
	if direction_to_hand.length_squared() < 0.0001:
		direction_to_hand = Vector3(0.0, 0.0, -1.0)
	else:
		direction_to_hand = direction_to_hand.normalized()

	var hand_point: Vector3 = main_attach + direction_to_hand * extension_length
	extension_root.position = main_attach + direction_to_hand * (extension_length * 0.5)
	extension_root.look_at(to_global(hand_point), Vector3.UP)
	extension_root.scale = Vector3.ONE
	extension_mesh.position = Vector3.ZERO


func _get_camera_hand_point(boat, controls: BoatControls) -> Vector3:
	var hand_side: float = float(controls.crew_side)
	var fallback := Vector3(
		0.5 * hand_side,
		ILCADimensionsScript.TILLER_EXTENSION_HAND_FALLBACK_Y_M,
		-1.12
	)
	if boat == null:
		return fallback

	var camera: Node3D = boat.get_node_or_null("PlayerSeat/Camera3D") as Node3D
	if camera == null:
		return fallback

	var hand_global: Vector3 = camera.global_position
	hand_global += boat.global_transform.basis * Vector3(
		0.16 * hand_side,
		ILCADimensionsScript.TILLER_EXTENSION_CAMERA_Y_OFFSET_M,
		-0.2
	)
	return global_transform.affine_inverse() * hand_global
