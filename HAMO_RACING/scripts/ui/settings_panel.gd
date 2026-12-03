extends Control
## Graphics, audio, controls, gameplay and language settings.
## Changes are applied immediately and persisted locally.

signal close_requested

var reset_armed := false
var status_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.76)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UIStyle.panel(0.98)
	panel.custom_minimum_size = Vector2(850, 670)
	center.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	panel.add_child(outer)
	var header := HBoxContainer.new()
	outer.add_child(header)
	header.add_child(UIStyle.title(Localization.t("settings"), 34))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var close := UIStyle.small_button(Localization.t("back"))
	close.pressed.connect(func(): close_requested.emit())
	header.add_child(close)
	outer.add_child(UIStyle.separator())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(800, 530)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 780
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	_section(box, Localization.t("graphics"))
	var quality := _option_row(box, Localization.t("quality"), ["LOW", "MEDIUM", "HIGH", "ULTRA"], ["low", "medium", "high", "ultra"].find(GameState.data["settings"]["quality"]))
	quality.item_selected.connect(func(index: int): GameState.set_setting("quality", ["low", "medium", "high", "ultra"][index]); _apply_current_quality())
	var fps := _option_row(box, Localization.t("frame_limit"), ["30 FPS", "60 FPS"], 0 if int(GameState.data["settings"]["fps"]) == 30 else 1)
	fps.item_selected.connect(func(index: int): GameState.set_setting("fps", 30 if index == 0 else 60))
	_section(box, Localization.t("audio"))
	_slider_row(box, Localization.t("master"), "master", 0.0, 1.0)
	_slider_row(box, Localization.t("music"), "music", 0.0, 1.0)
	_slider_row(box, Localization.t("engine_volume"), "engine", 0.0, 1.0)
	_slider_row(box, Localization.t("sfx"), "sfx", 0.0, 1.0)
	_section(box, Localization.t("controls"))
	var touch := _option_row(box, Localization.t("touch_controls"), ["AUTO", "ON", "OFF"], ["auto", "on", "off"].find(GameState.data["settings"]["touch"]))
	touch.item_selected.connect(func(index: int): GameState.set_setting("touch", ["auto", "on", "off"][index]))
	_slider_row(box, "TOUCH BUTTON SIZE", "touch_scale", 0.75, 1.35)
	var left_handed := _check_row(box, "LEFT-HANDED TOUCH LAYOUT", bool(GameState.data["settings"].get("touch_left_handed", false)))
	left_handed.toggled.connect(func(value: bool): GameState.set_setting("touch_left_handed", value))
	_slider_row(box, Localization.t("steering_sensitivity"), "sensitivity", 0.5, 1.8)
	var assists := _check_row(box, Localization.t("assists"), bool(GameState.data["settings"]["assists"]))
	assists.toggled.connect(func(value: bool): GameState.set_setting("assists", value))
	var vibration := _check_row(box, Localization.t("vibration"), bool(GameState.data["settings"]["vibration"]))
	vibration.toggled.connect(func(value: bool): GameState.set_setting("vibration", value))
	_section(box, Localization.t("gameplay"))
	var unit := _option_row(box, Localization.t("speed_unit"), ["KM/H", "MPH"], 0 if GameState.data["settings"]["unit"] == "kmh" else 1)
	unit.item_selected.connect(func(index: int): GameState.set_setting("unit", "kmh" if index == 0 else "mph"))
	_section(box, Localization.t("language"))
	var language := _option_row(box, Localization.t("language"), ["ENGLISH", "العربية"], Localization.LANGUAGES.find(GameState.data["settings"]["language"]))
	language.item_selected.connect(func(index: int):
		GameState.set_setting("language", Localization.LANGUAGES[index])
		status_label.text = "Language saved. Return to the menu to refresh all labels." if index == 0 else "تم حفظ اللغة. عد إلى القائمة لتحديث النصوص."
	)
	_section(box, "DATA")
	var reset := UIStyle.button(Localization.t("reset_save"), 17)
	reset.pressed.connect(_reset_pressed)
	box.add_child(reset)
	status_label = UIStyle.label(GameState.save_notice, 14, Color(1.0, 0.7, 0.15))
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(status_label)
	var version := UIStyle.label("HAMO RACING v1.0.0  //  Godot 4.3+  //  Local save: user://hamo_racing_save.json", 12, UIStyle.MUTED)
	box.add_child(version)

func _section(parent: VBoxContainer, text: String) -> void:
	var label := UIStyle.label(text, 20, UIStyle.RED)
	parent.add_child(label)
	parent.add_child(UIStyle.separator())

func _option_row(parent: VBoxContainer, text: String, options: Array[String], selected: int) -> OptionButton:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := UIStyle.label(text, 16)
	label.custom_minimum_size.x = 310
	row.add_child(label)
	var option := UIStyle.option(options, selected)
	row.add_child(option)
	return option

func _slider_row(parent: VBoxContainer, text: String, key: String, minimum: float, maximum: float) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := UIStyle.label(text, 16)
	label.custom_minimum_size.x = 310
	row.add_child(label)
	var slider := UIStyle.slider(minimum, maximum, float(GameState.data["settings"].get(key, 1.0)), 0.01)
	row.add_child(slider)
	var value_label := UIStyle.label("%d%%" % int(round(slider.value / maximum * 100.0)), 15, UIStyle.MUTED)
	value_label.custom_minimum_size.x = 60
	row.add_child(value_label)
	slider.value_changed.connect(func(value: float):
		GameState.set_setting(key, value)
		value_label.text = "%d%%" % int(round(value / maximum * 100.0))
	)

func _check_row(parent: VBoxContainer, text: String, value: bool) -> CheckButton:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := UIStyle.label(text, 16)
	label.custom_minimum_size.x = 310
	row.add_child(label)
	var check := CheckButton.new()
	check.button_pressed = value
	row.add_child(check)
	return check

func _apply_current_quality() -> void:
	var quality := str(GameState.data["settings"]["quality"])
	var viewport := get_viewport()
	viewport.scaling_3d_scale = {"low": 0.65, "medium": 0.8, "high": 1.0, "ultra": 1.0}.get(quality, 1.0)
	viewport.msaa_3d = Viewport.MSAA_DISABLED if quality == "low" else (Viewport.MSAA_2X if quality in ["medium", "high"] else Viewport.MSAA_4X)

func _reset_pressed() -> void:
	if not reset_armed:
		reset_armed = true
		status_label.text = Localization.t("reset_confirm")
		return
	GameState.reset_all_progress()
	status_label.text = Localization.t("save_reset")
	reset_armed = false