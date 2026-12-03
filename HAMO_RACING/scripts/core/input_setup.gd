extends Node
## Creates the complete keyboard, gamepad and touch action map at boot.
## Keeping this in one place makes controls remappable and export-safe.

const ACTIONS := {
	"accelerate": [KEY_W, KEY_UP],
	"brake_reverse": [KEY_S, KEY_DOWN],
	"steer_left": [KEY_A, KEY_LEFT],
	"steer_right": [KEY_D, KEY_RIGHT],
	"handbrake": [KEY_SPACE],
	"camera_cycle": [KEY_C],
	"look_back": [KEY_B],
	"reset_vehicle": [KEY_R],
	"pause": [KEY_ESCAPE],
	"toggle_hud": [KEY_H],
}

func _ready() -> void:
	for action: String in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for keycode: Key in ACTIONS[action]:
			_add_key(action, keycode)
	_add_joy_button("handbrake", JOY_BUTTON_A)
	_add_joy_button("camera_cycle", JOY_BUTTON_Y)
	_add_joy_button("pause", JOY_BUTTON_START)
	_add_joy_button("reset_vehicle", JOY_BUTTON_B)
	_add_joy_axis("steer_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis("steer_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis("accelerate", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_add_joy_axis("brake_reverse", JOY_AXIS_TRIGGER_LEFT, 1.0)
	process_mode = Node.PROCESS_MODE_ALWAYS

func _add_key(action: String, keycode: Key) -> void:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey and event.physical_keycode == keycode:
			return
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	InputMap.action_add_event(action, key)

func _add_joy_button(action: String, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	InputMap.action_add_event(action, event)

func _add_joy_axis(action: String, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	InputMap.action_add_event(action, event)

func set_touch_action(action: String, pressed: bool) -> void:
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)