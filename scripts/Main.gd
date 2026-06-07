extends Node3D

const WindSystemScript := preload("res://scripts/environment/WindSystem.gd")
const WaterSystemScript := preload("res://scripts/environment/WaterSystem.gd")
const OceanFFTSurfaceScript := preload("res://scripts/environment/OceanFFTSurface.gd")
const ILCABoatScript := preload("res://scripts/boat/ILCABoat.gd")
const BoatControlsScript := preload("res://scripts/boat/BoatControls.gd")
const HydroHullScript := preload("res://scripts/boat/HydroHull.gd")
const SailRigScript := preload("res://scripts/boat/SailRig.gd")
const SailVisualScript := preload("res://scripts/boat/SailVisual.gd")
const DaggerboardScript := preload("res://scripts/boat/Daggerboard.gd")
const RudderScript := preload("res://scripts/boat/Rudder.gd")
const CrewWeightScript := preload("res://scripts/boat/CrewWeight.gd")
const ILCADimensionsScript := preload("res://scripts/boat/ILCADimensions.gd")
const ForceDebugDrawerScript := preload("res://scripts/debug/ForceDebugDrawer.gd")
const FirstPersonCameraScript := preload("res://scripts/player/FirstPersonCamera.gd")
const DebugHUDScript := preload("res://scripts/ui/DebugHUD.gd")
const WindArrowHUDScript := preload("res://scripts/ui/WindArrowHUD.gd")
const TopDownBoatHUDScript := preload("res://scripts/ui/TopDownBoatHUD.gd")
const PauseMenuScript := preload("res://scripts/ui/PauseMenu.gd")

const HULL_BOW_Z: float = ILCADimensionsScript.HULL_BOW_Z_M
const HULL_STERN_Z: float = ILCADimensionsScript.HULL_STERN_Z_M
const HULL_LENGTH: float = ILCADimensionsScript.HULL_LENGTH_M
const HULL_CENTER_Z: float = ILCADimensionsScript.HULL_CENTER_Z_M
const RUDDER_Z: float = ILCADimensionsScript.RUDDER_Z_M
const HULL_MAX_HALF_WIDTH: float = ILCADimensionsScript.HULL_HALF_BEAM_M
const COCKPIT_CUTOUT_HALF_WIDTH: float = ILCADimensionsScript.COCKPIT_CUTOUT_HALF_WIDTH_M
const COCKPIT_RIM_HALF_WIDTH: float = ILCADimensionsScript.COCKPIT_RIM_HALF_WIDTH_M
const COCKPIT_FLOOR_HALF_WIDTH: float = ILCADimensionsScript.COCKPIT_FLOOR_HALF_WIDTH_M
const COCKPIT_FRONT_Z: float = ILCADimensionsScript.COCKPIT_FRONT_Z_M
const COCKPIT_AFT_Z: float = ILCADimensionsScript.COCKPIT_AFT_Z_M
const COCKPIT_CUTOUT_FRONT_Z: float = COCKPIT_FRONT_Z + 0.045
const COCKPIT_CUTOUT_AFT_Z: float = COCKPIT_AFT_Z - 0.06
const USE_EXTERNAL_HULL_MODEL := true
const EXTERNAL_HULL_MODEL_PATH := "res://assets/models/base_1.glb"
const EXTERNAL_HULL_MODEL_BASE_Y := -0.48
const EXTERNAL_HULL_MODEL_SCALE_MULTIPLIER := 1.18
const EXTERNAL_HULL_MODEL_FLIP_FORWARD := true
const HULL_SKY_BLUE := Color(0.8, 1.0, 1.0)


func _ready() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	RenderingServer.set_default_clear_color(Color(0.52, 0.72, 0.92))
	_create_environment()

	var wind := WindSystemScript.new() as WindSystem
	wind.name = "WindSystem"
	add_child(wind)

	var water := WaterSystemScript.new() as WaterSystem
	water.name = "WaterSystem"
	add_child(water)

	_create_reference_marks()

	var boat: ILCABoat = _create_boat()
	boat.name = "Boat_ILCA"
	boat.position = Vector3(0.0, 0.4, 0.0)
	boat.wind_system_path = NodePath("../WindSystem")
	boat.water_system_path = NodePath("../WaterSystem")
	add_child(boat)
	_create_water_visual(water, wind, boat)

	var hud := DebugHUDScript.new() as DebugHUD
	hud.name = "DebugHUD"
	add_child(hud)
	hud.target_boat_path = hud.get_path_to(boat)

	var wind_arrow := WindArrowHUDScript.new() as WindArrowHUD
	wind_arrow.name = "WindArrowHUD"
	hud.add_child(wind_arrow)
	wind_arrow.target_boat_path = wind_arrow.get_path_to(boat)
	wind_arrow.wind_system_path = wind_arrow.get_path_to(wind)

	var top_down := TopDownBoatHUDScript.new() as TopDownBoatHUD
	top_down.name = "TopDownBoatHUD"
	hud.add_child(top_down)
	top_down.target_boat_path = top_down.get_path_to(boat)

	var pause_menu := PauseMenuScript.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)


func _create_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-47.0, -34.0, 0.0)
	sun.light_energy = 0.675
	add_child(sun)

	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.52, 0.72, 0.92)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.78, 0.86, 0.94)
	environment.ambient_light_energy = 0.55
	world_environment.environment = environment
	add_child(world_environment)


func _create_water_visual(water: WaterSystem, wind: WindSystem, boat: Node3D) -> void:
	var ocean = OceanFFTSurfaceScript.new()
	ocean.name = "OceanFFTSurface"
	ocean.sea_level = water.water_level
	ocean.fft_resolution = 128
	ocean.horizontal_dimension = 384
	ocean.lod_level = 4
	ocean.quad_size = 2048.0
	ocean.mesh_vertex_resolution = 128
	add_child(ocean)
	ocean.follow_target_path = ocean.get_path_to(boat)
	ocean.wind_system_path = ocean.get_path_to(wind)
	water.ocean_surface_path = water.get_path_to(ocean)


func _create_reference_marks() -> void:
	var positions: Array[Vector3] = [
		Vector3(-42.0, 0.0, -55.0),
		Vector3(38.0, 0.0, -62.0),
		Vector3(-64.0, 0.0, 24.0),
		Vector3(62.0, 0.0, 35.0),
		Vector3(0.0, 0.0, -92.0),
		Vector3(0.0, 0.0, 86.0)
	]
	var colors: Array[Color] = [
		Color(1.0, 0.15, 0.08),
		Color(1.0, 0.85, 0.1),
		Color(0.1, 0.7, 1.0),
		Color(0.2, 1.0, 0.35)
	]

	for index in range(positions.size()):
		_create_reference_mark("ReferenceMark%d" % index, positions[index], colors[index % colors.size()])


