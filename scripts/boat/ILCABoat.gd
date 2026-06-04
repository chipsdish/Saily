class_name ILCABoat
extends RigidBody3D

const ILCADimensionsScript := preload("res://scripts/boat/ILCADimensions.gd")

@export var wind_system_path: NodePath
@export var water_system_path: NodePath
@export var total_mass_kg := 145.0
@export var center_of_mass_local := Vector3(0.0, -0.5, 0.16)

var controls: BoatControls
var sail_rig: SailRig
var hydro_hull: HydroHull
var daggerboard: Daggerboard
var rudder: Rudder
var crew_weight: CrewWeight
var force_debug_drawer: ForceDebugDrawer
var player_seat: Node3D

var debug_forces: Array[ForceResult] = []
var last_dynamic_center_of_mass := Vector3.ZERO
var last_upwind_rudder_sign := 1.0


func _ready() -> void:
	mass = total_mass_kg
	gravity_scale = 1.0
	linear_damp = 0.02
	angular_damp = 0.18
	can_sleep = false
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = center_of_mass_local
	last_dynamic_center_of_mass = center_of_mass_local
	_bind_components()


func _physics_process(delta: float) -> void:
	if controls == null:
		_bind_components()
	if controls == null:
		return

	var wind: WindSystem = get_node_or_null(wind_system_path) as WindSystem
	var water: WaterSystem = get_node_or_null(water_system_path) as WaterSystem

	if wind != null:
		last_upwind_rudder_sign = _calculate_upwind_rudder_sign(wind)

	controls.update_from_input(delta, last_upwind_rudder_sign)
	_update_player_seat(delta)
	_update_dynamic_center_of_mass()

	if wind == null or water == null:
		return
	if controls.consume_beam_reach_request():
		reset_to_beam_reach(wind, water)

	var results: Array[ForceResult] = []
	if hydro_hull != null:
		results.append_array(hydro_hull.calculate_forces(self, water, delta))
	if sail_rig != null:
		results.append_array(sail_rig.calculate_forces(self, wind, delta, controls))
	if daggerboard != null:
		results.append_array(daggerboard.calculate_forces(self, water, delta))
	if rudder != null:
		results.append_array(rudder.calculate_forces(self, water, controls, delta))
	if crew_weight != null:
		results.append_array(crew_weight.calculate_forces(self, controls, delta))

	debug_forces = results
	for result in results:
		_apply_force_result(result)

	if force_debug_drawer != null:
		force_debug_drawer.update_forces(debug_forces)


func get_point_velocity(global_point: Vector3) -> Vector3:
	return linear_velocity + angular_velocity.cross(global_point - global_position)


func get_heel_angle_rad() -> float:
	return asin(clampf(global_transform.basis.x.normalized().y, -1.0, 1.0))


func get_pitch_angle_rad() -> float:
	return asin(clampf(-global_transform.basis.z.normalized().y, -1.0, 1.0))


func get_speed_knots() -> float:
	return linear_velocity.length() * 1.943844


func get_signed_speed_knots() -> float:
	var bow_dir: Vector3 = -global_transform.basis.z.normalized()
	var signed_speed: float = linear_velocity.dot(bow_dir)
	if absf(signed_speed) < 0.03:
		signed_speed = 0.0
	return signed_speed * 1.943844


func reset_to_beam_reach(wind: WindSystem, water: WaterSystem) -> void:
	var wind_velocity: Vector3 = wind.get_wind_velocity(global_position)
	var wind_from: Vector3 = -AeroMath.safe_normalized(AeroMath.xz(wind_velocity))
	if wind_from == Vector3.ZERO:
		wind_from = Vector3(0.0, 0.0, -1.0)

	var turn_side: float = float(controls.crew_side)
	var bow_dir: Vector3 = wind_from.rotated(Vector3.UP, deg_to_rad(90.0 * turn_side)).normalized()
	var right_dir: Vector3 = bow_dir.cross(Vector3.UP).normalized()
	var reset_basis: Basis = Basis(right_dir, Vector3.UP, -bow_dir).orthonormalized()
	var reset_position: Vector3 = global_position
	reset_position.y = water.get_water_height(reset_position) + 0.4

	global_transform = Transform3D(reset_basis, reset_position)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	controls.rudder = 0.0
	controls.rudder_target = 0.0


