extends CanvasLayer

const SETTINGS_PANEL := preload("res://scripts/ui/settings_panel.gd")

var session
var content: VBoxContainer
var settings_instance

func setup(race_session: Node) -> void:
	session = race_session

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UIStyle.panel(0.97)
	panel.custom_minimum_size = Vector2(460, 520)
	center.add_child(panel)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	_build_main()

func _build_main() -> void:
	for child: Node in content.get_children():
		child.queue_free()
	var title := UIStyle.title(Localization.t("paused"), 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	var brand := UIStyle.label("★ HAMO RACING ★", 18, UIStyle.RED)
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(brand)
	content.add_child(UIStyle.separator())
	_add_button(Localization.t("resume"), func(): session.toggle_pause())
	_add_button(Localization.t("restart"), func(): session.restart())
	_add_button(Localization.t("settings"), _show_settings)
	_add_button(Localization.t("quit_to_menu"), func(): session.quit_to_menu())

func _add_button(text: String, callback: Callable) -> void:
	var button := UIStyle.button(text)
	button.pressed.connect(func(): Audio.play_ui(); callback.call())
	content.add_child(button)

func _show_settings() -> void:
	content.visible = false
	settings_instance = SETTINGS_PANEL.new()
	settings_instance.close_requested.connect(_close_settings)
	add_child(settings_instance)

func _close_settings() -> void:
	if settings_instance:
		settings_instance.queue_free()
		settings_instance = null
	content.visible = true