class_name TopDownBoatHUD
extends Control

const ILCADimensionsScript := preload("res://scripts/boat/ILCADimensions.gd")

@export var target_boat_path: NodePath

var target_boat: ILCABoat


func _ready() -> void:
	anchor_left = 1.0
	anchor_top = 1.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = -350.0
	offset_top = -310.0
	offset_right = -24.0
	offset_bottom = -24.0
	size = Vector2(326.0, 286.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if target_boat == null:
		target_boat = get_node_or_null(target_boat_path) as ILCABoat
	queue_redraw()


func _draw() -> void:
	_draw_panel()

	var scale: float = _get_scale()
	var origin: Vector2 = _get_origin(scale)
	var mast: Vector2 = _boat_to_screen(Vector2(0.0, ILCADimensionsScript.MAST_Z_M), origin, scale)

	_draw_hull(origin, scale)

	var boom_angle: float = 0.0
	var rudder_angle: float = 0.0
	if target_boat != null:
		if target_boat.sail_rig != null:
			boom_angle = deg_to_rad(target_boat.sail_rig.last_boom_angle_degrees)
		if target_boat.rudder != null:
			rudder_angle = deg_to_rad(target_boat.rudder.last_rudder_angle_degrees)

	_draw_rudder(origin, scale, rudder_angle)
	_draw_sail(mast, scale, boom_angle)
	_draw_mast(mast)

	if target_boat != null and target_boat.controls != null:
		_draw_crew_marker(origin, scale, target_boat.controls)


func _draw_panel() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 1.0, 0.45), true)
	draw_rect(Rect2(Vector2(5.0, 5.0), size - Vector2(10.0, 10.0)), Color(0.04, 0.05, 0.055, 0.9), false, 2.0)


func _get_scale() -> float:
	var available_height: float = size.y - 36.0
	var available_width: float = size.x - 62.0
	var rudder_stern_offset: float = ILCADimensionsScript.RUDDER_Z_M - ILCADimensionsScript.HULL_STERN_Z_M
	var height_scale: float = available_height / (
		ILCADimensionsScript.HULL_LENGTH_M
		+ rudder_stern_offset
		+ ILCADimensionsScript.RUDDER_HUD_PROJECTION_M
	)
	var width_scale: float = available_width / ILCADimensionsScript.HULL_BEAM_M
	return minf(height_scale, width_scale)


func _get_origin(scale: float) -> Vector2:
	var top_margin := 18.0
	return Vector2(size.x * 0.5, top_margin - ILCADimensionsScript.HULL_BOW_Z_M * scale)


func _boat_to_screen(local_xz: Vector2, origin: Vector2, scale: float) -> Vector2:
	return origin + Vector2(local_xz.x * scale, local_xz.y * scale)


func _draw_hull(origin: Vector2, scale: float) -> void:
	var right_side: Array[Vector2] = []
	var left_side: Array[Vector2] = []
	var station_count := 30
	for station in range(station_count + 1):
		var z: float = lerpf(
			ILCADimensionsScript.HULL_BOW_Z_M,
			ILCADimensionsScript.HULL_STERN_Z_M,
			float(station) / float(station_count)
		)
		var half_width: float = _hull_half_width_at_z(z)
		right_side.append(_boat_to_screen(Vector2(half_width, z), origin, scale))
		left_side.push_front(_boat_to_screen(Vector2(-half_width, z), origin, scale))

	var hull_points := PackedVector2Array()
	for point in right_side:
		hull_points.append(point)
	for point in left_side:
		hull_points.append(point)

	draw_colored_polygon(hull_points, Color(0.40, 0.73, 0.96, 0.93))
	hull_points.append(hull_points[0])
	draw_polyline(hull_points, Color(0.02, 0.03, 0.035, 0.95), 3.0)
	draw_line(
		_boat_to_screen(Vector2(0.0, ILCADimensionsScript.HULL_BOW_Z_M + 0.2), origin, scale),
		_boat_to_screen(Vector2(0.0, ILCADimensionsScript.HULL_STERN_Z_M - 0.18), origin, scale),
		Color(0.86, 0.96, 1.0, 0.34),
		2.0
	)


