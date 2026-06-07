class_name MainMenu
extends Node3D

const FREE_SAIL_SCENE := "res://scenes/main.tscn"
const BoatFactoryScript := preload("res://scripts/Main.gd")
const ILCADimensionsScript := preload("res://scripts/boat/ILCADimensions.gd")
const WaterSystemScript := preload("res://scripts/environment/WaterSystem.gd")
const OceanFFTSurfaceScript := preload("res://scripts/environment/OceanFFTSurface.gd")

var menu_font: SystemFont
var main_menu_panel: Control
var placeholder_panel: Control
var placeholder_title: Label
var placeholder_message: Label
var menu_water_system: WaterSystem
var menu_ocean_surface
var menu_boat: Node3D
var menu_boat_base_position := Vector3.ZERO
var menu_boat_base_yaw_degrees := 40.0
var menu_boat_float_offset := 0.48
var menu_boat_tilt_strength := 0.3
var menu_boat_max_tilt_degrees := 5.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	RenderingServer.set_default_clear_color(Color(0.56, 0.76, 0.94))
	menu_font = _make_menu_font()
	_create_environment()
	_create_ocean()
	_create_background_boat()
	_create_ui()


func _process(delta: float) -> void:
	_update_menu_boat_float(delta)


func _create_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "MenuSun"
	sun.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
	sun.light_energy = 1.15
	add_child(sun)

	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.56, 0.76, 0.94)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.82, 0.9, 0.96)
	environment.ambient_light_energy = 0.62
	world_environment.environment = environment
	add_child(world_environment)

	var camera := Camera3D.new()
	camera.name = "MenuCamera"
	camera.current = true
	camera.fov = 54.0
	camera.far = 1200.0
	camera.position = Vector3(0.0, 1.0, 5.0)
	camera.rotation_degrees = Vector3(-6.5, 0.0, 0.0)
	add_child(camera)


func _create_ocean() -> void:
	menu_water_system = WaterSystemScript.new() as WaterSystem
	menu_water_system.name = "MenuWaterSystem"
	menu_water_system.water_level = -0.24
	add_child(menu_water_system)

	menu_ocean_surface = OceanFFTSurfaceScript.new()
	menu_ocean_surface.name = "MenuOceanFFT"
	menu_ocean_surface.sea_level = menu_water_system.water_level
	menu_ocean_surface.fft_resolution = 128
	menu_ocean_surface.horizontal_dimension = 384
	menu_ocean_surface.lod_level = 4
	menu_ocean_surface.quad_size = 2048.0
	menu_ocean_surface.mesh_vertex_resolution = 128
	add_child(menu_ocean_surface)
	menu_water_system.ocean_surface_path = menu_water_system.get_path_to(menu_ocean_surface)


func _create_background_boat() -> void:
	var boat := Node3D.new()
	boat.name = "MenuILCA"
	boat.position = Vector3(2.15, 0.58, -4.3)
	boat.rotation_degrees = Vector3(0.0, 40.0, 0.0)
	boat.scale = Vector3.ONE
	add_child(boat)
	menu_boat = boat
	menu_boat_base_position = boat.position
	menu_boat_base_yaw_degrees = boat.rotation_degrees.y
	if menu_ocean_surface != null:
		menu_ocean_surface.follow_target_path = menu_ocean_surface.get_path_to(boat)

	var boat_factory := BoatFactoryScript.new()
	boat_factory._create_hull(boat)
	boat_factory._create_sail_rig(boat)
	boat_factory._create_daggerboard(boat)
	boat_factory._create_rudder(boat)
	boat_factory.free()
	_pose_menu_sail(boat)
	_style_menu_underwater_appendages(boat)
	_pose_menu_tiller_extension(boat)


func _update_menu_boat_float(delta: float) -> void:
	if menu_boat == null or menu_water_system == null:
		return

	var sample_position: Vector3 = menu_boat.global_position
	var water_height: float = menu_water_system.get_water_height(sample_position)
	var target_position: Vector3 = menu_boat.position
	target_position.x = menu_boat_base_position.x
	target_position.z = menu_boat_base_position.z
	target_position.y = water_height + menu_boat_float_offset
	menu_boat.position = menu_boat.position.lerp(target_position, clampf(delta * 4.0, 0.0, 1.0))

	var port_height: float = menu_water_system.get_water_height(sample_position + Vector3(-1.2, 0.0, 0.0))
	var starboard_height: float = menu_water_system.get_water_height(sample_position + Vector3(1.2, 0.0, 0.0))
	var bow_height: float = menu_water_system.get_water_height(sample_position + Vector3(0.0, 0.0, -1.2))
	var stern_height: float = menu_water_system.get_water_height(sample_position + Vector3(0.0, 0.0, 1.2))
	var target_roll: float = clampf((port_height - starboard_height) * menu_boat_tilt_strength, -deg_to_rad(menu_boat_max_tilt_degrees), deg_to_rad(menu_boat_max_tilt_degrees))
	var target_pitch: float = clampf((stern_height - bow_height) * menu_boat_tilt_strength, -deg_to_rad(menu_boat_max_tilt_degrees), deg_to_rad(menu_boat_max_tilt_degrees))
	menu_boat.rotation.x = lerpf(menu_boat.rotation.x, target_pitch, clampf(delta * 3.2, 0.0, 1.0))
	menu_boat.rotation.z = lerpf(menu_boat.rotation.z, target_roll, clampf(delta * 3.2, 0.0, 1.0))
	menu_boat.rotation.y = deg_to_rad(menu_boat_base_yaw_degrees)


