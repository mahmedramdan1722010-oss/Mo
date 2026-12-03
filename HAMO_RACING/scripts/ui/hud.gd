extends CanvasLayer
## Live racing HUD. Every value is read from vehicle, race and replay state.

const MINIMAP_SCRIPT := preload("res://scripts/ui/minimap.gd")

var player: CarController
var track: TrackBuilder
var camera: ChaseCamera
var session: Node
var root: Control
var speed_label: Label
var unit_label: Label
var gear_label: Label
var rpm_bar: ProgressBar
var position_label: Label
var lap_label: Label
var time_label: Label
var best_label: Label
var drift_label: Label
var wrong_way_label: Label
var countdown_label: Label
var toast_label: Label
var minimap: Control
var touch_root: Control
var _toast_timer := 0.0
var _countdown_timer := 0.0

func setup(race_session: Node, player_car: CarController, track_builder: TrackBuilder, chase_camera: ChaseCamera) -> void:
	session = race_session
	player = player_car
	track = track_builder
	camera = chase_camera
	_build_ui()

func _build_ui() -> void:
	root = Control.new()
	root.name = "HUDRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_top_bar()
	_build_speedometer()
	_build_minimap()
	_build_center_messages()
	_build_touch_controls()
	var hint := UIStyle.label("W/↑ THROTTLE   S/↓ BRAKE   A D/← → STEER   SPACE DRIFT   C CAMERA   R RESET   ESC PAUSE", 13, Color(1, 1, 1, 0.55))
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position = Vector2(18, -28)
	root.add_child(hint)
	if DisplayServer.is_touchscreen_available():
		hint.visible = false

func _build_top_bar() -> void:
	var panel := UIStyle.panel(0.74)
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left = 18
	panel.offset_right = -18
	panel.offset_top = 14
	panel.offset_bottom = 76
	root.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	panel.add_child(row)
	position_label = UIStyle.title("P1/8", 29)
	position_label.custom_minimum_size.x = 118
	row.add_child(position_label)
	lap_label = UIStyle.label("LAP 1/3", 21)
	lap_label.custom_minimum_size.x = 130
	row.add_child(lap_label)
	time_label = UIStyle.label("00:00.000", 23)
	time_label.custom_minimum_size.x = 180
	row.add_child(time_label)
	best_label = UIStyle.label("BEST --:--.---", 17, UIStyle.MUTED)
	best_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(best_label)
	var brand := UIStyle.label("★ HAMO RACING ★", 20, UIStyle.RED)
	row.add_child(brand)
	var pause_button := UIStyle.small_button("II")
	pause_button.pressed.connect(func(): session.toggle_pause())
	row.add_child(pause_button)

func _build_speedometer() -> void:
	var panel := UIStyle.panel(0.78)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.offset_left = -288
	panel.offset_right = -20
	panel.offset_top = -170
	panel.offset_bottom = -20
	root.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)
	var speed_box := VBoxContainer.new()
	speed_box.custom_minimum_size.x = 150
	row.add_child(speed_box)
	speed_label = UIStyle.title("0", 58)
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	speed_box.add_child(speed_label)
	unit_label = UIStyle.label(Localization.t("speed"), 15, UIStyle.MUTED)
	unit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	speed_box.add_child(unit_label)
	rpm_bar = ProgressBar.new()
	rpm_bar.min_value = 0
	rpm_bar.max_value = 1
	rpm_bar.value = 0.15
	rpm_bar.show_percentage = false
	rpm_bar.custom_minimum_size = Vector2(145, 10)
	speed_box.add_child(rpm_bar)
	var gear_box := VBoxContainer.new()
	gear_box.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(gear_box)
	gear_box.add_child(UIStyle.label(Localization.t("gear"), 13, UIStyle.MUTED))
	gear_label = UIStyle.title("1", 50)
	gear_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gear_box.add_child(gear_label)

func _build_minimap() -> void:
	var panel := UIStyle.panel(0.68)
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 20
	panel.offset_top = 92
	panel.offset_right = 230
	panel.offset_bottom = 282
	root.add_child(panel)
	minimap = MINIMAP_SCRIPT.new()
	minimap.track = track
	minimap.session = session
	minimap.custom_minimum_size = Vector2(190, 168)
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(minimap)

func _build_center_messages() -> void:
	countdown_label = UIStyle.title("", 100, UIStyle.RED)
	countdown_label.set_anchors_preset(Control.PRESET_CENTER)
	countdown_label.offset_left = -200
	countdown_label.offset_right = 200
	countdown_label.offset_top = -120
	countdown_label.offset_bottom = 0
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(countdown_label)
	toast_label = UIStyle.title("", 27, Color.WHITE)
	toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_label.offset_left = -340
	toast_label.offset_right = 340
	toast_label.offset_top = 102
	toast_label.offset_bottom = 148
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(toast_label)
	drift_label = UIStyle.title("", 26, Color(1.0, 0.65, 0.05))
	drift_label.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	drift_label.offset_left = -390
	drift_label.offset_right = -30
	drift_label.offset_top = 90
	drift_label.offset_bottom = 132
	drift_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(drift_label)
	wrong_way_label = UIStyle.title(Localization.t("wrong_way"), 42, UIStyle.RED)
	wrong_way_label.set_anchors_preset(Control.PRESET_CENTER)
	wrong_way_label.offset_left = -260
	wrong_way_label.offset_right = 260
	wrong_way_label.offset_top = 60
	wrong_way_label.offset_bottom = 120
	wrong_way_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wrong_way_label.visible = false
	root.add_child(wrong_way_label)

