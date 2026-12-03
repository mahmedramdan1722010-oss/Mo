extends Node3D
## Transform-based race replay with chase/cinematic/side cameras and highlights.

var track: TrackBuilder
var camera: ChaseCamera
var replay_cars := {}
var play_time := 0.0
var playing := true
var playback_speed := 1.0
var duration := 0.0
var timeline: HSlider
var time_label: Label
var play_button: Button
var speed_button: Button
var _dragging := false

func _ready() -> void:
	if not Replay.has_replay():
		_show_empty()
		return
	var data: Dictionary = Replay.recording
	duration = float(data.get("duration", 0.0))
	track = TrackBuilder.new()
	track.name = "ReplayTrack"
	add_child(track)
	track.build(TrackCatalog.get_track(str(data.get("track_id", "city_gp"))))
	track.set_quality(str(GameState.data["settings"].get("quality", "high")))
	var weather := WeatherSystem.new()
	add_child(weather)
	_spawn_replay_cars(data)
	weather.configure(track, str(GameState.data["settings"].get("weather", "clear")), str(GameState.data["settings"].get("time", "day")), replay_cars.get("player", null))
	camera = ChaseCamera.new()
	camera.target = replay_cars.get("player", replay_cars.values()[0])
	add_child(camera)
	camera.make_current()
	_build_ui()

func _spawn_replay_cars(data: Dictionary) -> void:
	for racer_id: String in data["cars"]:
		var info: Dictionary = data["cars"][racer_id]
		var car_data := CarCatalog.get_car(str(info["car_id"]))
		if car_data == null:
			continue
		var node := Node3D.new()
		node.name = "Replay_" + racer_id
		var visual := CarVisuals.build_body(car_data, Color.html(str(info["color"])), bool(info["player"]), false)
		node.add_child(visual)
		for wheel_spec: Dictionary in [
			{"pos": Vector3(-0.84, 0.0, -1.36), "front": true},
			{"pos": Vector3(0.84, 0.0, -1.36), "front": true},
			{"pos": Vector3(-0.84, 0.0, 1.34), "front": false},
			{"pos": Vector3(0.84, 0.0, 1.34), "front": false},
		]:
			var wheel := Node3D.new()
			wheel.position = wheel_spec["pos"]
			node.add_child(wheel)
			CarVisuals.add_wheel_visual(wheel, int(info["wheel"]), 0.36 * car_data.model_scale, 0.25)
		add_child(node)
		replay_cars[racer_id] = node

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var top := UIStyle.panel(0.8)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 18
	top.offset_right = -18
	top.offset_top = 16
	top.offset_bottom = 78
	root.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	top.add_child(row)
	row.add_child(UIStyle.label("★ REPLAY", 25, UIStyle.RED))
	play_button = UIStyle.small_button("PAUSE")
	play_button.pressed.connect(_toggle_play)
	row.add_child(play_button)
	speed_button = UIStyle.small_button("1.0×")
	speed_button.pressed.connect(_cycle_speed)
	row.add_child(speed_button)
	var camera_button := UIStyle.small_button("CAMERA")
	camera_button.pressed.connect(func(): camera.cycle_mode())
	row.add_child(camera_button)
	var highlight_button := UIStyle.small_button("NEXT HIGHLIGHT")
	highlight_button.pressed.connect(_next_highlight)
	row.add_child(highlight_button)
	time_label = UIStyle.label("00:00.000", 19)
	time_label.custom_minimum_size.x = 160
	row.add_child(time_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var exit_button := UIStyle.small_button(Localization.t("back"))
	exit_button.pressed.connect(func(): get_tree().root.get_node("App").call("goto_main_menu"))
	row.add_child(exit_button)
	var bottom := UIStyle.panel(0.78)
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 100
	bottom.offset_right = -100
	bottom.offset_top = -72
	bottom.offset_bottom = -22
	root.add_child(bottom)
	timeline = HSlider.new()
	timeline.min_value = 0
	timeline.max_value = maxf(duration, 0.1)
	timeline.step = 0.01
	timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timeline.drag_started.connect(func(): _dragging = true)
	timeline.drag_ended.connect(func(_changed: bool): _dragging = false)
	timeline.value_changed.connect(_timeline_changed)
	bottom.add_child(timeline)
	var hint := UIStyle.label("C CAMERA  •  SPACE PLAY/PAUSE  •  ← → SEEK", 14, UIStyle.MUTED)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position = Vector2(20, -28)
	root.add_child(hint)

func _show_empty() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var box := VBoxContainer.new()
	center.add_child(box)
	box.add_child(UIStyle.title(Localization.t("no_replay"), 36))
	var back := UIStyle.button(Localization.t("back"))
	back.pressed.connect(func(): get_tree().root.get_node("App").call("goto_main_menu"))
	box.add_child(back)

func _process(delta: float) -> void:
	if duration <= 0.0:
		return
	if playing:
		play_time += delta * playback_speed
		if play_time >= duration:
			play_time = duration
			playing = false
			play_button.text = "PLAY"
	var sample := Replay.sample_at(play_time)
	for racer_id: String in replay_cars:
		if sample.has(racer_id):
			var node: Node3D = replay_cars[racer_id]
			node.global_position = sample[racer_id]["position"]
			node.global_transform.basis = Basis(sample[racer_id]["quaternion"])
	if timeline and not _dragging:
		timeline.value = play_time
	if time_label:
		time_label.text = "%s / %s" % [_format(play_time), _format(duration)]

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("camera_cycle") and camera:
		camera.cycle_mode()
	elif event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_SPACE:
			_toggle_play()
		elif event.physical_keycode == KEY_LEFT:
			play_time = maxf(0.0, play_time - 5.0)
		elif event.physical_keycode == KEY_RIGHT:
			play_time = minf(duration, play_time + 5.0)

func _toggle_play() -> void:
	playing = not playing
	if play_button:
		play_button.text = "PAUSE" if playing else "PLAY"

func _cycle_speed() -> void:
	var speeds := [0.5, 1.0, 2.0]
	var index := speeds.find(playback_speed)
	playback_speed = speeds[(index + 1) % speeds.size()]
	speed_button.text = "%.1f×" % playback_speed

func _next_highlight() -> void:
	var events: Array = Replay.recording.get("events", [])
	for event: Dictionary in events:
		if float(event["t"]) > play_time + 0.5:
			play_time = maxf(0.0, float(event["t"]) - 2.0)
			camera.set_mode(4 if str(event["kind"]) == "overtake" else 3)
			return
	if not events.is_empty():
		play_time = maxf(0.0, float(events[0]["t"]) - 2.0)

func _timeline_changed(value: float) -> void:
	if _dragging:
		play_time = value

func _format(seconds: float) -> String:
	return "%02d:%02d.%03d" % [int(seconds) / 60, int(seconds) % 60, int(fmod(seconds, 1.0) * 1000.0)]