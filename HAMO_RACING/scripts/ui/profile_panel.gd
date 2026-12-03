extends Control
## Driver profile, statistics, achievements, daily challenge and records.

signal close_requested

var name_edit: LineEdit
var stats_box: VBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.76)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UIStyle.panel(0.98)
	panel.custom_minimum_size = Vector2(850, 660)
	center.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	panel.add_child(outer)
	var header := HBoxContainer.new()
	outer.add_child(header)
	header.add_child(UIStyle.title(Localization.t("profile"), 34))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var close := UIStyle.small_button(Localization.t("back"))
	close.pressed.connect(func(): close_requested.emit())
	header.add_child(close)
	outer.add_child(UIStyle.separator())
	var name_row := HBoxContainer.new()
	outer.add_child(name_row)
	name_row.add_child(UIStyle.label(Localization.t("profile_name"), 16, UIStyle.MUTED))
	name_edit = LineEdit.new()
	name_edit.text = str(GameState.data["profile"]["name"])
	name_edit.max_length = 18
	name_edit.custom_minimum_size = Vector2(260, 40)
	name_row.add_child(name_edit)
	var save_name := UIStyle.small_button("SAVE")
	save_name.pressed.connect(func(): GameState.set_player_name(name_edit.text); _refresh())
	name_row.add_child(save_name)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(800, 525)
	outer.add_child(scroll)
	stats_box = VBoxContainer.new()
	stats_box.custom_minimum_size.x = 780
	stats_box.add_theme_constant_override("separation", 12)
	scroll.add_child(stats_box)
	_refresh()

func _refresh() -> void:
	for child: Node in stats_box.get_children():
		child.queue_free()
	var profile: Dictionary = GameState.data["profile"]
	var overview := UIStyle.title("%s  //  LV %d  //  %s HC" % [profile["name"], profile["level"], UIStyle.format_number(int(profile["coins"]))], 25, UIStyle.RED)
	stats_box.add_child(overview)
	var xp := ProgressBar.new()
	xp.max_value = GameState.xp_to_next()
	xp.value = int(profile["xp"])
	xp.show_percentage = true
	xp.custom_minimum_size.y = 24
	stats_box.add_child(xp)
	var stats: Dictionary = GameState.data["stats"]
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 8)
	stats_box.add_child(grid)
	for item: Array in [
		["RACES", int(stats.get("races", 0))], ["WINS", int(stats.get("wins", 0))],
		["PODIUMS", int(stats.get("podiums", 0))], ["OVERTAKES", int(stats.get("overtakes", 0))],
		["DISTANCE", "%.1f km" % float(stats.get("distance_km", 0.0))],
		["DRIFT PTS", UIStyle.format_number(int(stats.get("drift_points", 0)))],
		["CARS", "%d/10" % _owned_count()], ["CAREER", "%d/5" % GameState.data["career_completed"].size()],
	]:
		grid.add_child(UIStyle.label(str(item[0]), 13, UIStyle.MUTED))
		grid.add_child(UIStyle.label(str(item[1]), 18))
	_section("DAILY CHALLENGE")
	var daily := GameState.get_daily_challenge()
	var target := 1500 if str(daily.get("type", "")) == "drift_points" else 1
	stats_box.add_child(UIStyle.label("%s  //  %d/%d  //  %s  //  +750 HC" % [str(daily.get("type", "finish_race")).replace("_", " ").to_upper(), int(daily.get("progress", 0)), target, "COMPLETE" if bool(daily.get("completed", false)) else "IN PROGRESS",], 17, Color(0.4, 0.9, 0.55) if bool(daily.get("completed", false)) else UIStyle.WHITE))
	_section("BEST LAPS")
	for track: TrackData in TrackCatalog.all_tracks():
		var best := float(GameState.data["best_times"].get(track.id, 0.0))
		stats_box.add_child(UIStyle.label("%s  //  %s" % [track.display_name, _format(best)], 16))
	_section("ACHIEVEMENTS")
	var achievements := {
		"first_race": "FIRST RACE", "first_win": "FIRST VICTORY", "collector": "CAR COLLECTOR",
		"tuner": "TUNER", "champion": "CHAMPION",
	}
	for id: String in achievements:
		var unlocked := bool(GameState.data["achievements"].get(id, false))
		stats_box.add_child(UIStyle.label("%s  %s" % ["★" if unlocked else "☆", achievements[id]], 16, Color(1.0, 0.76, 0.1) if unlocked else UIStyle.MUTED))
	if not GameState.save_notice.is_empty():
		stats_box.add_child(UIStyle.label(GameState.save_notice, 14, UIStyle.RED))

func _section(text: String) -> void:
	stats_box.add_child(UIStyle.separator())
	stats_box.add_child(UIStyle.label(text, 19, UIStyle.RED))

func _owned_count() -> int:
	var count := 0
	for car: CarData in CarCatalog.all_cars():
		if GameState.owns_car(car.id):
			count += 1
	return count

func _format(seconds: float) -> String:
	if seconds <= 0:
		return "--:--.---"
	return "%02d:%02d.%03d" % [int(seconds) / 60, int(seconds) % 60, int(fmod(seconds, 1.0) * 1000.0)]