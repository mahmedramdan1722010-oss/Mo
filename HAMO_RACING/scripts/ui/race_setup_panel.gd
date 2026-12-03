extends Control
## Quick race / time-trial setup. Every option feeds the real race session.

signal close_requested

var mode := "circuit"
var tracks: Array[TrackData] = []
var selected_track: TrackData
var track_option: OptionButton
var difficulty_option: OptionButton
var mode_option: OptionButton
var opponents_slider: HSlider
var opponents_label: Label
var laps_spin: SpinBox
var weather_option: OptionButton
var time_option: OptionButton
var car_option: OptionButton
var description_label: Label
var start_button: Button
var lock_label: Label
var car_label: Label

func setup(requested_mode: String) -> void:
	mode = requested_mode

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tracks = TrackCatalog.all_tracks()
	selected_track = tracks[0]
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UIStyle.panel(0.98)
	panel.custom_minimum_size = Vector2(760, 650)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	header.add_child(UIStyle.title(Localization.t("race_setup"), 34))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var close := UIStyle.small_button(Localization.t("back"))
	close.pressed.connect(func(): close_requested.emit())
	header.add_child(close)
	box.add_child(UIStyle.separator())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	grid.add_child(UIStyle.label(Localization.t("track"), 16, UIStyle.MUTED))
	var track_names: Array[String] = []
	for track: TrackData in tracks:
		track_names.append("%s  [LV %d]" % [track.display_name, track.unlock_level])
	track_option = UIStyle.option(track_names, 0)
	track_option.item_selected.connect(_track_selected)
	grid.add_child(track_option)
	grid.add_child(UIStyle.label("MODE", 16, UIStyle.MUTED))
	mode_option = UIStyle.option(["CIRCUIT", "ELIMINATION"], 0)
	mode_option.item_selected.connect(func(_index: int): _update_mode())
	grid.add_child(mode_option)
	grid.add_child(UIStyle.label(Localization.t("difficulty"), 16, UIStyle.MUTED))
	difficulty_option = UIStyle.option(["EASY", "NORMAL", "HARD", "PRO"], 1)
	grid.add_child(difficulty_option)
	grid.add_child(UIStyle.label(Localization.t("opponents"), 16, UIStyle.MUTED))
	var opponent_row := HBoxContainer.new()
	opponents_slider = UIStyle.slider(0, 7, 5, 1)
	opponents_slider.custom_minimum_size.x = 180
	opponents_slider.value_changed.connect(func(value: float): opponents_label.text = str(int(value)))
	opponent_row.add_child(opponents_slider)
	opponents_label = UIStyle.label("5", 18)
	opponent_row.add_child(opponents_label)
	grid.add_child(opponent_row)
	grid.add_child(UIStyle.label(Localization.t("laps"), 16, UIStyle.MUTED))
	laps_spin = SpinBox.new()
	laps_spin.min_value = 1
	laps_spin.max_value = 10
	laps_spin.value = selected_track.default_laps
	laps_spin.custom_minimum_size = Vector2(240, 40)
	grid.add_child(laps_spin)
	grid.add_child(UIStyle.label(Localization.t("weather"), 16, UIStyle.MUTED))
	weather_option = UIStyle.option(["CLEAR", "CLOUDY", "RAIN"], 0)
	grid.add_child(weather_option)
	grid.add_child(UIStyle.label("TIME", 16, UIStyle.MUTED))
	time_option = UIStyle.option(["DAY", "SUNSET", "NIGHT", "SUNRISE"], 0)
	grid.add_child(time_option)
	grid.add_child(UIStyle.label("CAR", 16, UIStyle.MUTED))
	car_option = OptionButton.new()
	car_option.custom_minimum_size = Vector2(240, 40)
	var selected_car_index := 0
	var owned_index := 0
	for car: CarData in CarCatalog.all_cars():
		if GameState.owns_car(car.id):
			car_option.add_item(car.display_name)
			car_option.set_item_metadata(car_option.item_count - 1, car.id)
			if car.id == GameState.selected_car_id():
				selected_car_index = owned_index
			owned_index += 1
	car_option.select(selected_car_index)
	car_option.item_selected.connect(func(index: int):
		GameState.select_car(str(car_option.get_item_metadata(index)))
		_refresh_car()
	)
	grid.add_child(car_option)
	description_label = UIStyle.label("", 15, UIStyle.MUTED)
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description_label.custom_minimum_size = Vector2(690, 52)
	box.add_child(description_label)
	car_label = UIStyle.label("", 17)
	box.add_child(car_label)
	lock_label = UIStyle.label("", 16, UIStyle.RED)
	box.add_child(lock_label)
	box.add_child(UIStyle.separator())
	start_button = UIStyle.button(Localization.t("start_race"), 24)
	start_button.custom_minimum_size.y = 56
	start_button.pressed.connect(_start)
	box.add_child(start_button)
	var hint := UIStyle.label("Keyboard: WASD / arrows • Gamepad: stick + triggers • Touch controls available in Settings", 13, UIStyle.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	_track_selected(0)
	_refresh_car()

func _track_selected(index: int) -> void:
	selected_track = tracks[index]
	laps_spin.value = selected_track.default_laps
	description_label.text = "%s  //  %.2f km  //  %s" % [selected_track.description, selected_track.estimated_length() / 1000.0, selected_track.environment.to_upper()]
	var locked := int(GameState.data["profile"]["level"]) < selected_track.unlock_level
	lock_label.text = "%s %d" % [Localization.t("unlock_level"), selected_track.unlock_level] if locked else ""
	start_button.disabled = locked
	_update_mode()

func _update_mode() -> void:
	if mode == "time_trial":
		mode_option.disabled = true
		mode_option.select(0)
		opponents_slider.editable = false
		opponents_slider.value = 0
	elif not selected_track.closed:
		mode_option.disabled = true
		mode_option.select(0)
		opponents_slider.editable = true
		laps_spin.editable = false
		laps_spin.value = 1
	else:
		mode_option.disabled = false
		opponents_slider.editable = true
		laps_spin.editable = true

func _refresh_car() -> void:
	var car := GameState.selected_car()
	car_label.text = "SELECTED: %s  //  %s  //  PI %d  //  %d HP" % [car.display_name, car.category.to_upper(), car.performance_index(), GameState.effective_stats(car.id)["horsepower"]]

func _start() -> void:
	if int(GameState.data["profile"]["level"]) < selected_track.unlock_level:
		return
	var actual_mode := mode
	if mode != "time_trial":
		if not selected_track.closed:
			actual_mode = "sprint"
		elif mode_option.selected == 1:
			actual_mode = "elimination"
	var difficulty: String = ["easy", "normal", "hard", "pro"][difficulty_option.selected]
	GameState.next_race_config = {
		"track_id": selected_track.id, "mode": actual_mode, "difficulty": difficulty,
		"opponents": int(opponents_slider.value), "laps": int(laps_spin.value),
		"weather": ["clear", "cloudy", "rain"][weather_option.selected],
		"time": ["day", "sunset", "night", "sunrise"][time_option.selected],
	}
	Audio.play_ui()
	get_tree().root.get_node("App").call("goto_race")