func _create_reference_mark(mark_name: String, mark_position: Vector3, color: Color) -> void:
	var mark := Node3D.new()
	mark.name = mark_name
	mark.position = mark_position
	add_child(mark)

	var buoy := MeshInstance3D.new()
	buoy.name = "Buoy"
	var buoy_mesh := SphereMesh.new()
	buoy_mesh.radius = 0.45
	buoy_mesh.height = 0.75
	buoy.mesh = buoy_mesh
	buoy.position = Vector3(0.0, 0.35, 0.0)
	buoy.material_override = _make_material(color, 0.48)
	mark.add_child(buoy)

	var pole := MeshInstance3D.new()
	pole.name = "ReferencePole"
	var pole_mesh := CylinderMesh.new()
	pole_mesh.height = 3.4
	pole_mesh.top_radius = 0.035
	pole_mesh.bottom_radius = 0.035
	pole.mesh = pole_mesh
	pole.position = Vector3(0.0, 1.85, 0.0)
	pole.material_override = _make_material(Color(0.95, 0.95, 0.9), 0.35)
	mark.add_child(pole)

	var top := MeshInstance3D.new()
	top.name = "TopFlag"
	var top_mesh := BoxMesh.new()
	top_mesh.size = Vector3(0.9, 0.38, 0.04)
	top.mesh = top_mesh
	top.position = Vector3(0.45, 3.25, 0.0)
	top.material_override = _make_material(color, 0.42)
	mark.add_child(top)


func _create_boat() -> ILCABoat:
	var boat := ILCABoatScript.new() as ILCABoat
	boat.total_mass_kg = 145.0

	_create_hull(boat)
	_create_control_points(boat)

	var controls := BoatControlsScript.new() as BoatControls
	controls.name = "BoatControls"
	boat.add_child(controls)

	var hydro := HydroHullScript.new() as HydroHull
	hydro.name = "HydroHull"
	boat.add_child(hydro)

	_create_sail_rig(boat)
	_create_daggerboard(boat)
	_create_rudder(boat)

	var crew := CrewWeightScript.new() as CrewWeight
	crew.name = "CrewWeight"
	boat.add_child(crew)

	var debug_drawer := ForceDebugDrawerScript.new() as ForceDebugDrawer
	debug_drawer.name = "ForceDebugDrawer"
	boat.add_child(debug_drawer)

	_create_player_camera(boat)
	return boat


func _create_hull(boat: Node3D) -> void:
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = Vector3(ILCADimensionsScript.HULL_BEAM_M, 0.52, HULL_LENGTH)
	collision.shape = shape
	collision.position = Vector3(0.0, -0.08, HULL_CENTER_Z)
	boat.add_child(collision)

	if USE_EXTERNAL_HULL_MODEL and _create_external_hull_model(boat):
		return

	var hull := MeshInstance3D.new()
	hull.name = "HullMesh"
	hull.mesh = _create_smooth_hull_mesh()
	var hull_material := _make_material(HULL_SKY_BLUE, 0.92)
	hull_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	hull.material_override = hull_material
	boat.add_child(hull)

	var nonskid_material := _make_material(HULL_SKY_BLUE, 0.98)
	_add_mesh_instance(boat, "PortSideDeckNonskid", _create_deck_panel_mesh(-1.0), nonskid_material)
	_add_mesh_instance(boat, "StarboardSideDeckNonskid", _create_deck_panel_mesh(1.0), nonskid_material)
	_add_mesh_instance(boat, "ForedeckNonskid", _create_foredeck_panel_mesh(), nonskid_material)

	var cockpit_wall_material := _make_material(HULL_SKY_BLUE, 0.94)
	cockpit_wall_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_add_mesh_instance(boat, "CockpitRecessWalls", _create_cockpit_recess_mesh(), cockpit_wall_material)
	_add_mesh_instance(boat, "CockpitDeckFlange", _create_cockpit_flange_mesh(), cockpit_wall_material)

	var cockpit_floor_material := _make_material(HULL_SKY_BLUE, 0.98)
	cockpit_floor_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_add_mesh_instance(boat, "CockpitFloor", _create_cockpit_floor_mesh(), cockpit_floor_material)

	var coaming_material := _make_material(HULL_SKY_BLUE, 0.92)
	var coaming_half_width: float = COCKPIT_RIM_HALF_WIDTH + 0.03
	var coaming_length: float = COCKPIT_AFT_Z - COCKPIT_FRONT_Z + 0.06
	var coaming_center_z: float = (COCKPIT_FRONT_Z + COCKPIT_AFT_Z) * 0.5
	_add_rod_z_mesh(boat, "CockpitLeftCoaming", coaming_length, 0.018, Vector3(-coaming_half_width, 0.19, coaming_center_z), coaming_material)
	_add_rod_z_mesh(boat, "CockpitRightCoaming", coaming_length, 0.018, Vector3(coaming_half_width, 0.19, coaming_center_z), coaming_material)
	_add_rod_x_mesh(boat, "CockpitFrontCoaming", coaming_half_width * 2.0, 0.018, Vector3(0.0, 0.195, COCKPIT_FRONT_Z), coaming_material)
	_add_rod_x_mesh(boat, "CockpitBackCoaming", coaming_half_width * 2.0, 0.018, Vector3(0.0, 0.19, COCKPIT_AFT_Z), coaming_material)


func _create_external_hull_model(boat: Node3D) -> bool:
	var gltf_document := GLTFDocument.new()
	var gltf_state := GLTFState.new()
	var error: Error = gltf_document.append_from_file(EXTERNAL_HULL_MODEL_PATH, gltf_state)
	if error != OK:
		push_warning("Could not load external hull model: %s" % EXTERNAL_HULL_MODEL_PATH)
		return false

	var model := gltf_document.generate_scene(gltf_state) as Node3D
	if model == null:
		push_warning("External hull model root is not Node3D: %s" % EXTERNAL_HULL_MODEL_PATH)
		return false

	model.name = "ExternalHullModel"
	boat.add_child(model)
	_hide_external_model_dynamic_parts(model)
	_apply_external_hull_material(model)
	_fit_external_hull_model(model)
	return true


