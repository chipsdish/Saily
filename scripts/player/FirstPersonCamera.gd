class_name FirstPersonCamera
extends Camera3D

@export var look_sensitivity := 0.0022
@export var pitch_limit_degrees := 75.0

var yaw := 0.0
var pitch := 0.0


func _ready() -> void:
	current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * look_sensitivity
		pitch -= event.relative.y * look_sensitivity
		pitch = clampf(pitch, -deg_to_rad(pitch_limit_degrees), deg_to_rad(pitch_limit_degrees))
		rotation = Vector3(pitch, yaw, 0.0)

	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.physical_keycode == KEY_TAB:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