func _create_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "MainMenuUI"
	canvas.layer = 10
	add_child(canvas)

	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(root)

	var title_block := VBoxContainer.new()
	title_block.name = "TitleBlock"
	title_block.anchor_left = 0.07
	title_block.anchor_top = 0.16
	title_block.anchor_right = 0.56
	title_block.anchor_bottom = 0.42
	title_block.add_theme_constant_override("separation", 10)
	root.add_child(title_block)

	var title := Label.new()
	title.text = "Saily"
	title.add_theme_font_override("font", menu_font)
	title.add_theme_font_size_override("font_size", 140)
	title.add_theme_color_override("font_color", Color(0.03, 0.08, 0.12))
	title.add_theme_color_override("font_shadow_color", Color(1.0, 1.0, 1.0, 0.42))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 2)
	title_block.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "ILCA 第一人称帆船模拟器"
	subtitle.add_theme_font_override("font", menu_font)
	subtitle.add_theme_font_size_override("font_size", 40)
	subtitle.add_theme_color_override("font_color", Color(0.04, 0.1, 0.15))
	title_block.add_child(subtitle)

	main_menu_panel = VBoxContainer.new()
	main_menu_panel.name = "MainButtons"
	main_menu_panel.anchor_left = 0.07
	main_menu_panel.anchor_top = 0.46
	main_menu_panel.anchor_right = 0.36
	main_menu_panel.anchor_bottom = 0.92
	main_menu_panel.add_theme_constant_override("separation", 20)
	root.add_child(main_menu_panel)

	main_menu_panel.add_child(_make_menu_button("自由航行", _on_free_sail_pressed))
	main_menu_panel.add_child(_make_menu_button("赛事", _on_races_pressed))
	main_menu_panel.add_child(_make_menu_button("设置", _on_settings_pressed))
	main_menu_panel.add_child(_make_menu_button("退出", _on_quit_pressed))

	placeholder_panel = VBoxContainer.new()
	placeholder_panel.name = "PlaceholderPanel"
	placeholder_panel.anchor_left = 0.07
	placeholder_panel.anchor_top = 0.48
	placeholder_panel.anchor_right = 0.42
	placeholder_panel.anchor_bottom = 0.82
	placeholder_panel.visible = false
	placeholder_panel.add_theme_constant_override("separation", 18)
	root.add_child(placeholder_panel)

	placeholder_title = Label.new()
	placeholder_title.add_theme_font_override("font", menu_font)
	placeholder_title.add_theme_font_size_override("font_size", 54)
	placeholder_title.add_theme_color_override("font_color", Color(0.03, 0.08, 0.12))
	placeholder_panel.add_child(placeholder_title)

	placeholder_message = Label.new()
	placeholder_message.add_theme_font_override("font", menu_font)
	placeholder_message.add_theme_font_size_override("font_size", 34)
	placeholder_message.add_theme_color_override("font_color", Color(0.04, 0.1, 0.15))
	placeholder_panel.add_child(placeholder_message)
	placeholder_panel.add_child(_make_menu_button("返回", _show_main_menu))


func _make_menu_button(button_text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(420.0, 78.0)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_override("font", menu_font)
	button.add_theme_font_size_override("font_size", 36)
	button.add_theme_color_override("font_color", Color(0.03, 0.07, 0.1))
	button.add_theme_color_override("font_hover_color", Color(0.0, 0.18, 0.26))
	button.add_theme_color_override("font_pressed_color", Color(0.0, 0.13, 0.2))
	button.add_theme_stylebox_override("normal", _make_button_style(Color(1.0, 1.0, 1.0, 0.72), Color(0.02, 0.2, 0.28, 0.42)))
	button.add_theme_stylebox_override("hover", _make_button_style(Color(0.86, 0.98, 1.0, 0.92), Color(0.02, 0.35, 0.48, 0.72)))
	button.add_theme_stylebox_override("pressed", _make_button_style(Color(0.72, 0.91, 0.96, 0.94), Color(0.02, 0.25, 0.36, 0.86)))
	button.pressed.connect(callback)
	return button


func _make_button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_right = 6
	style.corner_radius_bottom_left = 6
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	return style


func _make_menu_font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "STHeiti", "Noto Sans CJK SC"])
	font.font_weight = 700
	return font