func _hide_external_model_dynamic_parts(model: Node3D) -> void:
	var hidden_names := {
		"Daggerboard_Centerboard": true,
		"Rudder_Blade": true,
		"Rudder_Head": true,
		"Tiller": true,
		"Tiller_Extension": true,
		"Lower_Mast_Section": true,
		"Upper_Mast_Section": true,
		"Boom": true,
		"Sail": true,
		"Hiking_Strap": true,
		"Mainsheet_Block_Assembly": true,
		"root.2": true,
		"root.3": true,
		"root.4": true
	}
	_hide_external_nodes_by_name_or_shape(model, hidden_names)


func _apply_external_hull_material(model: Node3D) -> void:
	var hull_material := _make_material(HULL_SKY_BLUE, 0.97)
	hull_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_apply_external_material_recursive(model, hull_material)


func _hide_external_nodes_by_name_or_shape(node: Node, hidden_names: Dictionary) -> void:
	var node3d := node as Node3D
	var mesh_instance := node as MeshInstance3D
	if node3d != null and (hidden_names.has(node.name) or _is_external_hull_corner_mesh(mesh_instance)):
		node3d.visible = false
		if mesh_instance != null:
			mesh_instance.mesh = null
		return

	for child in node.get_children():
		_hide_external_nodes_by_name_or_shape(child, hidden_names)


func _is_external_hull_corner_mesh(mesh_instance: MeshInstance3D) -> bool:
	if mesh_instance == null or mesh_instance.mesh == null:
		return false

	var aabb: AABB = mesh_instance.mesh.get_aabb()
	var center: Vector3 = aabb.get_center()
	var size: Vector3 = aabb.size
	return absf(center.x) > 0.18 and center.y > 0.12 and center.z > 0.12 and size.x < 0.18 and size.z < 0.18


func _apply_external_material_recursive(node: Node, material: Material) -> void:
	var mesh_instance := node as MeshInstance3D
	if mesh_instance != null:
		mesh_instance.material_override = material

	for child in node.get_children():
		_apply_external_material_recursive(child, material)


func _fit_external_hull_model(model: Node3D) -> void:
	var bounds_data: Dictionary = {}
	_collect_external_model_bounds(model, model, Transform3D.IDENTITY, bounds_data)
	if not bounds_data.has("min") or not bounds_data.has("max"):
		return

	var bounds_min: Vector3 = bounds_data["min"]
	var bounds_max: Vector3 = bounds_data["max"]
	var bounds_size: Vector3 = bounds_max - bounds_min
	if bounds_size.length_squared() <= 0.000001:
		return

	var bounds_center: Vector3 = (bounds_min + bounds_max) * 0.5
	var blender_oriented: bool = bounds_size.x > bounds_size.z * 1.25 and bounds_size.y > bounds_size.z * 1.1
	if blender_oriented:
		var scale_factor: float = HULL_LENGTH / bounds_size.x * EXTERNAL_HULL_MODEL_SCALE_MULTIPLIER
		var forward_sign: float = -1.0 if EXTERNAL_HULL_MODEL_FLIP_FORWARD else 1.0
		@warning_ignore("shadowed_variable_base_class")
		var basis := Basis(
			Vector3(0.0, 0.0, scale_factor * forward_sign),
			Vector3(scale_factor * forward_sign, 0.0, 0.0),
			Vector3(0.0, -scale_factor, 0.0)
		)
		var origin := Vector3(
			-bounds_center.y * scale_factor * forward_sign,
			EXTERNAL_HULL_MODEL_BASE_Y + bounds_max.z * scale_factor,
			-bounds_center.x * scale_factor * forward_sign
		)
		model.transform = Transform3D(basis, origin)
	else:
		var scale_factor: float = HULL_LENGTH / bounds_size.z * EXTERNAL_HULL_MODEL_SCALE_MULTIPLIER
		var x_basis: float = -scale_factor if EXTERNAL_HULL_MODEL_FLIP_FORWARD else scale_factor
		var x_origin: float = bounds_center.x * scale_factor if EXTERNAL_HULL_MODEL_FLIP_FORWARD else -bounds_center.x * scale_factor
		var z_basis: float = -scale_factor if EXTERNAL_HULL_MODEL_FLIP_FORWARD else scale_factor
		var z_origin: float = bounds_center.z * scale_factor if EXTERNAL_HULL_MODEL_FLIP_FORWARD else -bounds_center.z * scale_factor
		model.transform = Transform3D(
			Basis(
				Vector3(x_basis, 0.0, 0.0),
				Vector3(0.0, scale_factor, 0.0),
				Vector3(0.0, 0.0, z_basis)
			),
			Vector3(
				x_origin,
				EXTERNAL_HULL_MODEL_BASE_Y - bounds_min.y * scale_factor,
				z_origin
			)
		)


func _collect_external_model_bounds(
	root_model: Node3D,
	node: Node,
	local_transform: Transform3D,
	bounds_data: Dictionary
) -> void:
	var node_transform := local_transform
	var node3d := node as Node3D
	if node3d != null and node3d != root_model and not node3d.visible:
		return
	if node3d != null and node3d != root_model:
		node_transform = local_transform * node3d.transform

	var mesh_instance := node as MeshInstance3D
	if mesh_instance != null and mesh_instance.mesh != null:
		var aabb: AABB = mesh_instance.mesh.get_aabb()
		for x_index in range(2):
			for y_index in range(2):
				for z_index in range(2):
					var corner := aabb.position + Vector3(
						aabb.size.x if x_index == 1 else 0.0,
						aabb.size.y if y_index == 1 else 0.0,
						aabb.size.z if z_index == 1 else 0.0
					)
					var point: Vector3 = node_transform * corner
					if not bounds_data.has("min"):
						bounds_data["min"] = point
						bounds_data["max"] = point
					else:
						var current_min: Vector3 = bounds_data["min"]
						var current_max: Vector3 = bounds_data["max"]
						bounds_data["min"] = Vector3(
							minf(current_min.x, point.x),
							minf(current_min.y, point.y),
							minf(current_min.z, point.z)
						)
						bounds_data["max"] = Vector3(
							maxf(current_max.x, point.x),
							maxf(current_max.y, point.y),
							maxf(current_max.z, point.z)
						)

	for child in node.get_children():
		_collect_external_model_bounds(root_model, child, node_transform, bounds_data)


