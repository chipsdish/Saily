class_name ForceResult
extends RefCounted

var force: Vector3 = Vector3.ZERO
var application_point: Vector3 = Vector3.ZERO
var torque: Vector3 = Vector3.ZERO
var debug_name: String = ""
var color: Color = Color.WHITE


func _init(
	p_force: Vector3 = Vector3.ZERO,
	p_application_point: Vector3 = Vector3.ZERO,
	p_torque: Vector3 = Vector3.ZERO,
	p_debug_name: String = "",
	p_color: Color = Color.WHITE
) -> void:
	force = p_force
	application_point = p_application_point
	torque = p_torque
	debug_name = p_debug_name
	color = p_color


static func force_at(
	p_force: Vector3,
	p_application_point: Vector3,
	p_debug_name: String = "",
	p_color: Color = Color.WHITE
) -> ForceResult:
	return ForceResult.new(p_force, p_application_point, Vector3.ZERO, p_debug_name, p_color)


static func pure_torque(
	p_torque: Vector3,
	p_application_point: Vector3,
	p_debug_name: String = "",
	p_color: Color = Color.WHITE
) -> ForceResult:
	return ForceResult.new(Vector3.ZERO, p_application_point, p_torque, p_debug_name, p_color)


func is_empty() -> bool:
	return force.length_squared() < 0.0001 and torque.length_squared() < 0.0001
