extends CanvasLayer

var summary := {}
var config := {}

func setup(race_summary: Dictionary, race_config: Dictionary) -> void:
	summary = race_summary
	config = race_config.duplicate(true)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UIStyle.panel(0.98)
	panel.custom_minimum_size = Vector2(720, 610)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var position := int(summary.get("position", 1))
	var heading := UIStyle.title("★ %s ★" % Localization.t("winner") if position == 1 else Localization.t("results"), 34 if position == 1 else 30, UIStyle.RED if position == 1 else UIStyle.WHITE)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	var position_label := UIStyle.title("P%d" % position, 90, UIStyle.RED)
	position_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(position_label)
	var track_label := UIStyle.label("%s  //  %s  //  %s" % [str(summary.get("track_name", "")), Localization.t(str(summary.get("mode", "circuit"))), Localization.t(str(summary.get("difficulty", "normal")))], 17, UIStyle.MUTED)
	track_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(track_label)
	box.add_child(UIStyle.separator())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 55)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	_add_stat(grid, Localization.t("time"), _format_time(float(summary.get("time", 0))))
	_add_stat(grid, Localization.t("best_lap"), _format_time(float(summary.get("best_lap", 0))))
	_add_stat(grid, Localization.t("overtake"), str(summary.get("overtakes", 0)))
	_add_stat(grid, Localization.t("drift"), UIStyle.format_number(int(summary.get("drift_points", 0))))
	_add_stat(grid, Localization.t("reward"), "+%s HC" % UIStyle.format_number(int(summary.get("reward", 0))))
	_add_stat(grid, Localization.t("xp"), "+%d XP" % int(summary.get("xp_reward", 0)))
	if bool(summary.get("new_record", false)):
		var record := UIStyle.label("★ NEW TRACK RECORD ★", 21, Color(1.0, 0.75, 0.1))
		record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(record)
	box.add_child(UIStyle.separator())
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_add_button(row, Localization.t("race_again"), _race_again)
	_add_button(row, Localization.t("watch_replay"), _watch_replay)
	_add_button(row, Localization.t("continue"), _continue)
	var save_label := UIStyle.label("✓ PROGRESS SAVED LOCALLY", 13, Color(0.4, 0.85, 0.5))
	save_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(save_label)
	if position == 1:
		Audio.play_win()
	else:
		Audio.play_ui()

func _add_stat(grid: GridContainer, key: String, value: String) -> void:
	grid.add_child(UIStyle.label(key, 16, UIStyle.MUTED))
	var value_label := UIStyle.label(value, 21)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(value_label)

func _add_button(row: HBoxContainer, text: String, callback: Callable) -> void:
	var button := UIStyle.button(text, 16)
	button.custom_minimum_size = Vector2(195, 46)
	button.pressed.connect(func(): Audio.play_ui(); callback.call())
	row.add_child(button)

func _race_again() -> void:
	GameState.next_race_config = config.duplicate(true)
	var app = get_tree().root.get_node_or_null("App")
	if app:
		app.goto_race()

func _watch_replay() -> void:
	var app = get_tree().root.get_node_or_null("App")
	if app:
		app.goto_replay()

func _continue() -> void:
	var app = get_tree().root.get_node_or_null("App")
	if app:
		if str(config.get("return_to", "")) == "championship":
			app.goto_championships()
		elif config.has("event_id"):
			app.goto_career()
		else:
			app.goto_main_menu()

func _format_time(seconds: float) -> String:
	if seconds <= 0.0:
		return "--:--.---"
	return "%02d:%02d.%03d" % [int(seconds) / 60, int(seconds) % 60, int(fmod(seconds, 1.0) * 1000.0)]