class_name OceanFFTSurface
extends Node3D

const Ocean3DScript := preload("res://addons/tessarakkt.oceanfft/components/Ocean3D.gd")
const QuadTree3DScript := preload("res://addons/tessarakkt.oceanfft/components/QuadTree3D.gd")
const OceanMaterial := preload("res://addons/tessarakkt.oceanfft/Ocean.tres")

@export var follow_target_path: NodePath
@export var wind_system_path: NodePath

@export_group("FFT Simulation")
@export var sea_level: float = 0.0
@export var fft_resolution: int = 128
@export var horizontal_dimension: int = 384
@export var time_scale: float = 1.0
@export var simulation_frameskip: int = 0
@export var heightmap_sync_frameskip: int = 0
@export var choppiness: float = 0.95
@export var wind_speed: float = 14.0
@export var wind_direction_degrees: float = 0.0
@export var wave_scroll_speed: float = -0.0035
@export var visual_wind_speed_multiplier: float = 1.7
@export var minimum_visual_wind_speed: float = 14.0

@export_group("Surface Visuals")
@export var wave_amplitude_scale_near: float = 1.35
@export var wave_amplitude_scale_far: float = 0.95
@export var wave_amplitude_fade_distance: float = 1100.0
@export var normal_strength: float = 1.35
@export var foam_jacobian_limit: float = 0.66
@export var foam_coverage: float = 0.46
@export var foam_mix_strength: float = 1.25
@export var fresnel_offset: float = 0.035
@export var fresnel_strength: float = 0.22
@export var specular_strength: float = 1.7
@export var specular_power: float = 650.0

@export_group("Surface LOD")
@export var lod_level: int = 4
@export var quad_size: float = 2048.0
@export var mesh_vertex_resolution: int = 128
@export var lod_ranges: Array[float] = [120.0, 240.0, 480.0, 960.0, 1920.0]

@export_group("Height Sampling")
@export var height_sample_cascades: int = 2
@export var height_sample_steps: int = 2

@export_group("Debug")
@export var debug_log_status: bool = false
@export var debug_log_interval_seconds: float = 1.0

var ocean_resource: Resource
var quad_tree: Node3D
var follow_target: Node3D
var wind_system: WindSystem
var ocean_material: ShaderMaterial
var _status_log_accumulator: float = 0.0
var _rendering_device_available: bool = false
var _last_wave_wind_speed: float = -1.0
var _last_wave_direction_degrees: float = -1.0


func _ready() -> void:
	_resolve_nodes()
	_rendering_device_available = RenderingServer.get_rendering_device() != null
	if not _rendering_device_available:
		push_warning("OceanFFT disabled because RenderingDevice is unavailable; WaterSystem will use fallback height sampling.")
		return
	_create_ocean_resource()
	_create_surface_tree()


func _exit_tree() -> void:
	if ocean_resource != null and ocean_resource.has_method("cleanup_simulation"):
		ocean_resource.call("cleanup_simulation")


func _process(delta: float) -> void:
	if follow_target == null or not is_instance_valid(follow_target):
		follow_target = get_node_or_null(follow_target_path) as Node3D
	if wind_system == null or not is_instance_valid(wind_system):
		wind_system = get_node_or_null(wind_system_path) as WindSystem

	_update_wind_from_system()
	if _rendering_device_available and ocean_resource != null and bool(ocean_resource.get("initialized")):
		ocean_resource.call("simulate", delta)
	_log_status_if_needed(delta)


func is_height_sampling_ready() -> bool:
	var has_ocean: bool = ocean_resource != null
	var has_initialized_ocean: bool = has_ocean and bool(ocean_resource.get("initialized"))
	var has_viewport: bool = get_viewport() != null
	var has_camera: bool = has_viewport and get_viewport().get_camera_3d() != null
	return has_initialized_ocean and has_camera


func get_wave_height(global_position: Vector3) -> float:
	if not is_height_sampling_ready():
		return sea_level

	var camera: Camera3D = get_viewport().get_camera_3d()
	var cascade_count: int = clampi(height_sample_cascades, 1, 3)
	var sample_steps: int = clampi(height_sample_steps, 1, 4)
	return sea_level + float(ocean_resource.call("get_wave_height", camera, global_position, cascade_count, sample_steps))


func _resolve_nodes() -> void:
	follow_target = get_node_or_null(follow_target_path) as Node3D
	wind_system = get_node_or_null(wind_system_path) as WindSystem


func _create_ocean_resource() -> void:
	ocean_material = (OceanMaterial as ShaderMaterial).duplicate(true)
	_apply_material_tuning()
	ocean_resource = Ocean3DScript.new()
	ocean_resource.set("material", ocean_material)
	ocean_resource.set("simulation_frameskip", clampi(simulation_frameskip, 0, 30))
	ocean_resource.set("heightmap_sync_frameskip", clampi(heightmap_sync_frameskip, -1, 30))
	ocean_resource.set("fft_resolution", _nearest_supported_fft_resolution(fft_resolution))
	ocean_resource.set("horizontal_dimension", clampi(horizontal_dimension, 1, 2048))
	ocean_resource.set("time_scale", clampf(time_scale, 0.001, 5.0))
	ocean_resource.set("choppiness", clampf(choppiness, 0.0, 2.5))
	_set_ocean_wind(maxf(wind_speed, 0.0), wind_direction_degrees, true)
	ocean_resource.set("wave_scroll_speed", wave_scroll_speed)
	ocean_resource.set("planetary_curve_strength", 0.0)
	ocean_resource.set("amplitude_scale_min", clampf(wave_amplitude_scale_far, 0.0, 5.0))
	ocean_resource.set("amplitude_scale_max", clampf(wave_amplitude_scale_near, 0.0, 5.0))
	ocean_resource.set("amplitude_scale_fade_distance", maxf(wave_amplitude_fade_distance, 1.0))
	ocean_resource.call("initialize_simulation")


