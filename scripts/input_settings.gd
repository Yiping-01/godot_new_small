extends Node

signal controls_changed

const SAVE_PATH := "user://input_settings.cfg"
const FALLBACK_KEYCODES := {
	"move_up": KEY_W,
	"move_down": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"jump": KEY_Z,
	"attack": KEY_X,
	"dash": KEY_C,
	"far_attack": KEY_F,
	"skill_group_switch": KEY_R,
	"interact": KEY_E,
	"map": KEY_M,
	"inventory": KEY_I,
	"audio_settings": KEY_P,
}
const ACTIONS := [
	{"action": "move_up", "label": "Up"},
	{"action": "move_down", "label": "Down"},
	{"action": "move_left", "label": "Left"},
	{"action": "move_right", "label": "Right"},
	{"action": "jump", "label": "Jump"},
	{"action": "attack", "label": "Attack"},
	{"action": "dash", "label": "Dash"},
	{"action": "far_attack", "label": "Ranged Attack"},
	{"action": "skill_group_switch", "label": "Skill Switch"},
	{"action": "interact", "label": "Interact"},
	{"action": "map", "label": "Map"},
	{"action": "inventory", "label": "Inventory"},
	{"action": "audio_settings", "label": "Audio"},
]

var _loaded := false


func _ready() -> void:
	_ensure_required_bindings()
	load_bindings()


func get_actions() -> Array:
	return ACTIONS


func get_label_for_action(action: String) -> String:
	var input_helper := _input_helper()
	if input_helper != null and input_helper.has_method("get_keyboard_input_for_action"):
		var input: Variant = input_helper.call("get_keyboard_input_for_action", action)
		if input != null and input_helper.has_method("get_label_for_input"):
			return String(input_helper.call("get_label_for_input", input))

	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return OS.get_keycode_string((event as InputEventKey).keycode)
	return "-"


func format_action_text(text: String) -> String:
	var formatted := text
	for item in ACTIONS:
		var action := String(item["action"])
		formatted = formatted.replace("{%s}" % action, get_label_for_action(action))

	formatted = formatted.replace("E", get_label_for_action("interact"))
	formatted = formatted.replace("I", get_label_for_action("inventory"))
	formatted = formatted.replace("M", get_label_for_action("map"))
	formatted = formatted.replace("Z", get_label_for_action("jump"))
	formatted = formatted.replace("X", get_label_for_action("attack"))
	formatted = formatted.replace("C", get_label_for_action("dash"))
	formatted = formatted.replace("F", get_label_for_action("far_attack"))
	formatted = formatted.replace("R", get_label_for_action("skill_group_switch"))
	return formatted


func rebind_keyboard_action(action: String, event: InputEventKey) -> Error:
	if not InputMap.has_action(action):
		return ERR_DOES_NOT_EXIST

	var next_event := event.duplicate() as InputEventKey
	next_event.pressed = false
	next_event.echo = false

	var input_helper := _input_helper()
	if input_helper != null and input_helper.has_method("set_keyboard_input_for_action"):
		var result := int(input_helper.call("set_keyboard_input_for_action", action, next_event, false))
		if result == OK:
			save_bindings()
			controls_changed.emit()
		return result as Error

	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, next_event)
	save_bindings()
	controls_changed.emit()
	return OK


func reset_to_defaults() -> void:
	var input_helper := _input_helper()
	if input_helper != null and input_helper.has_method("reset_all_actions"):
		input_helper.call("reset_all_actions")
	else:
		for action in FALLBACK_KEYCODES.keys():
			_set_default_key(String(action), int(FALLBACK_KEYCODES[action]))
	save_bindings()
	controls_changed.emit()


func save_bindings() -> void:
	var config := ConfigFile.new()
	var input_helper := _input_helper()
	if input_helper != null and input_helper.has_method("serialize_inputs_for_actions"):
		var action_names := PackedStringArray()
		for item in ACTIONS:
			action_names.append(String(item["action"]))
		config.set_value("input", "bindings", input_helper.call("serialize_inputs_for_actions", action_names))
	else:
		var keycodes := {}
		for item in ACTIONS:
			var action := String(item["action"])
			keycodes[action] = _first_keycode_for_action(action)
		config.set_value("input", "keycodes", keycodes)
	config.save(SAVE_PATH)


func load_bindings() -> void:
	if _loaded:
		return
	_loaded = true

	if not FileAccess.file_exists(SAVE_PATH):
		return

	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return

	var input_helper := _input_helper()
	var bindings := String(config.get_value("input", "bindings", ""))
	if bindings != "" and input_helper != null and input_helper.has_method("deserialize_inputs_for_actions"):
		input_helper.call("deserialize_inputs_for_actions", bindings)
		controls_changed.emit()
		return

	var keycodes: Dictionary = config.get_value("input", "keycodes", {})
	for action in keycodes.keys():
		_set_default_key(String(action), int(keycodes[action]))
	controls_changed.emit()


func _ensure_required_bindings() -> void:
	for action in FALLBACK_KEYCODES.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		if InputMap.action_get_events(action).is_empty():
			_set_default_key(String(action), int(FALLBACK_KEYCODES[action]))


func _set_default_key(action: String, keycode: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	var event := InputEventKey.new()
	event.keycode = keycode as Key
	InputMap.action_add_event(action, event)


func _first_keycode_for_action(action: String) -> int:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return int((event as InputEventKey).keycode)
	return 0


func _input_helper() -> Node:
	return get_node_or_null("/root/InputHelper")