func _create_control_points(boat: Node3D) -> void:
	var points := Node3D.new()
	points.name = "ControlPoints"
	boat.add_child(points)
	_add_marker(points, "SailForcePoint", Vector3(0.0, 2.56, ILCADimensionsScript.SAIL_FORCE_Z_M))
	_add_marker(points, "HullDragPoint", Vector3(0.0, -0.16, 0.12))
	_add_marker(points, "CenterOfBuoyancy", Vector3(0.0, -0.24, 0.1))
	_add_marker(points, "DaggerboardForcePoint", Vector3(0.0, -0.48, ILCADimensionsScript.DAGGERBOARD_Z_M))
	_add_marker(points, "RudderForcePoint", Vector3(0.0, ILCADimensionsScript.RUDDER_ROOT_Y_M, RUDDER_Z))


func _create_sail_rig(boat: Node3D) -> void:
	var rig := SailRigScript.new() as SailRig
	rig.name = "SailRig"
	rig.position = Vector3(0.0, 0.28, ILCADimensionsScript.MAST_Z_M)
	boat.add_child(rig)

	var mast := MeshInstance3D.new()
	mast.name = "Mast"
	var mast_mesh := CylinderMesh.new()
	mast_mesh.height = ILCADimensionsScript.MAST_HEIGHT_M
	mast_mesh.top_radius = 0.035
	mast_mesh.bottom_radius = 0.045
	mast_mesh.radial_segments = 32
	mast_mesh.rings = 8
	mast.mesh = mast_mesh
	mast.position = Vector3(0.0, ILCADimensionsScript.MAST_CENTER_LOCAL_Y_M, 0.0)
	mast.material_override = _make_material(Color(0.78, 0.78, 0.72), 0.42, 0.1)
	rig.add_child(mast)

	var boom_pivot := Node3D.new()
	boom_pivot.name = "BoomPivot"
	boom_pivot.position = Vector3(0.0, ILCADimensionsScript.BOOM_LOCAL_Y_M, 0.0)
	rig.add_child(boom_pivot)

	var boom := MeshInstance3D.new()
	boom.name = "Boom"
	boom.mesh = _create_rod_z_mesh(ILCADimensionsScript.BOOM_LENGTH_M, ILCADimensionsScript.BOOM_RADIUS_M, 18)
	boom.position = Vector3(0.0, 0.0, ILCADimensionsScript.BOOM_LENGTH_M * 0.5)
	boom.rotation = Vector3.ZERO
	boom.material_override = _make_material(Color(0.86, 0.86, 0.78), 0.46, 0.08)
	boom_pivot.add_child(boom)

	var sail := SailVisualScript.new() as SailVisual
	sail.name = "SailVisual"
	sail.luff_length_m = ILCADimensionsScript.SAIL_LUFF_LENGTH_M
	sail.boom_length_m = ILCADimensionsScript.BOOM_LENGTH_M
	sail.position = Vector3(0.0, ILCADimensionsScript.SAIL_LOCAL_Y_M, 0.0)
	rig.add_child(sail)


func _create_daggerboard(boat: Node3D) -> void:
	var board := DaggerboardScript.new() as Daggerboard
	board.name = "Daggerboard"
	board.position = Vector3(0.0, -0.48, ILCADimensionsScript.DAGGERBOARD_Z_M)
	boat.add_child(board)

	var blade := MeshInstance3D.new()
	blade.name = "Blade"
	blade.mesh = _create_foil_blade_mesh(
		ILCADimensionsScript.DAGGERBOARD_THICKNESS_M,
		ILCADimensionsScript.DAGGERBOARD_VISIBLE_HEIGHT_M,
		ILCADimensionsScript.DAGGERBOARD_CHORD_M
	)
	blade.position = Vector3(0.0, -0.22, 0.0)
	blade.material_override = _make_material(Color(0.1, 0.12, 0.13), 0.72)
	board.add_child(blade)


func _create_rudder(boat: Node3D) -> void:
	var rudder := RudderScript.new() as Rudder
	rudder.name = "Rudder"
	rudder.position = Vector3(0.0, ILCADimensionsScript.RUDDER_ROOT_Y_M, RUDDER_Z)
	boat.add_child(rudder)

	var bracket := MeshInstance3D.new()
	bracket.name = "TransomBracket"
	var bracket_mesh := BoxMesh.new()
	bracket_mesh.size = Vector3(0.14, 0.075, 0.018)
	bracket.mesh = bracket_mesh
	bracket.position = Vector3(0.0, 0.34, -0.03)
	bracket.material_override = _make_material(Color(0.005, 0.007, 0.008), 0.38, 0.15)
	rudder.add_child(bracket)

	var pivot := Node3D.new()
	pivot.name = "RudderPivot"
	pivot.position = Vector3(0.0, 0.43, 0.0)
	rudder.add_child(pivot)

	var stock := MeshInstance3D.new()
	stock.name = "RudderStock"
	var stock_mesh := BoxMesh.new()
	stock_mesh.size = Vector3(0.072, 0.024, 0.064)
	stock.mesh = stock_mesh
	stock.position = Vector3(0.0, 0.0, -0.01)
	stock.material_override = _make_material(Color(0.005, 0.007, 0.008), 0.38, 0.15)
	pivot.add_child(stock)

	var blade := MeshInstance3D.new()
	blade.name = "Blade"
	blade.mesh = _create_rudder_blade_mesh(
		ILCADimensionsScript.RUDDER_BLADE_THICKNESS_M * 0.55,
		ILCADimensionsScript.RUDDER_BLADE_HEIGHT_M * 0.86,
		ILCADimensionsScript.RUDDER_BLADE_CHORD_M * 0.78
	)
	blade.position = Vector3(0.0, -0.48, 0.055)
	var blade_material := _make_material(Color(0.04, 0.055, 0.065), 0.78)
	blade_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	blade.material_override = blade_material
	pivot.add_child(blade)

	var tiller := MeshInstance3D.new()
	tiller.name = "MainTiller"
	var tiller_mesh := BoxMesh.new()
	tiller_mesh.size = Vector3(
		ILCADimensionsScript.MAIN_TILLER_WIDTH_M,
		0.03,
		ILCADimensionsScript.MAIN_TILLER_LENGTH_M
	)
	tiller.mesh = tiller_mesh
	tiller.position = Vector3(
		0.0,
		ILCADimensionsScript.MAIN_TILLER_LOCAL_Y_M,
		ILCADimensionsScript.MAIN_TILLER_CENTER_Z_M
	)
	tiller.material_override = _make_material(Color(0.004, 0.005, 0.006), 0.32, 0.2)
	pivot.add_child(tiller)

	var joint_pad_material := _make_material(Color(0.004, 0.005, 0.006), 0.32, 0.2)
	_add_box_mesh(
		pivot,
		"TillerJointPad",
		Vector3(
			ILCADimensionsScript.MAIN_TILLER_WIDTH_M * 0.9,
			ILCADimensionsScript.TILLER_JOINT_PAD_HEIGHT_M,
			ILCADimensionsScript.TILLER_JOINT_PAD_LENGTH_M
		),
		Vector3(
			0.0,
			ILCADimensionsScript.MAIN_TILLER_LOCAL_Y_M + 0.015 + ILCADimensionsScript.TILLER_JOINT_PAD_HEIGHT_M * 0.5,
			ILCADimensionsScript.TILLER_EXTENSION_ATTACH_Z_M
		),
		joint_pad_material
	)

	var extension_root := Node3D.new()
	extension_root.name = "TillerExtensionRoot"
	rudder.add_child(extension_root)

	var extension := MeshInstance3D.new()
	extension.name = "TillerExtension"
	extension.mesh = _create_rod_z_mesh(
		ILCADimensionsScript.TILLER_EXTENSION_LENGTH_M,
		ILCADimensionsScript.TILLER_EXTENSION_RADIUS_M,
		18
	)
	extension.position = Vector3.ZERO
	extension.material_override = _make_material(Color(0.004, 0.005, 0.006), 0.32, 0.2)
	extension_root.add_child(extension)

	var extension_cap := MeshInstance3D.new()
	extension_cap.name = "TillerExtensionHandEndCap"
	extension_cap.mesh = _create_rod_z_mesh(
		ILCADimensionsScript.TILLER_EXTENSION_END_CAP_LENGTH_M,
		ILCADimensionsScript.TILLER_EXTENSION_RADIUS_M,
		18
	)
	extension_cap.position = Vector3(
		0.0,
		0.0,
		-(ILCADimensionsScript.TILLER_EXTENSION_LENGTH_M + ILCADimensionsScript.TILLER_EXTENSION_END_CAP_LENGTH_M) * 0.5
	)
	extension_cap.material_override = extension.material_override
	extension_root.add_child(extension_cap)