func _create_surface_tree() -> void:
	quad_tree = QuadTree3DScript.new()
	quad_tree.name = "OceanFFTQuadTree"
	quad_tree.set("lod_level", clampi(lod_level, 0, 8))
	quad_tree.set("quad_size", clampf(quad_size, 256.0, 32768.0))
	quad_tree.set("mesh_vertex_resolution", clampi(mesh_vertex_resolution, 16, 256))
	quad_tree.set("ranges", _normalized_lod_ranges())
	quad_tree.set("material", ocean_material)
	quad_tree.position.y = sea_level
	add_child(quad_tree)


func _apply_material_tuning() -> void:
	ocean_material.set_shader_parameter("normal_factor", clampf(normal_strength, 0.1, 3.0))
	ocean_material.set_shader_parameter("foam_jacobian_limit", clampf(foam_jacobian_limit, -2.0, 2.0))
	ocean_material.set_shader_parameter("foam_coverage", clampf(foam_coverage, 0.0, 3.0))
	ocean_material.set_shader_parameter("foam_mix_strength", clampf(foam_mix_strength, 0.0, 5.0))
	ocean_material.set_shader_parameter("fresnel_offset", clampf(fresnel_offset, 0.0, 1.0))
	ocean_material.set_shader_parameter("fresnel_strength", clampf(fresnel_strength, 0.0, 2.0))
	ocean_material.set_shader_parameter("fresnel_exposure", 0.025)
	ocean_material.set_shader_parameter("specular_strength", clampf(specular_strength, 0.0, 5.0))
	ocean_material.set_shader_parameter("specular_power", clampf(specular_power, 1.0, 5000.0))
	ocean_material.set_shader_parameter("pbr_specular_strength", 0.78)
	ocean_material.set_shader_parameter("pbr_specular_offset", 0.08)
	ocean_material.set_shader_parameter("deep_color", Color(0.004, 0.04, 0.11, 1.0))
	ocean_material.set_shader_parameter("shallow_color", Color(0.0, 0.72, 0.94, 1.0))


func _normalized_lod_ranges() -> Array[float]:
	var normalized_ranges: Array[float] = []
	var required_count: int = clampi(lod_level, 0, 8) + 1

	for index in range(required_count):
		if index < lod_ranges.size():
			normalized_ranges.append(maxf(float(lod_ranges[index]), 1.0))
		else:
			var previous_range: float = normalized_ranges.back() if normalized_ranges.size() > 0 else 120.0
			normalized_ranges.append(previous_range * 2.0)
	return normalized_ranges


func _update_wind_from_system() -> void:
	if wind_system == null or ocean_resource == null:
		return

	var wind_velocity: Vector3 = wind_system.get_base_wind_velocity()
	var speed: float = wind_velocity.length()
	if speed <= 0.01:
		return

	var direction_degrees: float = rad_to_deg(atan2(wind_velocity.z, wind_velocity.x))
	var visual_speed: float = maxf(speed * visual_wind_speed_multiplier, minimum_visual_wind_speed)
	_set_ocean_wind(visual_speed, direction_degrees)


func _set_ocean_wind(speed: float, direction_degrees: float, force_update: bool = false) -> void:
	if ocean_resource == null:
		return

	var wrapped_direction: float = wrapf(direction_degrees, 0.0, 360.0)
	if force_update or absf(speed - _last_wave_wind_speed) > 0.05:
		ocean_resource.set("wind_speed", speed)
		_last_wave_wind_speed = speed
	if force_update or absf(angle_difference(deg_to_rad(wrapped_direction), deg_to_rad(_last_wave_direction_degrees))) > deg_to_rad(0.25):
		ocean_resource.set("wind_direction_degrees", wrapped_direction)
		_last_wave_direction_degrees = wrapped_direction


func _nearest_supported_fft_resolution(value: int) -> int:
	var supported: Array[int] = [2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048]
	var nearest: int = supported[0]
	var nearest_distance: int = absi(value - nearest)
	for candidate in supported:
		var candidate_distance: int = absi(value - candidate)
		if candidate_distance < nearest_distance:
			nearest = candidate
			nearest_distance = candidate_distance
	return nearest


func _log_status_if_needed(delta: float) -> void:
	if not debug_log_status:
		_status_log_accumulator = 0.0
		return

	_status_log_accumulator += delta
	if _status_log_accumulator < maxf(debug_log_interval_seconds, 0.1):
		return
	_status_log_accumulator = 0.0

	var target_position := Vector3.ZERO
	if follow_target != null:
		target_position = follow_target.global_position
	print("OceanFFT status: initialized=%s target=%s fft=%s horizontal_dimension=%s wind_speed=%.2f" % [
		ocean_resource.get("initialized") if ocean_resource != null else false,
		target_position,
		ocean_resource.get("fft_resolution") if ocean_resource != null else 0,
		ocean_resource.get("horizontal_dimension") if ocean_resource != null else 0,
		ocean_resource.get("wind_speed") if ocean_resource != null else 0.0
	])
