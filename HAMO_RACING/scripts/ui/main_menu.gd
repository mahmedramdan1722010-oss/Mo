extends Node3D
## Main menu with a real-time 3D showroom and fully wired navigation.

const RACE_SETUP := preload("res://scripts/ui/race_setup_panel.gd")
const SETTINGS_PANEL := preload("res://scripts/ui/settings_panel.gd")
const PROFILE_PANEL := preload("res://scripts/ui/profile_panel.gd")
const WORLD_MAP_PANEL := preload("res://scripts/ui/world_map_panel.gd")

var turntable: Node3D
var camera: Camera3D
var red_light: SpotLight3D
var overlay
var profile_label: Label
var coins_label: Label
var featured_label: Label
var toast_label: Label
var _toast_timer := 0.0

func _ready() -> void:
	_build_showroom()
	_build_ui()
	Audio.start_music()
	GameState.profile_changed.connect(_refresh_profile)
	GameState.coins_changed.connect(func(_value: int): _refresh_profile())
	GameState.toast_requested.connect(show_toast)

func _build_showroom() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.006, 0.007, 0.01)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.16, 0.17, 0.22)
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.65
	world.environment = environment
	add_child(world)
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(100, 100)
	floor.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.012, 0.013, 0.017)
	floor_mat.metallic = 0.7
	floor_mat.roughness = 0.18
	floor.material_override = floor_mat
	add_child(floor)
	var platform := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 3.5
	cylinder.bottom_radius = 3.6
	cylinder.height = 0.14
	cylinder.radial_segments = 64
	platform.mesh = cylinder
	platform.position.y = 0.07
	platform.material_override = floor_mat
	add_child(platform)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 3.42
	torus.outer_radius = 3.48
	ring.mesh = torus
	ring.position.y = 0.16
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.6, 0.0, 0.03)
	ring_mat.emission_enabled = true
	ring_mat.emission = UIStyle.RED
	ring_mat.emission_energy_multiplier = 4.0
	ring.material_override = ring_mat
	add_child(ring)
	turntable = Node3D.new()
	turntable.position.y = 0.17
	add_child(turntable)
	_load_featured_car()
	for i: int in 4:
		var key := SpotLight3D.new()
		key.position = Vector3(cos(float(i) * PI * 0.5) * 5.0, 5.5, sin(float(i) * PI * 0.5) * 5.0)
		key.rotation_degrees = Vector3(-55, float(i) * 90.0, 0)
		key.light_color = Color(0.82, 0.88, 1.0)
		key.light_energy = 5.0
		key.spot_range = 18.0
		key.spot_angle = 40.0
		add_child(key)
	red_light = SpotLight3D.new()
	red_light.position = Vector3(4, 2.5, -4)
	red_light.rotation_degrees = Vector3(-20, 135, 0)
	red_light.light_color = UIStyle.RED
	red_light.light_energy = 9.0
	red_light.spot_range = 18.0
	red_light.spot_angle = 45.0
	add_child(red_light)
	camera = Camera3D.new()
	camera.fov = 43.0
	camera.position = Vector3(6.7, 3.0, 8.0)
	add_child(camera)
	camera.look_at(Vector3(0, 0.7, 0), Vector3.UP)
	camera.make_current()

