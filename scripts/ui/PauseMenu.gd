class_name PauseMenu
extends CanvasLayer

const MAIN_MENU_SCENE := "res://scenes/menu.tscn"

var overlay: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	_build_ui()
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			if visible:
				_resume()
			else:
				_pause()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_TAB and visible:
			_resume()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	overlay = Control.new()
	overlay.name = "Overlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.36)
	overlay.add_child(dim)

	var panel := VBoxContainer.new()
	panel.name = "PauseButtons"
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -180.0
	panel.offset_top = -80.0
	panel.offset_right = 180.0
	panel.offset_bottom = 120.0
	panel.add_theme_constant_override("separation", 16)
	overlay.add_child(panel)

	var title := Label.new()
	title.text = "自由航行"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", _make_font())
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color.WHITE)
	panel.add_child(title)

	panel.add_child(_make_button("继续航行", _resume))
	panel.add_child(_make_button("返回主菜单", _return_to_main_menu))


func _make_button(button_text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(360.0, 56.0)
	button.add_theme_font_override("font", _make_font())
	button.add_theme_font_size_override("font_size", 24)
	button.add_theme_color_override("font_color", Color(0.03, 0.07, 0.1))
	button.add_theme_stylebox_override("normal", _make_button_style(Color(1.0, 1.0, 1.0, 0.9)))
	button.add_theme_stylebox_override("hover", _make_button_style(Color(0.86, 0.98, 1.0, 0.96)))
	button.add_theme_stylebox_override("pressed", _make_button_style(Color(0.72, 0.91, 0.96, 0.98)))
	button.pressed.connect(callback)
	return button


func _make_button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_right = 6
	style.corner_radius_bottom_left = 6
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	return style


func _make_font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "STHeiti", "Noto Sans CJK SC"])
	font.font_weight = 700
	return font


func _pause() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _resume() -> void:
	get_tree().paused = false
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _return_to_main_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
