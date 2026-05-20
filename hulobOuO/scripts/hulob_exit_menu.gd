extends CanvasLayer
class_name HulobExitMenu

@export_file("*.tscn") var main_menu_scene := "res://hulobOuO/hulob_main_menu.tscn"

const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"

var pause_dim: ColorRect
var pause_panel: Panel
var settings_panel: Panel
var resume_button: Button
var settings_button: Button
var menu_button: Button
var music_label: Label
var sfx_label: Label
var music_slider: HSlider
var sfx_slider: HSlider
var language_label: Label
var zh_button: Button
var en_button: Button
var controls_label: Label
var waiting_label: Label
var settings_back_button: Button
var reset_controls_button: Button
var key_buttons: Dictionary = {}
var key_action_labels: Dictionary = {}
var waiting_for_action := ""


func _game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 80
	_ensure_bus(MUSIC_BUS)
	_ensure_bus(SFX_BUS)
	_build_pause_menu()
	_build_settings_panel()
	_hide_all()
	var settings := _get_input_settings()
	if settings != null:
		settings.connect("controls_changed", Callable(self, "_refresh_key_labels"))
	var localization := _get_localization()
	if localization != null:
		localization.connect("language_changed", Callable(self, "_update_texts"))
	_update_texts()
	_refresh_key_labels()


func _input(event: InputEvent) -> void:
	if waiting_for_action != "":
		_capture_rebind_input(event)
		return

	if event.is_action_pressed("ui_cancel"):
		if settings_panel.visible:
			_show_pause_panel()
		elif pause_panel.visible:
			_hide_all()
		elif _close_game_ui_window():
			pass
		else:
			_show_pause_panel()
		get_viewport().set_input_as_handled()


func _capture_rebind_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.keycode == KEY_ESCAPE:
			waiting_for_action = ""
			waiting_label.text = _text("HULOB_CANCELLED", "Cancelled.", "已取消。")
			return

		var action := waiting_for_action
		waiting_for_action = ""
		var settings := _get_input_settings()
		var result: int = ERR_UNAVAILABLE
		if settings != null:
			result = int(settings.call("rebind_keyboard_action", action, event))
		waiting_label.text = _text("HULOB_KEY_CHANGED", "Key changed.", "按鍵已更新。") if result == OK else _text("HULOB_KEY_FAILED", "This key cannot be used.", "這個按鍵無法使用。")
		_refresh_key_labels()


func _build_pause_menu() -> void:
	pause_dim = ColorRect.new()
	pause_dim.name = "PauseDim"
	pause_dim.color = Color(0.0, 0.0, 0.0, 0.58)
	pause_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pause_dim)

	pause_panel = Panel.new()
	pause_panel.name = "PausePanel"
	pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	pause_panel.offset_left = -220.0
	pause_panel.offset_top = -220.0
	pause_panel.offset_right = 220.0
	pause_panel.offset_bottom = 220.0
	pause_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.015, 0.025, 0.032, 0.92), Color(0.58, 0.78, 0.78, 0.32)))
	add_child(pause_panel)

	var content := VBoxContainer.new()
	content.name = "MenuContent"
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 34.0
	content.offset_top = 38.0
	content.offset_right = -34.0
	content.offset_bottom = -34.0
	content.add_theme_constant_override("separation", 14)
	pause_panel.add_child(content)

	var title := Label.new()
	title.name = "PauseTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color(0.86, 0.98, 1.0, 0.95))
	content.add_child(title)

	resume_button = _menu_button("")
	settings_button = _menu_button("")
	menu_button = _menu_button("")
	content.add_child(resume_button)
	content.add_child(settings_button)
	content.add_child(menu_button)
	resume_button.pressed.connect(_hide_all)
	settings_button.pressed.connect(_show_settings_panel)
	menu_button.pressed.connect(_go_to_main_menu)