func get_debug_lines() -> Array[String]:
	var lines: Array[String] = []
	lines.append("ILCA 物理原型")
	lines.append("A/D 舵柄  左舷D推  右舷A推  W/S 主缭  F 换舷")
	lines.append("压舷：左舷Q外E内  右舷E外Q内  Shift+Q/E 前后坐  R 横风")
	lines.append("")
	lines.append("速度 %.2f 节   横倾 %.1f°   俯仰 %.1f°" % [
		get_signed_speed_knots(),
		rad_to_deg(get_heel_angle_rad()),
		rad_to_deg(get_pitch_angle_rad())
	])

	if controls != null:
		lines.append("舵角 %.0f%%   船员 %s   压舷 %.0f%%" % [
			controls.rudder * 100.0,
			_side_name(controls.crew_side),
			controls.hike_amount / controls.seated_hike_amount * 100.0
		])
		lines.append("重心横移 %.2f m   前后 %.2f m   舵负荷 %.0f%%" % [
			last_dynamic_center_of_mass.x,
			last_dynamic_center_of_mass.z,
			controls.rudder_load * 100.0
		])
		lines.append("推舵：船头往上风偏转")
		lines.append("主缭 %.0f%%   后帆脚 %.0f%%   前帆边 %.0f%%   斜拉器 %.0f%%" % [
			controls.mainsheet * 100.0,
			controls.outhaul * 100.0,
			controls.cunningham * 100.0,
			controls.vang * 100.0
		])

	if sail_rig != null:
		if sail_rig.is_luffing:
			lines.append("飘帆：帆线与来风夹角小于 %.0f°" % sail_rig.sail_luff_alignment_degrees)
		if controls != null and controls.crew_side != sail_rig.required_crew_side:
			lines.append("按 F：换到%s船舷" % _side_name(sail_rig.required_crew_side))
		lines.append("视风 %.1f m/s @ %.0f°   帆迎角 %.1f°" % [
			sail_rig.last_apparent_wind.length(),
			sail_rig.last_apparent_angle_degrees,
			sail_rig.last_aoa_degrees
		])
		lines.append("船头-风 %.0f°   帆线-风 %.1f°   帆杆 %.1f°" % [
			sail_rig.last_bow_to_wind_degrees,
			sail_rig.last_sail_to_wind_degrees,
			sail_rig.last_boom_angle_degrees
		])
		lines.append("帆 Cl %.2f   Cd %.2f" % [
			sail_rig.last_cl,
			sail_rig.last_cd
		])

	if daggerboard != null and rudder != null:
		lines.append("稳向板迎角 %.1f°   舵 %.1f° / 迎角 %.1f°" % [
			daggerboard.last_aoa_degrees,
			rudder.last_rudder_angle_degrees,
			rudder.last_aoa_degrees
		])

	return lines


func _side_name(side: int) -> String:
	if side < 0:
		return "左"
	return "右"


func _calculate_upwind_rudder_sign(wind: WindSystem) -> float:
	if sail_rig != null and absf(sail_rig.last_boom_angle_degrees) > 1.0:
		return -signf(sail_rig.last_boom_angle_degrees)

	var wind_velocity: Vector3 = wind.get_wind_velocity(global_position)
	var wind_from: Vector3 = -AeroMath.safe_normalized(AeroMath.xz(wind_velocity))
	if wind_from != Vector3.ZERO:
		var local_wind_from: Vector3 = global_transform.basis.inverse() * wind_from
		if absf(local_wind_from.x) > 0.04:
			return signf(local_wind_from.x)

	return last_upwind_rudder_sign


func _bind_components() -> void:
	controls = get_node_or_null("BoatControls") as BoatControls
	sail_rig = get_node_or_null("SailRig") as SailRig
	hydro_hull = get_node_or_null("HydroHull") as HydroHull
	daggerboard = get_node_or_null("Daggerboard") as Daggerboard
	rudder = get_node_or_null("Rudder") as Rudder
	crew_weight = get_node_or_null("CrewWeight") as CrewWeight
	force_debug_drawer = get_node_or_null("ForceDebugDrawer") as ForceDebugDrawer
	player_seat = get_node_or_null("PlayerSeat") as Node3D


func _apply_force_result(result: ForceResult) -> void:
	if result == null or result.is_empty():
		return
	if result.force.length_squared() > 0.0001:
		apply_force(result.force, result.application_point - global_position)
	if result.torque.length_squared() > 0.0001:
		apply_torque(result.torque)


func _update_dynamic_center_of_mass() -> void:
	var dynamic_center: Vector3 = center_of_mass_local
	if crew_weight != null and controls != null:
		var crew_offset: Vector3 = crew_weight.get_local_center_of_mass_offset(controls)
		var crew_fraction: float = clampf(crew_weight.crew_mass_kg / maxf(total_mass_kg, 0.001), 0.0, 0.95)
		dynamic_center += crew_offset * crew_fraction
	center_of_mass = dynamic_center
	last_dynamic_center_of_mass = dynamic_center


func _update_player_seat(delta: float) -> void:
	if player_seat == null or controls == null:
		return
	var fore_aft_offset: float = controls.crew_fore_aft - ILCADimensionsScript.CREW_FORE_AFT_CENTER_M
	var target_position := Vector3(
		controls.hike * 0.62,
		ILCADimensionsScript.PLAYER_SEAT_LOCAL_Y_M,
		ILCADimensionsScript.CREW_SEAT_Z_M + fore_aft_offset
	)
	player_seat.position = player_seat.position.lerp(target_position, clampf(delta * 7.0, 0.0, 1.0))