func _create_player_camera(boat: Node3D) -> void:
	var seat := Node3D.new()
	seat.name = "PlayerSeat"
	seat.position = Vector3(-0.45, ILCADimensionsScript.PLAYER_SEAT_LOCAL_Y_M, ILCADimensionsScript.CREW_SEAT_Z_M)
	boat.add_child(seat)

	var camera := FirstPersonCameraScript.new() as FirstPersonCamera
	camera.name = "Camera3D"
	camera.fov = 78.0
	camera.near = 0.03
	camera.far = 1200.0
	camera.position = Vector3(0.0, ILCADimensionsScript.PLAYER_CAMERA_LOCAL_Y_M, 0.0)
	seat.add_child(camera)


func _create_smooth_hull_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var station_count := 40
	var arc_segments := 22
	var deck_segments := 30
	var z_min: float = HULL_BOW_Z
	var z_max: float = HULL_STERN_Z

	for station in range(station_count - 1):
		var z0: float = lerpf(z_min, z_max, float(station) / float(station_count - 1))
		var z1: float = lerpf(z_min, z_max, float(station + 1) / float(station_count - 1))
		for arc in range(arc_segments):
			var t0: float = float(arc) / float(arc_segments)
			var t1: float = float(arc + 1) / float(arc_segments)
			_add_mesh_quad(
				st,
				_hull_outer_point(z0, t0),
				_hull_outer_point(z1, t0),
				_hull_outer_point(z1, t1),
				_hull_outer_point(z0, t1)
			)

	for station in range(station_count - 1):
		var z0: float = lerpf(z_min, z_max, float(station) / float(station_count - 1))
		var z1: float = lerpf(z_min, z_max, float(station + 1) / float(station_count - 1))
		for deck in range(deck_segments):
			var x0: float = float(deck) / float(deck_segments)
			var x1: float = float(deck + 1) / float(deck_segments)
			var z_mid: float = (z0 + z1) * 0.5
			var x_mid_norm: float = (x0 + x1) - 1.0
			var x_mid: float = _hull_half_width_at_z(z_mid) * 0.94 * x_mid_norm
			if _is_cockpit_cutout(x_mid, z_mid):
				continue
			_add_mesh_quad(
				st,
				_hull_deck_point(z0, x0),
				_hull_deck_point(z0, x1),
				_hull_deck_point(z1, x1),
				_hull_deck_point(z1, x0)
			)

	var stern_center := Vector3(0.0, -0.08, z_max)
	for arc in range(arc_segments):
		var cap_t0: float = float(arc) / float(arc_segments)
		var cap_t1: float = float(arc + 1) / float(arc_segments)
		_add_mesh_triangle(st, stern_center, _hull_outer_point(z_max, cap_t0), _hull_outer_point(z_max, cap_t1))

	var bow_center := Vector3(0.0, _hull_deck_y_at_z(z_min) - 0.04, z_min)
	for arc in range(arc_segments):
		var cap_t0: float = float(arc) / float(arc_segments)
		var cap_t1: float = float(arc + 1) / float(arc_segments)
		_add_mesh_triangle(st, bow_center, _hull_outer_point(z_min, cap_t1), _hull_outer_point(z_min, cap_t0))

	st.generate_normals()
	return st.commit()


func _hull_half_width_at_z(z: float) -> float:
	var t: float = clampf((z - HULL_BOW_Z) / HULL_LENGTH, 0.0, 1.0)
	var bow_factor: float = smoothstep(0.0, 0.46, t)
	var transom_factor: float = ILCADimensionsScript.TRANSOM_WIDTH_M / ILCADimensionsScript.HULL_BEAM_M
	var stern_factor: float = lerpf(1.0, transom_factor, smoothstep(0.64, 1.0, t))
	return maxf(0.006, HULL_MAX_HALF_WIDTH * bow_factor * stern_factor)


func _hull_deck_y_at_z(z: float) -> float:
	var t: float = clampf((z - HULL_BOW_Z) / HULL_LENGTH, 0.0, 1.0)
	var bow_sheer: float = (1.0 - smoothstep(0.0, 0.28, t)) * 0.035
	return 0.17 + bow_sheer - smoothstep(0.78, 1.0, t) * 0.035