func _build_settings_panel() -> void:
	settings_panel = Panel.new()
	settings_panel.name = "SettingsPanel"
	settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	settings_panel.offset_left = -520.0
	settings_panel.offset_top = -412.0
	settings_panel.offset_right = 520.0
	settings_panel.offset_bottom = 412.0
	settings_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.02, 0.032, 0.04, 0.94), Color(0.62, 0.82, 0.82, 0.36)))
	add_child(settings_panel)

	var content := VBoxContainer.new()
	content.name = "SettingsContent"
	content.offset_left = 34.0
	content.offset_top = 28.0
	content.offset_right = 1006.0
	content.offset_bottom = 790.0
	content.add_theme_constant_override("separation", 12)
	settings_panel.add_child(content)

	var title := Label.new()
	title.name = "SettingsTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	content.add_child(title)

	music_label = _section_label("")
	content.add_child(music_label)
	music_slider = _volume_slider(_bus_volume(MUSIC_BUS))
	music_slider.value_changed.connect(_on_music_volume_changed)
	content.add_child(music_slider)

	sfx_label = _section_label("")
	content.add_child(sfx_label)
	sfx_slider = _volume_slider(_bus_volume(SFX_BUS))
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	content.add_child(sfx_slider)

	language_label = _section_label("")
	content.add_child(language_label)
	var language_row := HBoxContainer.new()
	language_row.add_theme_constant_override("separation", 10)
	content.add_child(language_row)
	zh_button = _settings_button("中文")
	en_button = _settings_button("English")
	zh_button.pressed.connect(_set_language.bind("zh"))
	en_button.pressed.connect(_set_language.bind("en"))
	language_row.add_child(zh_button)
	language_row.add_child(en_button)

	controls_label = _section_label("")
	content.add_child(controls_label)
	waiting_label = Label.new()
	waiting_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	waiting_label.add_theme_font_size_override("font_size", 16)
	waiting_label.add_theme_color_override("font_color", Color(0.86, 0.96, 0.96, 0.76))
	content.add_child(waiting_label)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 30)
	content.add_child(columns)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	left.custom_minimum_size = Vector2(470.0, 0.0)
	right.custom_minimum_size = Vector2(470.0, 0.0)
	left.add_theme_constant_override("separation", 7)
	right.add_theme_constant_override("separation", 7)
	columns.add_child(left)
	columns.add_child(right)

	var settings := _get_input_settings()
	var actions: Array = [] if settings == null else settings.call("get_actions")
	for i in range(actions.size()):
		var target: VBoxContainer = left if i < ceili(actions.size() * 0.5) else right
		_add_key_row(target, String(actions[i]["action"]))

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 12)
	content.add_child(bottom)
	reset_controls_button = _settings_button("")
	settings_back_button = _settings_button("")
	reset_controls_button.pressed.connect(_reset_controls)
	settings_back_button.pressed.connect(_show_pause_panel)
	bottom.add_child(reset_controls_button)
	bottom.add_child(settings_back_button)


func _add_key_row(parent: VBoxContainer, action_name: String) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(450.0, 34.0)
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)

	var label := Label.new()
	label.custom_minimum_size = Vector2(280.0, 32.0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color(0.86, 0.96, 0.96, 0.86))
	row.add_child(label)
	key_action_labels[action_name] = label

	var button := _settings_button("")
	button.custom_minimum_size = Vector2(130.0, 34.0)
	button.pressed.connect(_start_rebind.bind(action_name))
	row.add_child(button)
	key_buttons[action_name] = button


func _show_pause_panel() -> void:
	var game_state := _game_state()
	if game_state != null:
		game_state.call("set_input_locked", true)
	pause_dim.show()
	pause_panel.show()
	settings_panel.hide()
	get_tree().paused = true
	resume_button.grab_focus()


func _show_settings_panel() -> void:
	pause_panel.hide()
	settings_panel.show()
	get_tree().paused = true
	waiting_for_action = ""
	waiting_label.text = _tr("Click a key to rebind, or Esc to go back.", "點擊按鍵列可重新設定，Esc 返回。")
	_refresh_key_labels()
	settings_back_button.grab_focus()


func _hide_all() -> void:
	waiting_for_action = ""
	pause_dim.hide()
	pause_panel.hide()
	settings_panel.hide()
	get_tree().paused = false
	var game_state := _game_state()
	if game_state != null:
		game_state.call("set_input_locked", false)


func _close_game_ui_window() -> bool:
	var ui := get_tree().get_first_node_in_group("game_ui")
	if ui == null or not ui.has_method("has_open_window") or not ui.has_method("close_all_windows"):
		return false
	if not ui.has_open_window():
		return false
	ui.close_all_windows()
	return true


func _go_to_main_menu() -> void:
	get_tree().paused = false
	var game_state := _game_state()
	if game_state != null:
		game_state.call("set_input_locked", false)
		game_state.call("save_game")
	get_tree().change_scene_to_file(main_menu_scene)


func _start_rebind(action_name: String) -> void:
	waiting_for_action = action_name
	waiting_label.text = _tr("Press a new key for %s. Esc cancels.", "請按下 %s 的新按鍵，Esc 取消。") % _action_label(action_name)


func _reset_controls() -> void:
	var settings := _get_input_settings()
	if settings != null:
		settings.call("reset_to_defaults")
	waiting_label.text = _tr("Controls reset.", "按鍵已重設。")


func _set_language(locale: String) -> void:
	var localization := _get_localization()
	if localization != null and localization.has_method("set_locale"):
		localization.call("set_locale", locale)
	_update_texts()