func _pose_menu_sail(boat: Node3D) -> void:
	var boom_angle := deg_to_rad(34.0)
	var boom_pivot: Node3D = boat.get_node_or_null("SailRig/BoomPivot") as Node3D
	if boom_pivot != null:
		boom_pivot.rotation.y = boom_angle

	var sail_visual: SailVisual = boat.get_node_or_null("SailRig/SailVisual") as SailVisual
	if sail_visual != null:
		sail_visual.update_shape(boom_angle, 16.0, 0.09)


func _style_menu_underwater_appendages(boat: Node3D) -> void:
	var white_material := StandardMaterial3D.new()
	white_material.albedo_color = Color(0.96, 0.98, 0.98)
	white_material.roughness = 0.68
	white_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var rudder: Node3D = boat.get_node_or_null("Rudder") as Node3D
	if rudder != null:
		rudder.position.z += 0.14

	var daggerboard_blade: MeshInstance3D = boat.get_node_or_null("Daggerboard/Blade") as MeshInstance3D
	if daggerboard_blade != null:
		daggerboard_blade.material_override = white_material

	var transom_bracket: Node3D = boat.get_node_or_null("Rudder/TransomBracket") as Node3D
	if transom_bracket != null:
		transom_bracket.visible = false

	var rudder_stock: Node3D = boat.get_node_or_null("Rudder/RudderPivot/RudderStock") as Node3D
	if rudder_stock != null:
		rudder_stock.visible = false

	var rudder_blade: MeshInstance3D = boat.get_node_or_null("Rudder/RudderPivot/Blade") as MeshInstance3D
	if rudder_blade != null:
		var rudder_box := BoxMesh.new()
		rudder_box.size = Vector3(0.028, 0.82, 0.24)
		rudder_blade.mesh = rudder_box
		rudder_blade.position = Vector3(0.0, -0.45, 0.065)
		rudder_blade.material_override = white_material


func _pose_menu_tiller_extension(boat: Node3D) -> void:
	var rudder: Node3D = boat.get_node_or_null("Rudder") as Node3D
	var pivot: Node3D = boat.get_node_or_null("Rudder/RudderPivot") as Node3D
	var extension_root: Node3D = boat.get_node_or_null("Rudder/TillerExtensionRoot") as Node3D
	var extension_mesh: MeshInstance3D = boat.get_node_or_null("Rudder/TillerExtensionRoot/TillerExtension") as MeshInstance3D
	var extension_cap: Node3D = boat.get_node_or_null("Rudder/TillerExtensionRoot/TillerExtensionHandEndCap") as Node3D
	if rudder == null or pivot == null or extension_root == null or extension_mesh == null:
		return

	var main_attach: Vector3 = pivot.transform * Vector3(
		0.0,
		ILCADimensionsScript.MAIN_TILLER_LOCAL_Y_M + ILCADimensionsScript.TILLER_EXTENSION_STACK_Y_OFFSET_M,
		ILCADimensionsScript.TILLER_EXTENSION_ATTACH_Z_M
	)
	var left_gunwale_point := Vector3(-0.58, 0.23 - rudder.position.y, 0.88 - rudder.position.z)
	var direction: Vector3 = left_gunwale_point - main_attach
	var desired_length: float = direction.length()
	if desired_length < 0.01:
		return
	direction /= desired_length

	var z_axis := direction
	var x_axis := Vector3.UP.cross(z_axis)
	if x_axis.length_squared() < 0.0001:
		x_axis = Vector3.RIGHT
	else:
		x_axis = x_axis.normalized()
	var y_axis: Vector3 = z_axis.cross(x_axis).normalized()
	var midpoint: Vector3 = main_attach + direction * (desired_length * 0.5)

	extension_root.transform = Transform3D(Basis(x_axis, y_axis, z_axis), midpoint)
	extension_root.scale = Vector3(1.0, 1.0, desired_length / ILCADimensionsScript.TILLER_EXTENSION_LENGTH_M)
	extension_mesh.position = Vector3.ZERO
	if extension_cap != null:
		extension_cap.position = Vector3(
			0.0,
			0.0,
			(ILCADimensionsScript.TILLER_EXTENSION_LENGTH_M + ILCADimensionsScript.TILLER_EXTENSION_END_CAP_LENGTH_M) * 0.5
		)


func _on_free_sail_pressed() -> void:
	get_tree().change_scene_to_file(FREE_SAIL_SCENE)


func _on_races_pressed() -> void:
	_show_placeholder("赛事", "赛事模式开发中")


func _on_settings_pressed() -> void:
	_show_placeholder("设置", "设置开发中")


func _on_quit_pressed() -> void:
	get_tree().quit()


func _show_placeholder(title: String, message: String) -> void:
	main_menu_panel.visible = false
	placeholder_title.text = title
	placeholder_message.text = message
	placeholder_panel.visible = true


func _show_main_menu() -> void:
	placeholder_panel.visible = false
	main_menu_panel.visible = true