func _hull_keel_y_at_z(z: float) -> float:
	var t: float = clampf((z - HULL_BOW_Z) / HULL_LENGTH, 0.0, 1.0)
	var bow_lift: float = (1.0 - smoothstep(0.0, 0.2, t)) * 0.14
	var stern_lift: float = smoothstep(0.8, 1.0, t) * 0.07
	return -0.48 + bow_lift + stern_lift


func _hull_outer_point(z: float, arc_t: float) -> Vector3:
	var half_width: float = _hull_half_width_at_z(z)
	var deck_y: float = _hull_deck_y_at_z(z)
	var keel_y: float = _hull_keel_y_at_z(z)
	var angle: float = arc_t * PI
	var side_amount: float = cos(angle)
	var height_amount: float = pow(absf(side_amount), 0.64)
	return Vector3(half_width * side_amount, lerpf(keel_y, deck_y, height_amount), z)


func _hull_deck_point(z: float, x_t: float) -> Vector3:
	var half_width: float = _hull_half_width_at_z(z) * 0.94
	var x_norm: float = x_t * 2.0 - 1.0
	var crown: float = (1.0 - pow(absf(x_norm), 1.8)) * 0.045
	return Vector3(half_width * x_norm, _hull_deck_y_at_z(z) + crown, z)


func _is_cockpit_cutout(x: float, z: float) -> bool:
	return absf(x) < COCKPIT_CUTOUT_HALF_WIDTH and z > COCKPIT_CUTOUT_FRONT_Z and z < COCKPIT_CUTOUT_AFT_Z


func _deck_point_from_x(z: float, x: float, lift: float = 0.0) -> Vector3:
	var half_width: float = _hull_half_width_at_z(z) * 0.94
	var clamped_x: float = clampf(x, -half_width, half_width)
	var x_norm: float = clamped_x / maxf(half_width, 0.001)
	var crown: float = (1.0 - pow(absf(x_norm), 1.8)) * 0.045
	return Vector3(clamped_x, _hull_deck_y_at_z(z) + crown + lift, z)


