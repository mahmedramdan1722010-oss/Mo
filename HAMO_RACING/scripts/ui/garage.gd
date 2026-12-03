extends Node3D
## Interactive 3D garage: rotate, zoom, paint, wheels, buy cars and upgrades.

var turntable: Node3D
var camera: Camera3D
var car_data: CarData
var car_option: OptionButton
var content: VBoxContainer
var stats_box: VBoxContainer
var action_button: Button
var price_label: Label
var car_title: Label
var toast_label: Label
var current_tab := "CAR"
var camera_yaw := 0.65
var camera_pitch := 0.28
var camera_distance := 7.4
var _toast_timer := 0.0

const PAINTS := [
	"d9081c", "f2f2ed", "111318", "87919c", "173b70", "e09a16",
	"159b83", "6822a6", "e36b1c", "315c2a", "d7b56d", "356fa0",
]

func _ready() -> void:
	car_data = GameState.selected_car()
	if car_data == null:
		car_data = CarCatalog.get_car("hamo_gt")
	current_tab = "CAR" if GameState.garage_mode == "cars" else "UPGRADES"
	_build_showroom()
	_build_ui()
	_rebuild_car()
	_refresh_all()
	GameState.toast_requested.connect(show_toast)
	GameState.coins_changed.connect(func(_value: int): _refresh_all())

func _build_showroom() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.008, 0.009, 0.013)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.25, 0.26, 0.3)
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	world.environment = environment
	add_child(world)
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(100, 100)
	floor.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.02, 0.022, 0.026)
	floor_mat.metallic = 0.5
	floor_mat.roughness = 0.3
	floor.material_override = floor_mat
	add_child(floor)
	var platform := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 3.45
	cylinder.bottom_radius = 3.55
	cylinder.height = 0.14
	cylinder.radial_segments = 64
	platform.mesh = cylinder
	platform.position.y = 0.07
	platform.material_override = floor_mat
	add_child(platform)
	var ring := MeshInstance3D.new()
	ring.mesh = TorusMesh.new()
	(ring.mesh as TorusMesh).inner_radius = 3.35
	(ring.mesh as TorusMesh).outer_radius = 3.41
	ring.position.y = 0.16
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = UIStyle.RED
	ring_mat.emission_enabled = true
	ring_mat.emission = UIStyle.RED
	ring_mat.emission_energy_multiplier = 3.5
	ring.material_override = ring_mat
	add_child(ring)
	turntable = Node3D.new()
	turntable.position.y = 0.18
	add_child(turntable)
	for i: int in 5:
		var light := SpotLight3D.new()
		light.position = Vector3(cos(float(i) * TAU / 5.0) * 5.0, 5.0, sin(float(i) * TAU / 5.0) * 5.0)
		light.rotation_degrees = Vector3(-58, rad_to_deg(float(i) * TAU / 5.0), 0)
		light.light_energy = 5.0
		light.light_color = Color(0.86, 0.9, 1.0)
		light.spot_range = 18.0
		light.spot_angle = 42.0
		add_child(light)
	var red := OmniLight3D.new()
	red.position = Vector3(0, 1.4, 4)
	red.light_color = UIStyle.RED
	red.light_energy = 3.5
	red.omni_range = 10.0
	add_child(red)
	camera = Camera3D.new()
	camera.fov = 44.0
	add_child(camera)
	_update_camera()

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var left := UIStyle.panel(0.93)
	left.offset_left = 20
	left.offset_top = 18
	left.offset_right = 445
	left.offset_bottom = 702
	root.add_child(left)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	left.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	header.add_child(UIStyle.title(Localization.t("garage"), 31))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var back := UIStyle.small_button(Localization.t("back"))
	back.pressed.connect(func(): get_tree().root.get_node("App").call("goto_main_menu"))
	header.add_child(back)
	car_title = UIStyle.label("", 20, UIStyle.RED)
	box.add_child(car_title)
	car_option = OptionButton.new()
	car_option.custom_minimum_size = Vector2(390, 38)
	for car: CarData in CarCatalog.all_cars():
		car_option.add_item("%s  [%s]%s" % [car.display_name, car.category.to_upper(), "" if GameState.owns_car(car.id) else "  🔒 LV%d" % car.unlock_level])
	car_option.item_selected.connect(_select_car_index)
	box.add_child(car_option)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 7)
	box.add_child(nav)
	var previous := UIStyle.small_button("◀ PREV")
	previous.pressed.connect(func(): _cycle_car(-1))
	nav.add_child(previous)
	var next := UIStyle.small_button("NEXT ▶")
	next.pressed.connect(func(): _cycle_car(1))
	nav.add_child(next)
	action_button = UIStyle.button("", 17)
	action_button.custom_minimum_size = Vector2(140, 40)
	action_button.pressed.connect(_car_action)
	nav.add_child(action_button)
	price_label = UIStyle.label("", 13, UIStyle.MUTED)
	box.add_child(price_label)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	box.add_child(tabs)
	for tab: String in ["CAR", "UPGRADES", "STATS"]:
		var button := UIStyle.small_button(tab)
		button.custom_minimum_size.x = 122
		button.pressed.connect(func(): _set_tab(tab))
		tabs.add_child(button)
	box.add_child(UIStyle.separator())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(390, 365)
	box.add_child(scroll)
	content = VBoxContainer.new()
	content.custom_minimum_size.x = 375
	content.add_theme_constant_override("separation", 9)
	scroll.add_child(content)
	# Right-side telemetry panel.
	var right := UIStyle.panel(0.88)
	right.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	right.offset_left = -292
	right.offset_right = -18
	right.offset_top = 18
	right.offset_bottom = -18
	root.add_child(right)
	stats_box = VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 12)
	right.add_child(stats_box)
	toast_label = UIStyle.title("", 21, Color(1.0, 0.75, 0.1))
	toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_label.offset_left = -380
	toast_label.offset_right = 380
	toast_label.offset_top = 24
	toast_label.offset_bottom = 70
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(toast_label)
	var hint := UIStyle.label("DRAG CAR TO ROTATE  •  MOUSE WHEEL TO ZOOM  •  VISUAL PARTS & UPGRADES APPLY IN RACES", 12, UIStyle.MUTED)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_left = 450
	hint.offset_right = -300
	hint.offset_top = -28
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint)

