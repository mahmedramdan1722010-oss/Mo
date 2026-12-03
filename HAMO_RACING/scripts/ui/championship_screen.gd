extends Control
## Multi-race championships with persistent points and final bonuses.

const CHAMPIONSHIPS := [
	{
		"id": "city_club", "name": "CITY CLUB CHAMPIONSHIP", "unlock": 1, "bonus": 2500,
		"description": "Three downtown rounds. Consistency beats one lucky victory.",
		"races": [
			{"track": "city_gp", "mode": "circuit", "difficulty": "easy", "opponents": 4, "laps": 2, "weather": "clear", "time": "day"},
			{"track": "city_gp", "mode": "circuit", "difficulty": "normal", "opponents": 5, "laps": 3, "weather": "rain", "time": "sunset"},
			{"track": "city_gp", "mode": "elimination", "difficulty": "normal", "opponents": 5, "laps": 5, "weather": "clear", "time": "night"},
		],
	},
	{
		"id": "mountain_masters", "name": "MOUNTAIN MASTERS", "unlock": 3, "bonus": 6000,
		"description": "Coast, mountain and professional circuit in one demanding series.",
		"races": [
			{"track": "coastal_sprint", "mode": "sprint", "difficulty": "hard", "opponents": 5, "laps": 1, "weather": "clear", "time": "sunrise"},
			{"track": "mountain_pass", "mode": "circuit", "difficulty": "hard", "opponents": 6, "laps": 3, "weather": "rain", "time": "day"},
			{"track": "pro_circuit", "mode": "circuit", "difficulty": "hard", "opponents": 7, "laps": 3, "weather": "clear", "time": "sunset"},
		],
	},
	{
		"id": "hamo_elite", "name": "HAMO ELITE CUP", "unlock": 5, "bonus": 12000,
		"description": "Three pro-level showdowns for drivers chasing the HAMO legend.",
		"races": [
			{"track": "mountain_pass", "mode": "circuit", "difficulty": "pro", "opponents": 7, "laps": 4, "weather": "clear", "time": "night"},
			{"track": "pro_circuit", "mode": "circuit", "difficulty": "pro", "opponents": 7, "laps": 4, "weather": "rain", "time": "sunset"},
			{"track": "pro_circuit", "mode": "elimination", "difficulty": "pro", "opponents": 7, "laps": 6, "weather": "clear", "time": "day"},
		],
	},
]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.009, 0.01, 0.014)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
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
	header.add_child(UIStyle.title(Localization.t("championships"), 38))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var back := UIStyle.button(Localization.t("back"), 17)
	back.pressed.connect(func(): get_tree().root.get_node("App").call("goto_main_menu"))
	header.add_child(back)
	box.add_child(UIStyle.label("Points: 10 / 8 / 6 / 5 / 4 / 3 / 2 / 1  •  Progress is saved after every round", 15, UIStyle.MUTED))
	box.add_child(UIStyle.separator())
	for championship: Dictionary in CHAMPIONSHIPS:
		_championship_row(box, championship)

func _championship_row(parent: VBoxContainer, championship: Dictionary) -> void:
	var unlocked := int(GameState.data["profile"]["level"]) >= int(championship["unlock"])
	var state: Dictionary = GameState.data["championships"].get(championship["id"], {"race_index": 0, "points": 0, "history": [], "completed": false})
	var race_index := int(state.get("race_index", 0))
	var completed := bool(state.get("completed", false))
	var panel := UIStyle.panel(0.9 if unlocked else 0.62)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	panel.add_child(box)
	var row := HBoxContainer.new()
	box.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UIStyle.label("%s  %s" % [championship["name"], "✓" if completed else ("" if unlocked else "🔒")], 23, UIStyle.RED if unlocked else UIStyle.MUTED))
	info.add_child(UIStyle.label(str(championship["description"]), 14, UIStyle.MUTED))
	info.add_child(UIStyle.label("ROUND %d/%d  //  %d POINTS  //  FINAL BONUS %s HC" % [mini(race_index + 1, championship["races"].size()), championship["races"].size(), int(state.get("points", 0)), UIStyle.format_number(int(championship["bonus"]))], 15, Color(1.0, 0.75, 0.15)))
	var button := UIStyle.button("COMPLETED" if completed else ("CONTINUE" if race_index > 0 else "START"), 17)
	button.custom_minimum_size = Vector2(175, 54)
	button.disabled = not unlocked
	button.pressed.connect(func(): _start(championship, completed))
	row.add_child(button)
	var rounds := HBoxContainer.new()
	rounds.add_theme_constant_override("separation", 8)
	box.add_child(rounds)
	for i: int in championship["races"].size():
		var race: Dictionary = championship["races"][i]
		var result := ""
		if i < state.get("history", []).size():
			result = "  P%d" % int(state["history"][i]["position"])
		rounds.add_child(UIStyle.label("R%d: %s%s" % [i + 1, TrackCatalog.get_track(str(race["track"])).display_name, result], 13, UIStyle.MUTED))

func _start(championship: Dictionary, restart: bool) -> void:
	var id := str(championship["id"])
	var state: Dictionary = GameState.data["championships"].get(id, {"race_index": 0, "points": 0, "history": [], "completed": false})
	if restart:
		state = {"race_index": 0, "points": 0, "history": [], "completed": false}
		GameState.data["championships"][id] = state
	var race_index := int(state.get("race_index", 0))
	if race_index >= championship["races"].size():
		return
	var race: Dictionary = championship["races"][race_index]
	var final: bool = race_index == championship["races"].size() - 1
	GameState.active_championship = {"id": id, "race_index": race_index}
	GameState.next_race_config = {
		"track_id": race["track"], "mode": race["mode"], "difficulty": race["difficulty"],
		"opponents": race["opponents"], "laps": race["laps"], "weather": race["weather"], "time": race["time"],
		"championship_id": id, "championship_race_index": race_index,
		"championship_final": final, "championship_bonus": int(championship["bonus"]) if final else 0,
		"return_to": "championship",
	}
	GameState.save()
	Audio.play_ui()
	get_tree().root.get_node("App").call("goto_race")