func _create_deck_panel_mesh(side: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var station_count := 18
	var z_min := COCKPIT_FRONT_Z - 0.05
	var z_max := COCKPIT_AFT_Z - 0.08
	for station in range(station_count - 1):
		var z0: float = lerpf(z_min, z_max, float(station) / float(station_count - 1))
		var z1: float = lerpf(z_min, z_max, float(station + 1) / float(station_count - 1))
		var inner0: float = side * (COCKPIT_RIM_HALF_WIDTH + 0.045)
		var inner1: float = side * (COCKPIT_RIM_HALF_WIDTH + 0.045)
		var outer0: float = side * minf(_hull_half_width_at_z(z0) * 0.88, HULL_MAX_HALF_WIDTH * 0.9)
		var outer1: float = side * minf(_hull_half_width_at_z(z1) * 0.88, HULL_MAX_HALF_WIDTH * 0.9)
		_add_mesh_quad(
			st,
			_deck_point_from_x(z0, inner0, 0.008),
			_deck_point_from_x(z1, inner1, 0.008),
			_deck_point_from_x(z1, outer1, 0.008),
			_deck_point_from_x(z0, outer0, 0.008)
		)

	st.generate_normals()
	return st.commit()


func _create_foredeck_panel_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var station_count := 16
	var z_min := HULL_BOW_Z + 0.48
	var z_max := ILCADimensionsScript.MAST_Z_M - 0.16
	for station in range(station_count - 1):
		var z0: float = lerpf(z_min, z_max, float(station) / float(station_count - 1))
		var z1: float = lerpf(z_min, z_max, float(station + 1) / float(station_count - 1))
		var half0: float = minf(_hull_half_width_at_z(z0) * 0.5, HULL_MAX_HALF_WIDTH * 0.48)
		var half1: float = minf(_hull_half_width_at_z(z1) * 0.5, HULL_MAX_HALF_WIDTH * 0.48)
		_add_mesh_quad(
			st,
			_deck_point_from_x(z0, -half0, 0.009),
			_deck_point_from_x(z0, half0, 0.009),
			_deck_point_from_x(z1, half1, 0.009),
			_deck_point_from_x(z1, -half1, 0.009)
		)

	st.generate_normals()
	return st.commit()


func _create_hull_side_stripe_mesh(side: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var station_count := 36
	var z_min: float = HULL_BOW_Z + 0.28
	var z_max: float = HULL_STERN_Z - 0.09
	for station in range(station_count - 1):
		var z0: float = lerpf(z_min, z_max, float(station) / float(station_count - 1))
		var z1: float = lerpf(z_min, z_max, float(station + 1) / float(station_count - 1))
		_add_mesh_quad(
			st,
			_hull_side_stripe_point(side, z0, 0.0),
			_hull_side_stripe_point(side, z1, 0.0),
			_hull_side_stripe_point(side, z1, 1.0),
			_hull_side_stripe_point(side, z0, 1.0)
		)

	st.generate_normals()
	return st.commit()


func _hull_side_stripe_point(side: float, z: float, v: float) -> Vector3:
	var half_width: float = _hull_half_width_at_z(z)
	var y: float = _hull_deck_y_at_z(z) - lerpf(0.155, 0.205, v)
	var width_factor: float = lerpf(0.986, 0.955, v)
	return Vector3(side * half_width * width_factor + side * 0.01, y, z)


func _create_cockpit_recess_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var z_segments := 20
	var x_segments := 12
	var z_min: float = COCKPIT_FRONT_Z
	var z_max: float = COCKPIT_AFT_Z
	var rim_half_width: float = COCKPIT_RIM_HALF_WIDTH
	var floor_half_width: float = COCKPIT_FLOOR_HALF_WIDTH

	for side_index in range(2):
		var side: float = -1.0 if side_index == 0 else 1.0
		for station in range(z_segments):
			var z0: float = lerpf(z_min, z_max, float(station) / float(z_segments))
			var z1: float = lerpf(z_min, z_max, float(station + 1) / float(z_segments))
			_add_mesh_quad(
				st,
				_cockpit_rim_point(side * rim_half_width, z0),
				_cockpit_rim_point(side * rim_half_width, z1),
				_cockpit_floor_edge_point(side * floor_half_width, z1),
				_cockpit_floor_edge_point(side * floor_half_width, z0)
			)

	for end_index in range(2):
		var z: float = z_min if end_index == 0 else z_max
		for x_index in range(x_segments):
			var t0: float = float(x_index) / float(x_segments)
			var t1: float = float(x_index + 1) / float(x_segments)
			var rim_x0: float = lerpf(-rim_half_width, rim_half_width, t0)
			var rim_x1: float = lerpf(-rim_half_width, rim_half_width, t1)
			var floor_x0: float = lerpf(-floor_half_width, floor_half_width, t0)
			var floor_x1: float = lerpf(-floor_half_width, floor_half_width, t1)
			_add_mesh_quad(
				st,
				_cockpit_rim_point(rim_x0, z),
				_cockpit_floor_edge_point(floor_x0, z),
				_cockpit_floor_edge_point(floor_x1, z),
				_cockpit_rim_point(rim_x1, z)
			)

	st.generate_normals()
	return st.commit()


func _create_cockpit_flange_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var side_segments := 18
	var cross_segments := 12
	var inner_half_width: float = COCKPIT_CUTOUT_HALF_WIDTH - 0.012
	var outer_half_width: float = COCKPIT_RIM_HALF_WIDTH + 0.045
	var front_inner_z: float = COCKPIT_CUTOUT_FRONT_Z + 0.012
	var aft_inner_z: float = COCKPIT_CUTOUT_AFT_Z - 0.012

	for side_index in range(2):
		var side: float = -1.0 if side_index == 0 else 1.0
		for station in range(side_segments):
			var z0: float = lerpf(front_inner_z, aft_inner_z, float(station) / float(side_segments))
			var z1: float = lerpf(front_inner_z, aft_inner_z, float(station + 1) / float(side_segments))
			_add_mesh_quad(
				st,
				_deck_point_from_x(z0, side * inner_half_width, 0.019),
				_deck_point_from_x(z1, side * inner_half_width, 0.019),
				_deck_point_from_x(z1, side * outer_half_width, 0.019),
				_deck_point_from_x(z0, side * outer_half_width, 0.019)
			)

	for z_pair in [[COCKPIT_FRONT_Z, front_inner_z], [aft_inner_z, COCKPIT_AFT_Z]]:
		var z0: float = z_pair[0]
		var z1: float = z_pair[1]
		for x_index in range(cross_segments):
			var x0: float = lerpf(-outer_half_width, outer_half_width, float(x_index) / float(cross_segments))
			var x1: float = lerpf(-outer_half_width, outer_half_width, float(x_index + 1) / float(cross_segments))
			_add_mesh_quad(
				st,
				_deck_point_from_x(z0, x0, 0.02),
				_deck_point_from_x(z0, x1, 0.02),
				_deck_point_from_x(z1, x1, 0.02),
				_deck_point_from_x(z1, x0, 0.02)
			)

	st.generate_normals()
	return st.commit()


func _create_cockpit_floor_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var x_segments := 12
	var z_segments := 22
	var half_width: float = COCKPIT_FLOOR_HALF_WIDTH
	var z_min: float = COCKPIT_FRONT_Z
	var z_max: float = COCKPIT_AFT_Z
	for z_index in range(z_segments):
		var z0: float = lerpf(z_min, z_max, float(z_index) / float(z_segments))
		var z1: float = lerpf(z_min, z_max, float(z_index + 1) / float(z_segments))
		for x_index in range(x_segments):
			var x0: float = lerpf(-half_width, half_width, float(x_index) / float(x_segments))
			var x1: float = lerpf(-half_width, half_width, float(x_index + 1) / float(x_segments))
			_add_mesh_quad(
				st,
				_cockpit_floor_point(x0, z0),
				_cockpit_floor_point(x1, z0),
				_cockpit_floor_point(x1, z1),
				_cockpit_floor_point(x0, z1)
			)

	st.generate_normals()
	return st.commit()


func _cockpit_rim_point(x: float, z: float) -> Vector3:
	return _deck_point_from_x(z, x, 0.012)


func _cockpit_floor_edge_point(x: float, z: float) -> Vector3:
	var point: Vector3 = _cockpit_floor_point(x, z)
	point.y += 0.018
	return point


func _cockpit_floor_point(x: float, z: float) -> Vector3:
	var side_lift: float = pow(absf(x) / COCKPIT_FLOOR_HALF_WIDTH, 2.0) * 0.025
	var front_lift: float = 1.0 - smoothstep(COCKPIT_FRONT_Z, COCKPIT_FRONT_Z + 0.18, z)
	var aft_lift: float = smoothstep(COCKPIT_AFT_Z - 0.18, COCKPIT_AFT_Z, z)
	var end_lift: float = 0.012 * maxf(front_lift, aft_lift)
	var center_trough: float = (1.0 - clampf(absf(x) / COCKPIT_FLOOR_HALF_WIDTH, 0.0, 1.0)) * 0.014
	return Vector3(x, -0.135 + side_lift + end_lift - center_trough, z)


func _create_hull_rail_mesh(side: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var station_count := 24
	var ring_segments := 10
	var radius := 0.025
	var z_min: float = HULL_BOW_Z + 0.08
	var z_max: float = HULL_STERN_Z - 0.01
	for station in range(station_count - 1):
		var z0: float = lerpf(z_min, z_max, float(station) / float(station_count - 1))
		var z1: float = lerpf(z_min, z_max, float(station + 1) / float(station_count - 1))
		for ring in range(ring_segments):
			var a0: float = TAU * float(ring) / float(ring_segments)
			var a1: float = TAU * float(ring + 1) / float(ring_segments)
			_add_mesh_quad(
				st,
				_hull_rail_point(side, z0, a0, radius),
				_hull_rail_point(side, z1, a0, radius),
				_hull_rail_point(side, z1, a1, radius),
				_hull_rail_point(side, z0, a1, radius)
			)

	st.generate_normals()
	return st.commit()


func _hull_rail_point(side: float, z: float, angle: float, radius: float) -> Vector3:
	var x_center: float = side * (_hull_half_width_at_z(z) + 0.018)
	var y_center: float = _hull_deck_y_at_z(z) - 0.012
	return Vector3(x_center + side * cos(angle) * radius, y_center + sin(angle) * radius, z)


func _create_foil_blade_mesh(thickness: float, height: float, chord: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var height_segments := 10
	var ring_segments := 18
	for section in range(height_segments):
		var t0: float = float(section) / float(height_segments)
		var t1: float = float(section + 1) / float(height_segments)
		for ring in range(ring_segments):
			var a0: float = TAU * float(ring) / float(ring_segments)
			var a1: float = TAU * float(ring + 1) / float(ring_segments)
			_add_mesh_quad(
				st,
				_foil_blade_point(thickness, height, chord, t0, a0),
				_foil_blade_point(thickness, height, chord, t1, a0),
				_foil_blade_point(thickness, height, chord, t1, a1),
				_foil_blade_point(thickness, height, chord, t0, a1)
			)

	var top_center := Vector3(0.0, height * 0.5, 0.0)
	var bottom_center := Vector3(0.0, -height * 0.5, 0.0)
	for ring in range(ring_segments):
		var a0: float = TAU * float(ring) / float(ring_segments)
		var a1: float = TAU * float(ring + 1) / float(ring_segments)
		_add_mesh_triangle(st, top_center, _foil_blade_point(thickness, height, chord, 0.0, a1), _foil_blade_point(thickness, height, chord, 0.0, a0))
		_add_mesh_triangle(st, bottom_center, _foil_blade_point(thickness, height, chord, 1.0, a0), _foil_blade_point(thickness, height, chord, 1.0, a1))

	st.generate_normals()
	return st.commit()


func _foil_blade_point(thickness: float, height: float, chord: float, t: float, angle: float) -> Vector3:
	var taper: float = lerpf(1.0, 0.52, smoothstep(0.48, 1.0, t))
	var y: float = height * 0.5 - height * t
	var x: float = cos(angle) * thickness * 0.5 * taper
	var z: float = sin(angle) * chord * 0.5 * taper
	return Vector3(x, y, z)


func _create_rudder_blade_mesh(thickness: float, height: float, chord: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_thickness: float = thickness * 0.5
	var top_y: float = height * 0.5
	var bottom_y: float = -height * 0.5
	var outline: Array[Vector2] = [
		Vector2(-chord * 0.46, top_y - 0.02),
		Vector2(chord * 0.43, top_y - 0.055),
		Vector2(chord * 0.48, bottom_y + 0.18),
		Vector2(chord * 0.18, bottom_y + 0.01),
		Vector2(-chord * 0.31, bottom_y + 0.055),
		Vector2(-chord * 0.52, top_y - 0.24)
	]

	var front_points: Array[Vector3] = []
	var back_points: Array[Vector3] = []
	for point in outline:
		front_points.append(Vector3(-half_thickness, point.y, point.x))
		back_points.append(Vector3(half_thickness, point.y, point.x))

	for index in range(1, outline.size() - 1):
		_add_mesh_triangle(st, front_points[0], front_points[index], front_points[index + 1])
		_add_mesh_triangle(st, back_points[0], back_points[index + 1], back_points[index])

	for index in range(outline.size()):
		var next_index: int = (index + 1) % outline.size()
		_add_mesh_quad(
			st,
			front_points[index],
			front_points[next_index],
			back_points[next_index],
			back_points[index]
		)

	st.generate_normals()
	return st.commit()


func _create_rod_z_mesh(length: float, radius: float, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var z0: float = -length * 0.5
	var z1: float = length * 0.5
	for index in range(segments):
		var a0: float = TAU * float(index) / float(segments)
		var a1: float = TAU * float(index + 1) / float(segments)
		var p00 := Vector3(cos(a0) * radius, sin(a0) * radius, z0)
		var p01 := Vector3(cos(a1) * radius, sin(a1) * radius, z0)
		var p10 := Vector3(cos(a0) * radius, sin(a0) * radius, z1)
		var p11 := Vector3(cos(a1) * radius, sin(a1) * radius, z1)
		_add_mesh_quad(st, p00, p10, p11, p01)
		_add_mesh_triangle(st, Vector3(0.0, 0.0, z0), p01, p00)
		_add_mesh_triangle(st, Vector3(0.0, 0.0, z1), p10, p11)

	st.generate_normals()
	return st.commit()


func _create_rod_x_mesh(length: float, radius: float, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var x0: float = -length * 0.5
	var x1: float = length * 0.5
	for index in range(segments):
		var a0: float = TAU * float(index) / float(segments)
		var a1: float = TAU * float(index + 1) / float(segments)
		var p00 := Vector3(x0, cos(a0) * radius, sin(a0) * radius)
		var p01 := Vector3(x0, cos(a1) * radius, sin(a1) * radius)
		var p10 := Vector3(x1, cos(a0) * radius, sin(a0) * radius)
		var p11 := Vector3(x1, cos(a1) * radius, sin(a1) * radius)
		_add_mesh_quad(st, p00, p01, p11, p10)
		_add_mesh_triangle(st, Vector3(x0, 0.0, 0.0), p00, p01)
		_add_mesh_triangle(st, Vector3(x1, 0.0, 0.0), p11, p10)

	st.generate_normals()
	return st.commit()


func _add_mesh_instance(parent: Node, node_name: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	return mesh_instance


@warning_ignore("shadowed_variable_base_class")
func _add_rod_z_mesh(parent: Node, node_name: String, length: float, radius: float, position: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance := _add_mesh_instance(parent, node_name, _create_rod_z_mesh(length, radius, 14), material)
	mesh_instance.position = position
	return mesh_instance


@warning_ignore("shadowed_variable_base_class")
func _add_rod_x_mesh(parent: Node, node_name: String, length: float, radius: float, position: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance := _add_mesh_instance(parent, node_name, _create_rod_x_mesh(length, radius, 14), material)
	mesh_instance.position = position
	return mesh_instance


func _add_mesh_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_add_mesh_triangle(st, a, b, c)
	_add_mesh_triangle(st, a, c, d)


func _add_mesh_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


@warning_ignore("shadowed_variable_base_class")
func _add_box_mesh(parent: Node, node_name: String, size: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_instance.mesh = box_mesh
	mesh_instance.position = position
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	return mesh_instance


@warning_ignore("shadowed_variable_base_class")
func _add_drain_mesh(parent: Node, node_name: String, position: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var cylinder_mesh := CylinderMesh.new()
	cylinder_mesh.height = 0.008
	cylinder_mesh.top_radius = 0.042
	cylinder_mesh.bottom_radius = 0.042
	cylinder_mesh.radial_segments = 18
	mesh_instance.mesh = cylinder_mesh
	mesh_instance.position = position
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	return mesh_instance


@warning_ignore("shadowed_variable_base_class")
func _add_marker(parent: Node, name: String, position: Vector3) -> Marker3D:
	var marker := Marker3D.new()
	marker.name = name
	marker.position = position
	parent.add_child(marker)
	return marker


func _make_material(
	color: Color,
	roughness: float = 0.7,
	metallic: float = 0.0,
	alpha: bool = false
) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if alpha:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material
