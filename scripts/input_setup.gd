class_name InputSetup
extends RefCounted

static func add(action: StringName, keys: Array, buttons: Array=[], axes: Array=[]) -> void:
	if not InputMap.has_action(action): InputMap.add_action(action,0.23)
	for key in keys:
		var e:=InputEventKey.new()
		e.physical_keycode=key
		if not InputMap.action_has_event(action,e): InputMap.action_add_event(action,e)
	for button in buttons:
		var e:=InputEventJoypadButton.new()
		e.button_index=button
		if not InputMap.action_has_event(action,e): InputMap.action_add_event(action,e)
	for pair in axes:
		var e:=InputEventJoypadMotion.new()
		e.axis=pair[0]; e.axis_value=pair[1]
		if not InputMap.action_has_event(action,e): InputMap.action_add_event(action,e)

static func install() -> void:
	add("move_forward",[KEY_W,KEY_UP],[],[[JOY_AXIS_LEFT_Y,-1.0]])
	add("move_back",[KEY_S,KEY_DOWN],[],[[JOY_AXIS_LEFT_Y,1.0]])
	add("move_left",[KEY_A,KEY_LEFT],[],[[JOY_AXIS_LEFT_X,-1.0]])
	add("move_right",[KEY_D,KEY_RIGHT],[],[[JOY_AXIS_LEFT_X,1.0]])
	add("jump",[KEY_SPACE],[JOY_BUTTON_A])
	add("sprint",[KEY_SHIFT],[JOY_BUTTON_LEFT_STICK])
	add("dodge",[KEY_CTRL],[JOY_BUTTON_B])
	add("interact",[KEY_E],[JOY_BUTTON_Y])
	add("attack",[KEY_F],[JOY_BUTTON_X])
	add("pause",[KEY_ESCAPE],[JOY_BUTTON_START])
	add("camera_left",[KEY_Q],[],[[JOY_AXIS_RIGHT_X,-1.0]])
	add("camera_right",[KEY_R],[],[[JOY_AXIS_RIGHT_X,1.0]])
	add("camera_up",[],[],[[JOY_AXIS_RIGHT_Y,-1.0]])
	add("camera_down",[],[],[[JOY_AXIS_RIGHT_Y,1.0]])
	var mouse:=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT
	if not InputMap.action_has_event("attack",mouse): InputMap.action_add_event("attack",mouse)
