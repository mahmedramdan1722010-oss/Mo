extends Node3D
## Five-second skippable cinematic: black studio, red light, original 3D car.

var elapsed := 0.0
var finished := false
var car_turntable: Node3D
var camera: Camera3D
var engine_sound: AudioStreamPlayer
var logo: Label

func _ready() -> void:
	_build_studio()
	_build_overlay()
	Audio.start_music()
	engine_sound = AudioStreamPlayer.new()
	engine_sound.stream = Audio.engine_stream()
	engine_sound.bus = "Engine"
	engine_sound.volume_db = -13.0
	add_child(engine_sound)
	engine_sound.play()

func _build_studio() -> void:
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.002, 0.002, 0.004)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.06, 0.06, 0.08)
	environment.ambient_light_energy = 0.5
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.8
	environment_node.environment = environment
	add_child(environment_node)
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	floor.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.008, 0.008, 0.012)
	floor_mat.metallic = 0.65
	floor_mat.roughness = 0.2
	floor.material_override = floor_mat
	add_child(floor)
	var platform := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 3.4
	cylinder.bottom_radius = 3.55
	cylinder.height = 0.16
	cylinder.radial_segments = 64
	platform.mesh = cylinder
	platform.material_override = floor_mat
	platform.position.y = 0.08
	add_child(platform)
	car_turntable = Node3D.new()
	car_turntable.position.y = 0.18
	add_child(car_turntable)
	var car_data := GameState.selected_car()
	if car_data == null:
		car_data = CarCatalog.get_car("hamo_gt")
	var state := GameState.get_car_state(car_data.id)
	var body := CarVisuals.build_body(car_data, Color.html(str(state.get("paint", "d9081c"))), true, false)
	car_turntable.add_child(body)
	for wheel_spec: Dictionary in [
		{"pos": Vector3(-0.84, 0.0, -1.36)}, {"pos": Vector3(0.84, 0.0, -1.36)},
		{"pos": Vector3(-0.84, 0.0, 1.34)}, {"pos": Vector3(0.84, 0.0, 1.34)},
	]:
		var wheel := Node3D.new()
		wheel.position = wheel_spec["pos"]
		car_turntable.add_child(wheel)
		CarVisuals.add_wheel_visual(wheel, int(state.get("wheel", 0)), 0.36 * car_data.model_scale, 0.25)
	var key := SpotLight3D.new()
	key.position = Vector3(-3, 6, -4)
	key.rotation_degrees = Vector3(-52, -25, 0)
	key.light_color = Color(0.9, 0.93, 1.0)
	key.light_energy = 7.0
	key.spot_range = 20.0
	key.spot_angle = 38.0
	add_child(key)
	var red_light := SpotLight3D.new()
	red_light.position = Vector3(4, 3, 3)
	red_light.rotation_degrees = Vector3(-25, 48, 0)
	red_light.light_color = Color(1.0, 0.01, 0.06)
	red_light.light_energy = 10.0
	red_light.spot_range = 18.0
	red_light.spot_angle = 42.0
	add_child(red_light)
	var rim := OmniLight3D.new()
	rim.position = Vector3(0, 1.4, 4)
	rim.light_color = Color(0.9, 0.0, 0.05)
	rim.light_energy = 4.0
	rim.omni_range = 9.0
	add_child(rim)
	camera = Camera3D.new()
	camera.fov = 48.0
	camera.position = Vector3(6, 2.8, 7)
	add_child(camera)
	camera.look_at(Vector3(0, 0.8, 0), Vector3.UP)
	camera.make_current()

func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if top:
			bar.offset_bottom = 54
		else:
			bar.offset_top = -54
		root.add_child(bar)
	logo = UIStyle.title("★ HAMO RACING ★", 65)
	logo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	logo.offset_left = -450
	logo.offset_right = 450
	logo.offset_top = 90
	logo.offset_bottom = 165
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.modulate.a = 0.0
	root.add_child(logo)
	var tagline := UIStyle.label(Localization.t("tagline"), 20, UIStyle.RED)
	tagline.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tagline.offset_left = -300
	tagline.offset_right = 300
	tagline.offset_top = 163
	tagline.offset_bottom = 200
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.modulate.a = 0.0
	root.add_child(tagline)
	create_tween().tween_property(logo, "modulate:a", 1.0, 1.0).set_delay(0.35)
	create_tween().tween_property(tagline, "modulate:a", 1.0, 0.8).set_delay(1.0)
	var skip := UIStyle.small_button(Localization.t("skip") + "  ▶")
	skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.offset_left = -154
	skip.offset_right = -24
	skip.offset_top = -80
	skip.offset_bottom = -24
	skip.pressed.connect(finish)
	root.add_child(skip)

func _process(delta: float) -> void:
	if finished:
		return
	elapsed += delta
	car_turntable.rotation.y += delta * 0.28
	var angle := 0.65 + elapsed * 0.12
	camera.position = Vector3(sin(angle) * 8.0, 2.4 + sin(elapsed * 0.4) * 0.35, cos(angle) * 8.0)
	camera.look_at(Vector3(0, 0.75, 0), Vector3.UP)
	engine_sound.pitch_scale = 0.65 + minf(elapsed / 4.5, 1.0) * 1.15
	if elapsed >= 5.8:
		finish()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		finish()
	elif event is InputEventJoypadButton and event.pressed:
		finish()

func finish() -> void:
	if finished:
		return
	finished = true
	Audio.play_ui()
	get_tree().root.get_node("App").call("goto_main_menu")