class_name WindArrowHUD
extends Control

@export var target_boat_path: NodePath
@export var wind_system_path: NodePath
@export var radius := 82.0

var target_boat: ILCABoat
var wind_system: WindSystem


func _ready() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	offset_left = -370.0
	offset_top = 22.0
	offset_right = -20.0
	offset_bottom = 262.0
	size = Vector2(350.0, 240.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if target_boat == null:
		target_boat = get_node_or_null(target_boat_path) as ILCABoat
	if wind_system == null:
		wind_system = get_node_or_null(wind_system_path) as WindSystem
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = Vector2(118.0, 122.0)
	draw_arc(center, radius, 0.0, TAU, 72, Color(0.0, 0.0, 0.0, 0.75), 3.0)
	draw_line(center + Vector2(0.0, -radius), center + Vector2(0.0, -radius + 24.0), Color(0.0, 0.0, 0.0), 4.0)
	draw_string(get_theme_default_font(), Vector2(218.0, 62.0), "来风", HORIZONTAL_ALIGNMENT_LEFT, 90.0, 22, Color.BLACK)
	draw_string(get_theme_default_font(), Vector2(218.0, 90.0), "固定朝上", HORIZONTAL_ALIGNMENT_LEFT, 110.0, 16, Color.BLACK)
	draw_string(get_theme_default_font(), Vector2(218.0, 132.0), "船头", HORIZONTAL_ALIGNMENT_LEFT, 90.0, 22, Color.BLACK)
	_draw_best_upwind_points(center)

	if target_boat == null or wind_system == null:
		return

	var wind_velocity: Vector3 = wind_system.get_wind_velocity(target_boat.global_position)
	var wind_from: Vector3 = -AeroMath.safe_normalized(AeroMath.xz(wind_velocity))
	if wind_from == Vector3.ZERO:
		return

	var bow_dir: Vector3 = -target_boat.global_transform.basis.z
	bow_dir = AeroMath.safe_normalized(AeroMath.xz(bow_dir))
	if bow_dir == Vector3.ZERO:
		return

	var angle_from_wind: float = AeroMath.signed_angle_xz(wind_from, bow_dir)
	var dir: Vector2 = Vector2(-sin(angle_from_wind), -cos(angle_from_wind)).normalized()

	var tip: Vector2 = center + dir * (radius - 7.0)
	var tail: Vector2 = center - dir * 30.0
	var side: Vector2 = Vector2(-dir.y, dir.x)
	var head_base: Vector2 = tip - dir * 26.0

	draw_line(tail, head_base, Color(0.0, 0.0, 0.0), 7.0)
	draw_colored_polygon(
		PackedVector2Array([
			tip,
			head_base + side * 15.0,
			head_base - side * 15.0
		]),
		Color.BLACK
	)


func _draw_best_upwind_points(center: Vector2) -> void:
	var best_angle: float = deg_to_rad(_get_best_upwind_angle_degrees())
	for side in [-1.0, 1.0]:
		var dir := Vector2(-sin(best_angle * side), -cos(best_angle * side)).normalized()
		var point: Vector2 = center + dir * (radius - 3.0)
		draw_circle(point, 8.0, Color(0.0, 0.0, 0.0, 0.82))
		draw_circle(point, 5.3, Color(0.05, 0.82, 0.24, 0.95))


func _get_best_upwind_angle_degrees() -> float:
	if target_boat != null and target_boat.sail_rig != null:
		return clampf(
			target_boat.sail_rig.min_boom_angle_degrees + target_boat.sail_rig.sail_luff_alignment_degrees,
			30.0,
			52.0
		)
	return 34.0