func _load_featured_car() -> void:
	for child: Node in turntable.get_children():
		child.queue_free()
	var car := GameState.selected_car()
	if car == null:
		car = CarCatalog.get_car("hamo_gt")
	var state := GameState.get_car_state(car.id)
	var body := CarVisuals.build_body(car, Color.html(str(state.get("paint", "d9081c"))), true, false)
	turntable.add_child(body)
	for wheel_spec: Dictionary in [
		{"pos": Vector3(-0.84, 0.0, -1.36)}, {"pos": Vector3(0.84, 0.0, -1.36)},
		{"pos": Vector3(-0.84, 0.0, 1.34)}, {"pos": Vector3(0.84, 0.0, 1.34)},
	]:
		var wheel := Node3D.new()
		wheel.position = wheel_spec["pos"]
		turntable.add_child(wheel)
		CarVisuals.add_wheel_visual(wheel, int(state.get("wheel", 0)), 0.36 * car.model_scale, 0.25)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	Localization.apply_to_control(root)
	var left := UIStyle.panel(0.88)
	left.offset_left = 24
	left.offset_top = 22
	left.offset_right = 450
	left.offset_bottom = 700
	root.add_child(left)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	left.add_child(box)
	var brand := UIStyle.title("★ HAMO RACING ★", 39)
	box.add_child(brand)
	var tagline := UIStyle.label(Localization.t("tagline"), 15, UIStyle.RED)
	box.add_child(tagline)
	box.add_child(UIStyle.separator())
	var play := UIStyle.button(Localization.t("play"), 27)
	play.custom_minimum_size.y = 58
	play.pressed.connect(func(): _open_race_setup("circuit"))
	box.add_child(play)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	_menu_button(grid, Localization.t("world_map"), _open_world_map)
	_menu_button(grid, Localization.t("garage"), func(): GameState.garage_mode = "garage"; get_tree().root.get_node("App").call("goto_garage"))
	_menu_button(grid, Localization.t("cars"), func(): GameState.garage_mode = "cars"; get_tree().root.get_node("App").call("goto_garage"))
	_menu_button(grid, Localization.t("career"), func(): get_tree().root.get_node("App").call("goto_career"))
	_menu_button(grid, Localization.t("championships"), func(): get_tree().root.get_node("App").call("goto_championships"))
	_menu_button(grid, Localization.t("time_trial"), func(): _open_race_setup("time_trial"))
	_menu_button(grid, Localization.t("settings"), _open_settings)
	_menu_button(grid, Localization.t("profile"), _open_profile)
	var exit := UIStyle.button(Localization.t("exit"), 18)
	exit.pressed.connect(func(): GameState.save(); get_tree().quit())
	box.add_child(exit)
	var offline := UIStyle.label("●  %s  //  %s" % [Localization.t("offline"), Localization.t("original_cars")], 12, Color(0.4, 0.85, 0.55))
	box.add_child(offline)
	# Profile and currency chip.
	var chip := UIStyle.panel(0.82)
	chip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	chip.offset_left = -360
	chip.offset_right = -24
	chip.offset_top = 22
	chip.offset_bottom = 92
	root.add_child(chip)
	var chip_row := HBoxContainer.new()
	chip_row.add_theme_constant_override("separation", 20)
	chip.add_child(chip_row)
	profile_label = UIStyle.label("", 17)
	profile_label.custom_minimum_size.x = 182
	chip_row.add_child(profile_label)
	coins_label = UIStyle.label("", 19, Color(1.0, 0.76, 0.12))
	chip_row.add_child(coins_label)
	# Featured car caption.
	featured_label = UIStyle.label("", 16, UIStyle.MUTED)
	featured_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	featured_label.offset_left = -470
	featured_label.offset_right = -30
	featured_label.offset_top = -90
	featured_label.offset_bottom = -30
	featured_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(featured_label)
	toast_label = UIStyle.title("", 21, Color(1.0, 0.75, 0.15))
	toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_label.offset_left = -400
	toast_label.offset_right = 400
	toast_label.offset_top = 112
	toast_label.offset_bottom = 156
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(toast_label)
	_refresh_profile()
	play.grab_focus()

func _menu_button(parent: Control, text: String, callback: Callable) -> void:
	var button := UIStyle.button(text, 16)
	button.custom_minimum_size = Vector2(190, 46)
	button.pressed.connect(func(): Audio.play_ui(); callback.call())
	parent.add_child(button)

func _refresh_profile() -> void:
	if profile_label == null:
		return
	profile_label.text = "%s\nLV %d  •  %d/%d XP" % [GameState.data["profile"]["name"], GameState.data["profile"]["level"], GameState.data["profile"]["xp"], GameState.xp_to_next()]
	coins_label.text = "%s HC" % UIStyle.format_number(int(GameState.data["profile"]["coins"]))
	var car := GameState.selected_car()
	if car:
		featured_label.text = "%s  //  %s\nPI %d  •  %d HP  •  %d KM/H" % [car.display_name, car.category.to_upper(), car.performance_index(), car.horsepower, int(car.max_speed_kmh)]

func _open_race_setup(mode: String) -> void:
	_close_overlay()
	overlay = RACE_SETUP.new()
	overlay.setup(mode)
	overlay.close_requested.connect(_close_overlay)
	add_child(overlay)

func _open_settings() -> void:
	_close_overlay()
	overlay = SETTINGS_PANEL.new()
	overlay.close_requested.connect(_close_overlay)
	add_child(overlay)

func _open_profile() -> void:
	_close_overlay()
	overlay = PROFILE_PANEL.new()
	overlay.close_requested.connect(_close_overlay)
	add_child(overlay)

func _open_world_map() -> void:
	_close_overlay()
	overlay = WORLD_MAP_PANEL.new()
	overlay.close_requested.connect(_close_overlay)
	add_child(overlay)

func _close_overlay() -> void:
	if overlay and is_instance_valid(overlay):
		overlay.queue_free()
	overlay = null

func show_toast(message: String) -> void:
	toast_label.text = message
	_toast_timer = 2.8

func _process(delta: float) -> void:
	turntable.rotation.y += delta * 0.16
	red_light.light_energy = 8.0 + sin(Time.get_ticks_msec() * 0.002) * 2.0
	camera.position.x = 6.7 + sin(Time.get_ticks_msec() * 0.00025) * 0.4
	camera.look_at(Vector3(0, 0.7, 0), Vector3.UP)
	if _toast_timer > 0.0:
		_toast_timer -= delta
		toast_label.modulate.a = clampf(_toast_timer, 0.0, 1.0)
	else:
		toast_label.text = ""