func _on_music_volume_changed(value: float) -> void:
	_set_bus_volume(MUSIC_BUS, value / 100.0)
	_update_texts()


func _on_sfx_volume_changed(value: float) -> void:
	_set_bus_volume(SFX_BUS, value / 100.0)
	_update_texts()


func _update_texts() -> void:
	var title := pause_panel.get_node_or_null("MenuContent/PauseTitle") as Label
	if title != null:
		title.text = _text("HULOB_PAUSED", "PAUSED", "暫停")
	resume_button.text = _text("HULOB_RESUME", "Resume", "繼續")
	settings_button.text = _text("HULOB_SETTINGS", "Settings", "設定")
	menu_button.text = _text("HULOB_MAIN_MENU", "Main Menu", "主選單")
	var settings_title := settings_panel.get_node_or_null("SettingsContent/SettingsTitle") as Label
	if settings_title != null:
		settings_title.text = _text("HULOB_SETTINGS", "Settings", "設定")
	music_label.text = _text("HULOB_MUSIC", "Music: %d%%", "音樂：%d%%") % roundi(music_slider.value)
	sfx_label.text = _text("HULOB_SFX", "SFX: %d%%", "音效：%d%%") % roundi(sfx_slider.value)
	language_label.text = _text("HULOB_LANGUAGE", "Language", "語言")
	controls_label.text = _text("HULOB_KEY_SETTINGS", "Key Settings", "按鍵設定")
	reset_controls_button.text = _text("HULOB_RESET", "Reset", "重設")
	settings_back_button.text = _text("HULOB_BACK", "Back", "返回")
	_refresh_key_labels()


func _refresh_key_labels() -> void:
	for action_name in key_buttons.keys():
		var button := key_buttons[action_name] as Button
		var settings := _get_input_settings()
		if settings != null:
			button.text = String(settings.call("get_label_for_action", String(action_name)))
	for action_name in key_action_labels.keys():
		var label := key_action_labels[action_name] as Label
		label.text = _action_label(String(action_name))


func _action_label(action_name: String) -> String:
	var labels := {
		"move_up": ["Up", "上"],
		"move_down": ["Down", "下"],
		"move_left": ["Left", "左"],
		"move_right": ["Right", "右"],
		"jump": ["Jump", "跳躍"],
		"attack": ["Attack", "攻擊"],
		"dash": ["Dash", "衝刺"],
		"far_attack": ["Water Shot", "遠距攻擊"],
		"interact": ["Interact / Potion", "互動 / 藥水"],
		"map": ["Map", "地圖"],
		"inventory": ["Inventory", "背包"],
		"audio_settings": ["Sound", "音量"],
	}
	var pair: Array = labels.get(action_name, [action_name, action_name])
	return String(pair[0] if _is_en() else pair[1])


func _tr(en: String, zh: String) -> String:
	return en if _is_en() else zh


func _text(key: String, en: String, zh: String) -> String:
	var localization := _get_localization()
	if localization != null and localization.has_method("text"):
		return String(localization.call("text", key))
	return _tr(en, zh)


func _is_en() -> bool:
	var localization := _get_localization()
	return localization != null and String(localization.get("current_locale")) == "en"


func _get_input_settings() -> Node:
	return get_node_or_null("/root/InputSettings")


func _get_localization() -> Node:
	return get_node_or_null("/root/Localization")


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var index := AudioServer.get_bus_count() - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")


func _bus_volume(bus_name: String) -> float:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		return 100.0
	if AudioServer.is_bus_mute(index):
		return 0.0
	return round(db_to_linear(AudioServer.get_bus_volume_db(index)) * 100.0)


func _set_bus_volume(bus_name: String, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.001)))
	AudioServer.set_bus_mute(index, volume <= 0.0)


func _volume_slider(value: float) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return slider


func _section_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(0.86, 0.96, 0.96, 0.9))
	return label


func _menu_button(text: String) -> Button:
	var button := _settings_button(text)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(0.0, 54.0)
	button.add_theme_font_size_override("font_size", 22)
	return button


func _settings_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(130.0, 38.0)
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_stylebox_override("normal", _button_style(Color(0.04, 0.07, 0.08, 0.78), Color(0.45, 0.68, 0.7, 0.28)))
	button.add_theme_stylebox_override("hover", _button_style(Color(0.12, 0.2, 0.22, 0.9), Color(0.72, 0.9, 0.88, 0.54)))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.2, 0.28, 0.28, 0.94), Color(0.85, 0.95, 0.9, 0.62)))
	return button


func _panel_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := _button_style(fill, border)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 16.0
	return style


func _button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	return style