func _draw_sail(mast: Vector2, scale: float, boom_angle: float) -> void:
	var boom_dir: Vector2 = Vector2(sin(boom_angle), cos(boom_angle)).normalized()
	var boom_length: float = ILCADimensionsScript.BOOM_LENGTH_M * scale
	var boom_tip: Vector2 = mast + boom_dir * boom_length
	var sail_side: float = signf(boom_angle)
	if is_zero_approx(sail_side):
		sail_side = 1.0
	var sail_perp: Vector2 = Vector2(-boom_dir.y, boom_dir.x) * sail_side
	var sail_points := PackedVector2Array([
		mast,
		mast + boom_dir * (boom_length * 0.38) + sail_perp * (0.13 * scale),
		boom_tip + sail_perp * (0.22 * scale),
		boom_tip
	])
	draw_colored_polygon(sail_points, Color(0.93, 0.98, 1.0, 0.43))
	draw_polyline(PackedVector2Array([mast, boom_tip + sail_perp * (0.22 * scale), boom_tip, mast]), Color(0.0, 0.0, 0.0, 0.42), 1.4)
	draw_line(mast, boom_tip, Color(0.0, 0.0, 0.0, 0.95), 5.0)
	draw_line(mast, boom_tip, Color(0.18, 0.18, 0.18, 0.95), 2.0)


func _draw_mast(mast: Vector2) -> void:
	draw_circle(mast, 7.0, Color(0.02, 0.025, 0.028, 1.0))
	draw_circle(mast, 4.0, Color(0.78, 0.78, 0.72, 1.0))


func _draw_rudder(origin: Vector2, scale: float, rudder_angle: float) -> void:
	var rudder_dir: Vector2 = Vector2(sin(rudder_angle), cos(rudder_angle)).normalized()
	var rudder_perp: Vector2 = Vector2(-rudder_dir.y, rudder_dir.x)
	var rudder_root: Vector2 = _boat_to_screen(Vector2(0.0, ILCADimensionsScript.RUDDER_Z_M), origin, scale)
	var rudder_tip: Vector2 = rudder_root + rudder_dir * ILCADimensionsScript.RUDDER_HUD_PROJECTION_M * scale
	var root_half_width: float = 0.055 * scale
	var tip_half_width: float = 0.08 * scale
	var blade := PackedVector2Array([
		rudder_root + rudder_perp * root_half_width,
		rudder_tip + rudder_perp * tip_half_width,
		rudder_tip - rudder_perp * tip_half_width,
		rudder_root - rudder_perp * root_half_width
	])
	draw_colored_polygon(blade, Color(0.03, 0.045, 0.055, 0.94))
	draw_polyline(PackedVector2Array([
		rudder_root + rudder_perp * root_half_width,
		rudder_tip + rudder_perp * tip_half_width,
		rudder_tip - rudder_perp * tip_half_width,
		rudder_root - rudder_perp * root_half_width,
		rudder_root + rudder_perp * root_half_width
	]), Color(0.0, 0.0, 0.0, 0.9), 2.0)


func _draw_crew_marker(origin: Vector2, scale: float, controls: BoatControls) -> void:
	var hike_ratio: float = clampf(controls.hike / maxf(controls.seated_hike_amount, 0.001), -1.0, 1.0)
	var crew_x: float = hike_ratio * (ILCADimensionsScript.HULL_HALF_BEAM_M + 0.23)
	var fore_aft_offset: float = controls.crew_fore_aft - ILCADimensionsScript.CREW_FORE_AFT_CENTER_M
	var crew_z: float = ILCADimensionsScript.CREW_SEAT_Z_M + fore_aft_offset
	var crew_position: Vector2 = _boat_to_screen(Vector2(crew_x, crew_z), origin, scale)
	draw_circle(crew_position, 11.0, Color(0.03, 0.035, 0.035, 0.9))
	draw_circle(crew_position, 7.2, Color(1.0, 0.48, 0.12, 0.98))


func _hull_half_width_at_z(z: float) -> float:
	var t: float = clampf((z - ILCADimensionsScript.HULL_BOW_Z_M) / ILCADimensionsScript.HULL_LENGTH_M, 0.0, 1.0)
	var bow_factor: float = smoothstep(0.0, 0.46, t)
	var transom_factor: float = ILCADimensionsScript.TRANSOM_WIDTH_M / ILCADimensionsScript.HULL_BEAM_M
	var stern_factor: float = lerpf(1.0, transom_factor, smoothstep(0.64, 1.0, t))
	return maxf(0.006, ILCADimensionsScript.HULL_HALF_BEAM_M * bow_factor * stern_factor)
