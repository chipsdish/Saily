class_name ForceDebugDrawer
extends MeshInstance3D

@export var force_scale := 0.006
@export var max_line_length := 9.0


func _ready() -> void:
	mesh = ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.no_depth_test = true
	material_override = material


func update_forces(force_results: Array[ForceResult]) -> void:
	var immediate := mesh as ImmediateMesh
	if immediate == null:
		immediate = ImmediateMesh.new()
		mesh = immediate

	immediate.clear_surfaces()
	immediate.surface_begin(Mesh.PRIMITIVE_LINES)

	for result in force_results:
		if result.force.length_squared() < 0.01:
			continue
		var start_local := to_local(result.application_point)
		var scaled_force := result.force * force_scale
		scaled_force = AeroMath.clamp_vector(scaled_force, max_line_length)
		var end_local := to_local(result.application_point + scaled_force)
		immediate.surface_set_color(result.color)
		immediate.surface_add_vertex(start_local)
		immediate.surface_set_color(result.color)
		immediate.surface_add_vertex(end_local)

	immediate.surface_end()
