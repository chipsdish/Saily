extends SceneTree

const BoatControlsScript := preload("res://scripts/boat/BoatControls.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var controls := BoatControlsScript.new() as BoatControls
	root.add_child(controls)
	await process_frame

	controls.crew_side = -1
	controls.rudder_control_side = -1
	controls.rudder_target = 0.0
	Input.action_press("rudder_right")
	controls.update_from_input(0.1, 1.0)
	Input.action_release("rudder_right")
	if controls.rudder_target <= 0.0:
		push_error("Port seat D should push the tiller, got %.3f" % controls.rudder_target)
		quit(1)
		return

	controls.rudder_target = 0.0
	Input.action_press("rudder_left")
	controls.update_from_input(0.1, 1.0)
	Input.action_release("rudder_left")
	if controls.rudder_target >= 0.0:
		push_error("Port seat A should pull the tiller, got %.3f" % controls.rudder_target)
		quit(1)
		return

	controls.crew_side = 1
	controls.rudder_control_side = 1
	controls.rudder_target = 0.0
	Input.action_press("rudder_left")
	controls.update_from_input(0.1, 1.0)
	Input.action_release("rudder_left")
	if controls.rudder_target <= 0.0:
		push_error("Starboard seat A should push the tiller, got %.3f" % controls.rudder_target)
		quit(1)
		return

	controls.rudder_target = 0.0
	Input.action_press("rudder_right")
	controls.update_from_input(0.1, 1.0)
	Input.action_release("rudder_right")
	if controls.rudder_target >= 0.0:
		push_error("Starboard seat D should pull the tiller, got %.3f" % controls.rudder_target)
		quit(1)
		return

	print("PASS port D pushes, starboard A pushes")
	quit(0)
