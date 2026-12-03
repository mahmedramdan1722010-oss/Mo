class_name UIStyle
extends RefCounted
## Shared original HAMO visual language: carbon black, racing red and metal.

const RED := Color(0.92, 0.025, 0.075)
const RED_DARK := Color(0.43, 0.005, 0.025)
const WHITE := Color(0.95, 0.96, 0.98)
const MUTED := Color(0.58, 0.61, 0.67)
const BLACK := Color(0.012, 0.013, 0.017)
const PANEL := Color(0.025, 0.028, 0.035, 0.92)
const METAL := Color(0.22, 0.24, 0.28)

static func label(text: String, size: int = 20, color: Color = WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

static func title(text: String, size: int = 46, color: Color = WHITE) -> Label:
	var label := label(text, size, color)
	label.add_theme_color_override("font_shadow_color", Color(0.8, 0.0, 0.05, 0.5))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 3)
	return label

static func panel(alpha: float = 0.92) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(PANEL.r, PANEL.g, PANEL.b, alpha)
	style.border_color = Color(0.24, 0.25, 0.29, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	return panel

static func button(text: String, font_size: int = 21) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(230, 48)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(0.42, 0.43, 0.46))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.035, 0.037, 0.045, 0.94)
	normal.border_color = Color(0.22, 0.23, 0.27)
	normal.set_border_width_all(1)
	normal.border_width_left = 3
	normal.set_corner_radius_all(3)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	var hover := normal.duplicate()
	hover.bg_color = Color(0.13, 0.012, 0.028, 0.97)
	hover.border_color = RED
	hover.border_width_left = 7
	var pressed := hover.duplicate()
	pressed.bg_color = RED_DARK
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("disabled", normal)
	return button

static func small_button(text: String) -> Button:
	var button := button(text, 16)
	button.custom_minimum_size = Vector2(132, 38)
	return button

static func separator() -> HSeparator:
	var separator := HSeparator.new()
	var style := StyleBoxLine.new()
	style.color = Color(0.28, 0.03, 0.06)
	style.thickness = 1
	separator.add_theme_stylebox_override("separator", style)
	return separator

static func slider(min_value: float, max_value: float, value: float, step: float = 0.01) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.value = value
	slider.custom_minimum_size = Vector2(240, 24)
	return slider

static func option(options: Array[String], selected: int = 0) -> OptionButton:
	var option := OptionButton.new()
	for text: String in options:
		option.add_item(text)
	option.select(clampi(selected, 0, maxi(0, options.size() - 1)))
	option.custom_minimum_size = Vector2(240, 40)
	option.add_theme_font_size_override("font_size", 17)
	return option

static func anchor_full(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

static func format_number(value: int) -> String:
	var text := str(absi(value))
	var result := ""
	while text.length() > 3:
		result = "," + text.substr(text.length() - 3) + result
		text = text.substr(0, text.length() - 3)
	return ("-" if value < 0 else "") + text + result