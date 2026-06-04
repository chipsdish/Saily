class_name SailVisual
extends MeshInstance3D

@export var luff_length_m := 5.15
@export var boom_length_m := 2.75


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.97, 0.82, 0.64)
	material.roughness = 0.82
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = false
	material_override = material
	update_shape(0.0, 12.0, 0.08)


func update_shape(boom_angle: float, twist_degrees: float, camber: float) -> void:
	var boom_dir: Vector3 = Vector3(sin(boom_angle), 0.0, cos(boom_angle)).normalized()
	var leech_top_angle: float = boom_angle * clampf(1.0 - twist_degrees / 60.0, 0.45, 1.0)
	var top_dir: Vector3 = Vector3(sin(leech_top_angle), 0.0, cos(leech_top_angle)).normalized()
	var camber_dir: Vector3 = Vector3.UP.cross(boom_dir).normalized()
	var camber_amount: float = camber * 1.4
	var rows := 14
	var columns := 8
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	for row in range(rows + 1):
		var v: float = float(row) / float(rows)
		var y: float = luff_length_m * v
		var width: float = boom_length_m * pow(1.0 - v, 0.72) * (1.0 - v * 0.16)
		var section_dir: Vector3 = boom_dir.lerp(top_dir, v * 0.85).normalized()
		var luff_point := Vector3(0.0, y, 0.0)
		var leech_point: Vector3 = luff_point + section_dir * width + Vector3(0.0, 0.1 * (1.0 - v), 0.0)
		for column in range(columns + 1):
			var u: float = float(column) / float(columns)
			var draft_bias: float = sin(u * PI) * sin(v * PI)
			var point: Vector3 = luff_point.lerp(leech_point, u)
			point += camber_dir * camber_amount * draft_bias
			vertices.append(point)
			uvs.append(Vector2(u, 1.0 - v))

	for row in range(rows):
		for column in range(columns):
			var a: int = row * (columns + 1) + column
			var b: int = a + 1
			var c: int = a + columns + 2
			var d: int = a + columns + 1
			indices.append_array(PackedInt32Array([a, d, c, a, c, b]))

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var sail_mesh := ArrayMesh.new()
	sail_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = sail_mesh
