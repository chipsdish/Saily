class_name WaterSystem
extends Node3D

@export var water_level := 0.0
@export var water_density := 1025.0
@export var current_velocity := Vector3.ZERO
@export var wave_height := 0.05
@export var wave_length := 18.0
@export var wave_speed := 1.4
@export var use_external_ocean_height := true
@export var ocean_surface_path: NodePath

var time_seconds := 0.0
var ocean_surface: Node


func _physics_process(delta: float) -> void:
	time_seconds += delta


func get_water_height(position: Vector3) -> float:
	if use_external_ocean_height:
		var external_height: Variant = _get_external_ocean_height(position)
		if external_height != null:
			return float(external_height)

	if wave_height <= 0.0:
		return water_level
	var k := TAU / maxf(wave_length, 0.001)
	var wave_a := sin(position.x * k + time_seconds * wave_speed)
	var wave_b := sin((position.z * 0.7 + position.x * 0.2) * k - time_seconds * wave_speed * 0.73)
	return water_level + wave_height * 0.5 * (wave_a + wave_b)


func get_water_velocity(_position: Vector3) -> Vector3:
	return current_velocity


func _get_external_ocean_height(position: Vector3) -> Variant:
	if ocean_surface == null or not is_instance_valid(ocean_surface):
		ocean_surface = get_node_or_null(ocean_surface_path)
	if ocean_surface == null:
		return null
	if not ocean_surface.has_method("is_height_sampling_ready") or not ocean_surface.has_method("get_wave_height"):
		return null
	if not bool(ocean_surface.call("is_height_sampling_ready")):
		return null
	return ocean_surface.call("get_wave_height", position)
