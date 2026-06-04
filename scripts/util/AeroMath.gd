class_name AeroMath
extends RefCounted


static func xz(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func safe_normalized(v: Vector3) -> Vector3:
	var len_sq := v.length_squared()
	if len_sq < 0.000001:
		return Vector3.ZERO
	return v / sqrt(len_sq)


static func signed_angle_xz(from_dir: Vector3, to_dir: Vector3) -> float:
	var a := safe_normalized(xz(from_dir))
	var b := safe_normalized(xz(to_dir))
	if a == Vector3.ZERO or b == Vector3.ZERO:
		return 0.0
	return atan2(a.cross(b).y, a.dot(b))


static func clamp_vector(v: Vector3, max_len: float) -> Vector3:
	if max_len <= 0.0:
		return v
	var len_sq := v.length_squared()
	if len_sq <= max_len * max_len:
		return v
	return v.normalized() * max_len


static func lift_drag_coefficients(
	aoa: float,
	stall_angle: float,
	cl_slope: float,
	cl_max: float,
	cd_base: float,
	cd_induced: float,
	cd_stall: float
) -> Vector2:
	var abs_aoa := absf(aoa)
	var sign_aoa := signf(aoa)
	var cl := clampf(cl_slope * aoa, -cl_max, cl_max)
	var stall_t := 0.0

	if abs_aoa > stall_angle:
		var stall_span := maxf(deg_to_rad(85.0) - stall_angle, 0.001)
		stall_t = clampf((abs_aoa - stall_angle) / stall_span, 0.0, 1.0)
		var stalled_cl := sign_aoa * cl_max * 0.22
		cl = lerpf(cl, stalled_cl, stall_t)

	var cd := cd_base + cd_induced * cl * cl + cd_stall * stall_t * stall_t
	return Vector2(cl, cd)