func _select_car_index(index: int) -> void:
	car_data = CarCatalog.all_cars()[index]
	_rebuild_car()
	_refresh_all()
	Audio.play_ui()

func _cycle_car(direction: int) -> void:
	var cars := CarCatalog.all_cars()
	var index := cars.find(car_data)
	car_option.select(posmod(index + direction, cars.size()))
	_select_car_index(car_option.selected)

func _car_action() -> void:
	if GameState.owns_car(car_data.id):
		GameState.select_car(car_data.id)
		show_toast("%s %s" % [car_data.display_name, Localization.t("selected")])
	else:
		GameState.purchase_car(car_data.id)
	_rebuild_car()
	_refresh_all()

func _set_tab(tab: String) -> void:
	current_tab = tab
	_build_tab()
	Audio.play_ui()

func _refresh_all() -> void:
	if car_data == null:
		return
	car_title.text = "%s  //  %s" % [car_data.display_name, car_data.category.to_upper()]
	car_option.select(CarCatalog.all_cars().find(car_data))
	var owned := GameState.owns_car(car_data.id)
	action_button.text = Localization.t("selected") if owned and GameState.selected_car_id() == car_data.id else (Localization.t("select") if owned else "%s  %s HC" % [Localization.t("buy"), UIStyle.format_number(car_data.price)])
	price_label.text = "%d HP  //  %d KG  //  UNLOCK LV %d  //  %s" % [GameState.effective_stats(car_data.id).get("horsepower", car_data.horsepower), int(car_data.mass_kg), car_data.unlock_level, "OWNED" if owned else "LOCKED"]
	_build_tab()
	_build_stats()

func _build_tab() -> void:
	for child: Node in content.get_children():
		child.queue_free()
	match current_tab:
		"CAR": _build_car_tab()
		"UPGRADES": _build_upgrades_tab()
		"STATS": _build_stats_tab()

