extends Control
## Five-stage offline career with real race configurations and unlock rules.

const EVENTS := [
	{"id": "tutorial", "name": "01  ROOKIE ORIENTATION", "track": "city_gp", "mode": "circuit", "difficulty": "easy", "opponents": 2, "laps": 2, "target": 3, "bonus": 1200, "description": "Learn braking, racing lines and clean overtakes in a short city event."},
	{"id": "city_nights", "name": "02  CITY NIGHTS", "track": "city_gp", "mode": "circuit", "difficulty": "normal", "opponents": 4, "laps": 3, "target": 3, "bonus": 1800, "description": "A full downtown race under neon lights. Traffic barriers are unforgiving."},
	{"id": "coastal_run", "name": "03  COASTAL RUN", "track": "coastal_sprint", "mode": "sprint", "difficulty": "normal", "opponents": 4, "laps": 1, "target": 3, "bonus": 2400, "description": "Point-to-point sprint along the coast. One stage, no second chances."},
	{"id": "mountain_king", "name": "04  MOUNTAIN KING", "track": "mountain_pass", "mode": "circuit", "difficulty": "hard", "opponents": 5, "laps": 3, "target": 2, "bonus": 3200, "description": "Technical hairpins, elevation and hard AI. A podium is not enough: finish top two."},
	{"id": "hamo_pro", "name": "05  HAMO PRO SERIES", "track": "pro_circuit", "mode": "circuit", "difficulty": "pro", "opponents": 7, "laps": 4, "target": 1, "bonus": 6000, "description": "The final professional examination. Win against a full seven-car grid."},
]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.009, 0.01, 0.014)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var red_bar := ColorRect.new()
	red_bar.color = Color(0.45, 0.005, 0.025)
	red_bar.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	red_bar.offset_right = 10
	add_child(red_bar)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 70)
	margin.add_theme_constant_override("margin_right", 70)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 34)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	header.add_child(UIStyle.title(Localization.t("career"), 42))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var back := UIStyle.button(Localization.t("back"), 17)
	back.pressed.connect(func(): get_tree().root.get_node("App").call("goto_main_menu"))
	header.add_child(back)
	box.add_child(UIStyle.label("%s  //  %d/5  //  %s %d" % [Localization.t("career_progress"), GameState.data["career_completed"].size(), Localization.t("level"), GameState.data["profile"]["level"]], 17, UIStyle.MUTED))
	box.add_child(UIStyle.separator())
	for i: int in EVENTS.size():
		_event_row(box, EVENTS[i], i)

func _event_row(parent: VBoxContainer, event: Dictionary, index: int) -> void:
	var unlocked := GameState.career_unlocked(index)
	var completed: bool = str(event["id"]) in GameState.data["career_completed"]
	var panel := UIStyle.panel(0.9 if unlocked else 0.65)
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)
	var info := VBoxContainer.new()
	info.custom_minimum_size.x = 780
	row.add_child(info)
	var title := UIStyle.label("%s  %s" % [event["name"], "✓" if completed else ("" if unlocked else "🔒")], 22, UIStyle.RED if unlocked else UIStyle.MUTED)
	info.add_child(title)
	info.add_child(UIStyle.label(str(event["description"]), 14, UIStyle.MUTED))
	info.add_child(UIStyle.label("%s  //  %s  //  TOP %d  //  +%s HC" % [TrackCatalog.get_track(str(event["track"])).display_name, str(event["difficulty"]).to_upper(), int(event["target"]), UIStyle.format_number(int(event["bonus"]))], 14, Color(1.0, 0.75, 0.15)))
	var button := UIStyle.button("RACE" if not completed else "RACE AGAIN", 17)
	button.custom_minimum_size = Vector2(160, 52)
	button.disabled = not unlocked
	button.pressed.connect(func(): _start_event(event))
	row.add_child(button)

func _start_event(event: Dictionary) -> void:
	GameState.next_race_config = {
		"track_id": event["track"], "mode": event["mode"], "difficulty": event["difficulty"],
		"opponents": event["opponents"], "laps": event["laps"],
		"weather": "rain" if str(event["id"]) == "mountain_king" else "clear",
		"time": "night" if str(event["id"]) == "city_nights" else "day",
		"event_id": event["id"], "target_position": event["target"], "event_bonus": event["bonus"],
	}
	Audio.play_ui()
	get_tree().root.get_node("App").call("goto_race")