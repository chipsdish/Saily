class_name DebugHUD
extends CanvasLayer

@export var target_boat_path: NodePath

var label: Label
var target_boat: ILCABoat


func _ready() -> void:
	label = Label.new()
	label.position = Vector2(16.0, 16.0)
	label.size = Vector2(680.0, 300.0)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color.BLACK)
	add_child(label)


func _process(_delta: float) -> void:
	if target_boat == null:
		target_boat = get_node_or_null(target_boat_path) as ILCABoat
	if target_boat == null:
		return
	var text := ""
	for line in target_boat.get_debug_lines():
		text += line + "\n"
	label.text = text