func _build_car_tab() -> void:
	content.add_child(UIStyle.label(car_data.description, 14, UIStyle.MUTED))
	content.add_child(UIStyle.separator())
	content.add_child(UIStyle.label(Localization.t("paint"), 17, UIStyle.RED))
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	content.add_child(grid)
	for html: String in PAINTS:
		var swatch := Button.new()
		swatch.custom_minimum_size = Vector2(52, 36)
		swatch.tooltip_text = "#" + html
		var style := StyleBoxFlat.new()
		style.bg_color = Color.html(html)
		style.border_color = Color.WHITE if html == str(GameState.get_car_state(car_data.id).get("paint", "")) else Color(0.25, 0.25, 0.28)
		style.set_border_width_all(2)
		style.set_corner_radius_all(3)
		swatch.add_theme_stylebox_override("normal", style)
		swatch.add_theme_stylebox_override("hover", style)
		swatch.add_theme_stylebox_override("pressed", style)
		swatch.disabled = not GameState.owns_car(car_data.id)
		swatch.pressed.connect(func(): GameState.set_car_paint(car_data.id, Color.html(html)); _rebuild_car(); Audio.play_ui())
		grid.add_child(swatch)
	content.add_child(UIStyle.label(Localization.t("wheels"), 17, UIStyle.RED))
	var wheel_names: Array[String] = ["SPORT SILVER", "STEALTH BLACK", "GOLD SPRINT", "AERO DISC"]
	for i: int in wheel_names.size():
		var button := UIStyle.small_button("%s %s" % ["●" if int(GameState.get_car_state(car_data.id).get("wheel", 0)) == i else "○", wheel_names[i]])
		button.disabled = not GameState.owns_car(car_data.id)
		button.pressed.connect(func(): GameState.set_car_wheel(car_data.id, i); _rebuild_car(); _build_tab())
		content.add_child(button)
	content.add_child(UIStyle.separator())
	var rotate := HBoxContainer.new()
	content.add_child(rotate)
	for item: Array in [["⟲ ROTATE", -0.35], ["ROTATE ⟳", 0.35]]:
		var button := UIStyle.small_button(str(item[0]))
		button.pressed.connect(func(): turntable.rotation.y += float(item[1]))
		rotate.add_child(button)
	var zoom_in := UIStyle.small_button("ZOOM +")
	zoom_in.pressed.connect(func(): camera_distance = maxf(4.5, camera_distance - 0.7); _update_camera())
	rotate.add_child(zoom_in)
	var zoom_out := UIStyle.small_button("ZOOM −")
	zoom_out.pressed.connect(func(): camera_distance = minf(11.0, camera_distance + 0.7); _update_camera())
	rotate.add_child(zoom_out)