func _build_touch_controls() -> void:
	touch_root = Control.new()
	touch_root.name = "TouchControls"
	touch_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(touch_root)
	var touch_setting := str(GameState.data["settings"].get("touch", "auto"))
	touch_root.visible = touch_setting == "on" or (touch_setting == "auto" and DisplayServer.is_touchscreen_available())
	_touch_button("◀", "steer_left", Vector2(24, -130), Vector2(92, 92), Control.PRESET_BOTTOM_LEFT)
	_touch_button("▶", "steer_right", Vector2(126, -130), Vector2(92, 92), Control.PRESET_BOTTOM_LEFT)
	_touch_button("BRAKE", "brake_reverse", Vector2(-222, -136), Vector2(96, 104), Control.PRESET_BOTTOM_RIGHT)
	_touch_button("GAS", "accelerate", Vector2(-112, -164), Vector2(92, 132), Control.PRESET_BOTTOM_RIGHT)
	_touch_button("DRIFT", "handbrake", Vector2(-230, -250), Vector2(88, 58), Control.PRESET_BOTTOM_RIGHT)
	_touch_button("CAM", "camera_cycle", Vector2(-112, -240), Vector2(88, 48), Control.PRESET_BOTTOM_RIGHT)

func _touch_button(text: String, action: String, offset: Vector2, button_size: Vector2, preset: int) -> void:
	var scale := float(GameState.data["settings"].get("touch_scale", 1.0))
	var left_handed := bool(GameState.data["settings"].get("touch_left_handed", false))
	offset *= scale
	button_size *= scale
	if left_handed:
		if preset == Control.PRESET_BOTTOM_LEFT:
			preset = Control.PRESET_BOTTOM_RIGHT
			offset.x = -(offset.x + button_size.x)
		elif preset == Control.PRESET_BOTTOM_RIGHT:
			preset = Control.PRESET_BOTTOM_LEFT
			offset.x = -(offset.x + button_size.x)
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.set_anchors_preset(preset)
	button.offset_left = offset.x
	button.offset_top = offset.y
	button.offset_right = offset.x + button_size.x
	button.offset_bottom = offset.y + button_size.y
	button.modulate = Color(1, 1, 1, 0.7)
	button.add_theme_font_size_override("font_size", int(round(18.0 * scale)))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.015, 0.017, 0.023, 0.62)
	normal.border_color = UIStyle.RED
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(14)
	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.65, 0.01, 0.04, 0.75)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", normal)
	button.add_theme_stylebox_override("pressed", pressed)
	if action == "camera_cycle":
		button.button_down.connect(func():
			if camera:
				camera.cycle_mode()
		)
	else:
		button.button_down.connect(func(): Input.action_press(action))
		button.button_up.connect(func(): Input.action_release(action))
	touch_root.add_child(button)

func update_race(race_session: Node) -> void:
	if player == null:
		return
	speed_label.text = str(player.speed_in_unit())
	unit_label.text = player.speed_unit_text()
	gear_label.text = "R" if player.gear == -1 else ("N" if player.speed_kmh < 1.0 and player.throttle < 0.05 else str(player.gear))
	rpm_bar.value = player.rpm_ratio
	var state: Dictionary = race_session.racers["player"]
	var racer_count: int = int(race_session.racers.size())
	position_label.text = "P%d/%d" % [int(state["position"]), racer_count]
	if race_session.track_data.closed:
		lap_label.text = "%s %d/%d" % [Localization.t("lap"), mini(int(state["lap"]) + 1, race_session.total_laps), race_session.total_laps]
	else:
		lap_label.text = "%s %d/%d" % [Localization.t("next_checkpoint"), state["next_checkpoint"], race_session.track_data.checkpoints - 1]
	time_label.text = race_session.format_time(race_session.race_time)
	var best := float(state["best_lap"])
	best_label.text = "%s %s" % [Localization.t("best_lap"), race_session.format_time(best)]
	wrong_way_label.visible = bool(state.get("wrong_way", false))
	if player.is_drifting:
		drift_label.text = "%s  %s  ×%.1f" % [Localization.t("drift"), UIStyle.format_number(int(player.drift_bank)), 1.0 + player.drift_bank / 1000.0]
	else:
		drift_label.text = ""
	minimap.queue_redraw()

func show_countdown(text: String) -> void:
	countdown_label.text = text
	countdown_label.scale = Vector2.ONE * 1.35
	countdown_label.modulate.a = 1.0
	_countdown_timer = 0.85
	create_tween().tween_property(countdown_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func show_toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	_toast_timer = 2.2

func toggle_visibility() -> void:
	root.visible = not root.visible

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer < 0.5:
			toast_label.modulate.a = maxf(0.0, _toast_timer / 0.5)
	if _countdown_timer > 0.0:
		_countdown_timer -= delta
		if _countdown_timer <= 0.0:
			countdown_label.text = ""