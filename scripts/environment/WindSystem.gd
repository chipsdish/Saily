class_name WindSystem
extends Node3D

@export var base_wind_speed_mps := 7.0
@export var wind_to_degrees := 125.0
@export var gust_fraction := 0.22
@export var turbulence_mps := 0.55
@export var direction_shift_degrees := 8.0
@export var vertical_gradient_per_meter := 0.035
@export var gust_time_scale := 0.18

var time_seconds := 0.0
var current_speed_mps := 0.0
var current_shift_degrees := 0.0

var _gust_noise := FastNoiseLite.new()
var _shift_noise := FastNoiseLite.new()


func _ready() -> void:
	_gust_noise.seed = 13017
	_gust_noise.frequency = 0.018
	_gust_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX

	_shift_noise.seed = 42071
	_shift_noise.frequency = 0.006
	_shift_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX


func _physics_process(delta: float) -> void:
	time_seconds += delta
	var shift_noise := _shift_noise.get_noise_2d(time_seconds * 0.08, 0.0)
	current_shift_degrees = shift_noise * direction_shift_degrees
	current_speed_mps = base_wind_speed_mps


func get_wind_velocity(position: Vector3) -> Vector3:
	var gust_noise := _gust_noise.get_noise_3d(
		position.x,
		position.z,
		time_seconds * gust_time_scale
	)
	var gust := maxf(gust_noise, 0.0) * gust_fraction
	var turbulence := gust_noise * turbulence_mps
	var height_factor := 1.0 + maxf(position.y, 0.0) * vertical_gradient_per_meter
	var speed := maxf(0.0, base_wind_speed_mps * height_factor * (1.0 + gust) + turbulence)
	var direction := direction_from_yaw_degrees(wind_to_degrees + current_shift_degrees)
	return direction * speed


func get_base_wind_velocity() -> Vector3:
	return direction_from_yaw_degrees(wind_to_degrees + current_shift_degrees) * base_wind_speed_mps


func direction_from_yaw_degrees(degrees: float) -> Vector3:
	var radians := deg_to_rad(degrees)
	return Vector3(sin(radians), 0.0, -cos(radians)).normalized()