func _build_upgrades_tab() -> void:
	if not GameState.owns_car(car_data.id):
		content.add_child(UIStyle.label("Purchase this car to install performance upgrades.", 16, UIStyle.MUTED))
		return
	for upgrade: UpgradeData in UpgradeCatalog.all_upgrades():
		var level := GameState.get_upgrade_level(car_data.id, upgrade.id)
		var row_panel := UIStyle.panel(0.72)
		content.add_child(row_panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row_panel.add_child(row)
		var info := VBoxContainer.new()
		info.custom_minimum_size.x = 220
		row.add_child(info)
		info.add_child(UIStyle.label("%s  //  %s" % [upgrade.display_name, UpgradeData.level_name(level)], 15, UIStyle.RED if level > 0 else UIStyle.WHITE))
		var pips := ""
		for i: int in 5:
			pips += "■" if i < level else "□"
		info.add_child(UIStyle.label(pips + "  " + upgrade.effect_summary, 11, UIStyle.MUTED))
		var button := UIStyle.small_button("MAX" if level >= 4 else "%s HC" % UIStyle.format_number(GameState.upgrade_cost(car_data.id, upgrade.id)))
		button.disabled = level >= 4
		button.pressed.connect(func(): GameState.purchase_upgrade(car_data.id, upgrade.id); _refresh_all())
		row.add_child(button)

func _build_stats_tab() -> void:
	content.add_child(UIStyle.label("BASE VEHICLE  vs  CURRENT TUNED SETUP", 15, UIStyle.RED))
	var stats := GameState.effective_stats(car_data.id)
	for item: Array in [
		["MAX SPEED", car_data.max_speed_kmh, stats["max_speed"], "km/h"],
		["ACCELERATION", car_data.acceleration, stats["acceleration"], "m/s²"],
		["BRAKING", car_data.braking, stats["braking"], "m/s²"],
		["HANDLING", car_data.handling, stats["handling"], "/10"],
		["STABILITY", car_data.stability, stats["stability"], "/10"],
	]:
		content.add_child(UIStyle.label("%s  //  %.1f → %.1f %s" % [item[0], item[1], item[2], item[3]], 15))
	content.add_child(UIStyle.separator())
	content.add_child(UIStyle.label("Original body: %s. Procedural lightweight model with working paint, wheel designs, lights, glass, interior, spoiler and aero parts." % car_data.body_style.to_upper(), 13, UIStyle.MUTED))

func _build_stats() -> void:
	for child: Node in stats_box.get_children():
		child.queue_free()
	stats_box.add_child(UIStyle.label("VEHICLE TELEMETRY", 19, UIStyle.RED))
	stats_box.add_child(UIStyle.separator())
	var stats := GameState.effective_stats(car_data.id)
	for item: Array in [
		["SPEED", float(stats.get("max_speed", 0)) / 400.0, "%d KM/H" % int(stats.get("max_speed", 0))],
		["ACCEL", float(stats.get("acceleration", 0)) / 12.0, "%.1f M/S²" % float(stats.get("acceleration", 0))],
		["BRAKE", float(stats.get("braking", 0)) / 11.0, "%.1f M/S²" % float(stats.get("braking", 0))],
		["GRIP", float(stats.get("handling", 0)) / 10.5, "%.1f / 10" % float(stats.get("handling", 0))],
		["STABLE", float(stats.get("stability", 0)) / 10.5, "%.1f / 10" % float(stats.get("stability", 0))],
	]:
		stats_box.add_child(UIStyle.label("%s  %s" % [item[0], item[2]], 13, UIStyle.MUTED))
		var bar := ProgressBar.new()
		bar.min_value = 0
		bar.max_value = 1
		bar.value = clampf(float(item[1]), 0.0, 1.0)
		bar.show_percentage = false
		bar.custom_minimum_size.y = 10
		stats_box.add_child(bar)
	stats_box.add_child(UIStyle.separator())
	stats_box.add_child(UIStyle.label("PERFORMANCE INDEX", 14, UIStyle.MUTED))
	stats_box.add_child(UIStyle.title(str(car_data.performance_index()), 48, UIStyle.RED))
	stats_box.add_child(UIStyle.label("HAMO COINS\n%s HC" % UIStyle.format_number(int(GameState.data["profile"]["coins"])), 18, Color(1.0, 0.76, 0.12)))

func _rebuild_car() -> void:
	for child: Node in turntable.get_children():
		child.queue_free()
	var state := GameState.get_car_state(car_data.id)
	var paint := Color.html(str(state.get("paint", car_data.paint_color.to_html(false)))) if GameState.owns_car(car_data.id) else car_data.paint_color
	var body := CarVisuals.build_body(car_data, paint, true, false)
	turntable.add_child(body)
	for wheel_spec: Dictionary in [
		{"pos": Vector3(-0.84, 0.0, -1.36)}, {"pos": Vector3(0.84, 0.0, -1.36)},
		{"pos": Vector3(-0.84, 0.0, 1.34)}, {"pos": Vector3(0.84, 0.0, 1.34)},
	]:
		var wheel := Node3D.new()
		wheel.position = wheel_spec["pos"]
		turntable.add_child(wheel)
		CarVisuals.add_wheel_visual(wheel, int(state.get("wheel", 0)), 0.36 * car_data.model_scale, 0.25)

func _update_camera() -> void:
	var target := Vector3(0, 0.8, 0)
	var horizontal := cos(camera_pitch) * camera_distance
	camera.position = target + Vector3(sin(camera_yaw) * horizontal, sin(camera_pitch) * camera_distance, cos(camera_yaw) * horizontal)
	camera.look_at(target, Vector3.UP)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and event.position.x > 450 and event.position.x < 990:
		turntable.rotation.y += event.relative.x * 0.012
		camera_pitch = clampf(camera_pitch + event.relative.y * 0.003, 0.08, 0.65)
		_update_camera()
	elif event is InputEventScreenDrag:
		turntable.rotation.y += event.relative.x * 0.012
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_distance = maxf(4.5, camera_distance - 0.45)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_distance = minf(11.0, camera_distance + 0.45)
			_update_camera()

func show_toast(message: String) -> void:
	toast_label.text = message
	_toast_timer = 2.5

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		toast_label.modulate.a = clampf(_toast_timer, 0.0, 1.0)
	else:
		toast_label.text = ""