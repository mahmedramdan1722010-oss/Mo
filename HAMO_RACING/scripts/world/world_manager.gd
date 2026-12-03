extends Node3D
## Streamed open world: downtown, coastal highway and mountain pass.
## Chunks load/unload around the player and contain real road collision,
## terrain, scenery, signs, tunnels, rest areas and ambient traffic.

const CAR_SCENE := preload("res://scenes/vehicles/car.tscn")
const TRAFFIC_SCRIPT := preload("res://scripts/world/traffic_vehicle.gd")
const CHUNK_LENGTH := 250.0
const VIEW_CHUNKS := 2

var player: CarController
var camera: ChaseCamera
var sun: DirectionalLight3D
var world_environment: WorldEnvironment
var road_material: StandardMaterial3D
var chunks := {}
var current_chunk := 99999
var weather_system: WeatherSystem
var hud_layer: CanvasLayer
var speed_label: Label
var zone_label: Label
var toast_label: Label
var pause_layer: CanvasLayer
var map_layer: CanvasLayer
var _toast_timer := 0.0
var _chunk_timer := 0.0

func _ready() -> void:
	_create_environment()
	_create_materials()
	var spawn_z := _spawn_z(GameState.world_spawn_zone)
	current_chunk = 99999
	_update_chunks(spawn_z, true)
	_spawn_player(spawn_z)
	_create_weather()
	_build_hud()
	_update_chunks(spawn_z, true)

func _create_environment() -> void:
	world_environment = WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.06, 0.1, 0.18)
	sky_material.sky_horizon_color = Color(0.55, 0.62, 0.7)
	sky_material.ground_horizon_color = Color(0.25, 0.27, 0.3)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_density = 0.0012
	environment.fog_light_color = Color(0.5, 0.58, 0.65)
	world_environment.environment = environment
	add_child(world_environment)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 180.0
	add_child(sun)
	_apply_time(GameState.data["settings"]["time"])
	_apply_quality()

func _create_materials() -> void:
	road_material = StandardMaterial3D.new()
	road_material.albedo_color = Color(0.05, 0.055, 0.06)
	road_material.roughness = 0.9
	road_material.cull_mode = BaseMaterial3D.CULL_DISABLED

func _apply_time(time_name: String) -> void:
	match time_name:
		"night":
			sun.light_color = Color(0.4, 0.53, 0.85)
			sun.light_energy = 0.28
			world_environment.environment.ambient_light_energy = 0.2
		"sunset":
			sun.light_color = Color(1.0, 0.43, 0.17)
			sun.light_energy = 1.0
			sun.rotation_degrees = Vector3(-10, -38, 0)
			world_environment.environment.ambient_light_energy = 0.48
		"sunrise":
			sun.light_color = Color(1.0, 0.68, 0.43)
			sun.light_energy = 0.9
			world_environment.environment.ambient_light_energy = 0.5
		_:
			sun.light_color = Color(1.0, 0.94, 0.85)
			sun.light_energy = 1.2
			world_environment.environment.ambient_light_energy = 0.65

func _apply_quality() -> void:
	var quality := str(GameState.data["settings"].get("quality", "high"))
	sun.shadow_enabled = quality != "low"
	sun.directional_shadow_max_distance = {"low": 50.0, "medium": 100.0, "high": 180.0, "ultra": 280.0}.get(quality, 180.0)
	get_viewport().scaling_3d_scale = {"low": 0.65, "medium": 0.8, "high": 1.0, "ultra": 1.0}.get(quality, 1.0)

func road_center(z: float) -> float:
	if z < -180.0:
		return sin(z * 0.0045) * 24.0
	if z > 330.0:
		return sin(z * 0.008) * 58.0
	return 0.0

func road_height(z: float) -> float:
	if z > 330.0:
		return sin(z * 0.009) * 4.5 + sin(z * 0.021) * 1.2
	if z < -180.0:
		return sin(z * 0.006) * 0.5
	return 0.0

func ground_height(x: float, z: float) -> float:
	var base := road_height(z)
	var center := road_center(z)
	var distance := absf(x - center)
	var flatten := smoothstep(24.0, 90.0, distance)
	var hills := 0.0
	if z > 300.0:
		hills = (sin(x * 0.018) * 4.0 + cos(z * 0.013) * 3.0) + maxf(0.0, distance - 55.0) * 0.09
	elif z < -180.0:
		hills = sin(x * 0.012) * 1.5
	return base + hills * flatten

func zone_at(z: float) -> String:
	if z < -200.0:
		return "highway"
	if z > 320.0:
		return "mountain"
	return "city"

func _spawn_z(zone: String) -> float:
	match zone:
		"highway": return -520.0
		"mountain": return 610.0
		_: return 0.0

func _update_chunks(z_position: float, force: bool = false) -> void:
	var center_index := int(floor(z_position / CHUNK_LENGTH))
	if center_index == current_chunk and not force:
		return
	current_chunk = center_index
	for index: int in range(center_index - VIEW_CHUNKS, center_index + VIEW_CHUNKS + 1):
		if not chunks.has(index):
			chunks[index] = _create_chunk(index)
	for index: int in chunks.keys():
		if absi(int(index) - center_index) > VIEW_CHUNKS:
			(chunks[index] as Node).queue_free()
			chunks.erase(index)

func _create_chunk(index: int) -> Node3D:
	var chunk := Node3D.new()
	chunk.name = "Chunk_%d" % index
	add_child(chunk)
	var center_z := (float(index) + 0.5) * CHUNK_LENGTH
	_create_terrain(chunk, center_z)
	_create_road(chunk, center_z)
	var zone := zone_at(center_z)
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(hash("hamo-world-%d" % index))
	match zone:
		"city": _decorate_city(chunk, center_z, rng)
		"highway": _decorate_highway(chunk, center_z, rng)
		"mountain": _decorate_mountain(chunk, center_z, rng)
	_create_zone_signs(chunk, center_z)
	_spawn_traffic(chunk, center_z, zone, rng)
	return chunk

func _create_terrain(chunk: Node3D, center_z: float) -> void:
	var width := 1000.0
	var resolution_x := 50
	var resolution_z := 25
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for iz: int in resolution_z + 1:
		var z := center_z - CHUNK_LENGTH * 0.5 + CHUNK_LENGTH * float(iz) / resolution_z
		for ix: int in resolution_x + 1:
			var x := -width * 0.5 + width * float(ix) / resolution_x
			vertices.append(Vector3(x, ground_height(x, z), z))
			uvs.append(Vector2(float(ix) / resolution_x * 24.0, float(iz) / resolution_z * 6.0))
	for iz: int in resolution_z:
		for ix: int in resolution_x:
			var a := iz * (resolution_x + 1) + ix
			var b := a + 1
			var c := a + resolution_x + 1
			var d := c + 1
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var terrain := MeshInstance3D.new()
	terrain.name = "Terrain"
	terrain.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.16, 0.1) if zone_at(center_z) == "mountain" else Color(0.1, 0.11, 0.11)
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	terrain.material_override = material
	chunk.add_child(terrain)
	terrain.create_trimesh_collision()

func _create_road(chunk: Node3D, center_z: float) -> void:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var steps := 30
	var width := 18.0 if zone_at(center_z) != "mountain" else 13.0
	for i: int in steps + 1:
		var z := center_z - CHUNK_LENGTH * 0.5 + CHUNK_LENGTH * float(i) / steps
		var center := Vector3(road_center(z), road_height(z) + 0.06, z)
		var tangent := Vector3(road_center(z + 1.0) - road_center(z - 1.0), road_height(z + 1.0) - road_height(z - 1.0), 2.0).normalized()
		var side := tangent.cross(Vector3.UP).normalized()
		vertices.append(center - side * width * 0.5)
		vertices.append(center + side * width * 0.5)
		uvs.append(Vector2(0, float(i) * 0.4))
		uvs.append(Vector2(1, float(i) * 0.4))
		if i > 0:
			var base := (i - 1) * 2
			indices.append_array(PackedInt32Array([base, base + 2, base + 1, base + 1, base + 2, base + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var road := MeshInstance3D.new()
	road.name = "Road"
	road.mesh = mesh
	road.material_override = road_material
	chunk.add_child(road)
	# Edge lines and center dashes are lightweight geometry, visible at speed.
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.85, 0.85, 0.8)
	for side_value: float in [-1.0, 1.0]:
		for i: int in range(0, steps, 2):
			var z := center_z - CHUNK_LENGTH * 0.5 + CHUNK_LENGTH * float(i) / steps
			var position := Vector3(road_center(z) + side_value * (width * 0.45), road_height(z) + 0.09, z)
			var dash := CarVisuals.box(chunk, "EdgeLine", Vector3(0.13, 0.018, 4.0), position, line_mat)
			dash.rotation.y = atan2(road_center(z + 1.0) - road_center(z - 1.0), 2.0)
	if zone_at(center_z) == "city":
		var crossroad := CarVisuals.box(chunk, "CrossStreet", Vector3(460, 0.04, 11), Vector3(0, 0.02, center_z), road_material)
		crossroad.rotation.y = 0

func _decorate_city(chunk: Node3D, center_z: float, rng: RandomNumberGenerator) -> void:
	for i: int in 20:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(34.0, 190.0)
		var z := center_z + rng.randf_range(-115.0, 115.0)
		var height := rng.randf_range(9.0, 65.0)
		var width := rng.randf_range(11.0, 25.0)
		var material := StandardMaterial3D.new()
		material.albedo_color = [Color(0.07, 0.08, 0.11), Color(0.13, 0.14, 0.17), Color(0.15, 0.11, 0.13)][i % 3]
		material.metallic = 0.35
		material.roughness = 0.45
		var building := CarVisuals.box(chunk, "Building", Vector3(width, height, width), Vector3(x, height * 0.5, z), material)
		building.visibility_range_end = 430.0
		var body := StaticBody3D.new()
		body.position = building.position
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(width, height, width)
		collision.shape = shape
		body.add_child(collision)
		chunk.add_child(body)
		if i % 4 == 0:
			var neon := CarVisuals.box(chunk, "Neon", Vector3(width * 0.75, 0.15, 0.1), Vector3(x, height * 0.65, z - width * 0.51), StandardMaterial3D.new())
			var neon_mat := neon.material_override as StandardMaterial3D
			neon_mat.albedo_color = UIStyle.RED
			neon_mat.emission_enabled = true
			neon_mat.emission = UIStyle.RED
			neon_mat.emission_energy_multiplier = 3.0
	for i: int in range(4):
		var z := center_z - 90.0 + i * 60.0
		for side: float in [-1.0, 1.0]:
			var x := road_center(z) + side * 12.5
			CarVisuals.box(chunk, "Streetlight", Vector3(0.1, 5.2, 0.1), Vector3(x, 2.6, z), StandardMaterial3D.new())
			if GameState.data["settings"]["time"] in ["night", "sunset"]:
				var light := OmniLight3D.new()
				light.position = Vector3(x, 5.1, z)
				light.light_color = Color(1.0, 0.35, 0.22)
				light.light_energy = 1.7
				light.omni_range = 15.0
				chunk.add_child(light)

func _decorate_highway(chunk: Node3D, center_z: float, rng: RandomNumberGenerator) -> void:
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(430, CHUNK_LENGTH)
	water.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.015, 0.16, 0.25)
	material.metallic = 0.65
	material.roughness = 0.15
	water.material_override = material
	water.position = Vector3(330, -1.8, center_z)
	chunk.add_child(water)
	for i: int in range(0, 26):
		var z := center_z - 125.0 + i * 10.0
		for side: float in [-1.0, 1.0]:
			var x := road_center(z) + side * 11.0
			CarVisuals.box(chunk, "GuardRail", Vector3(0.16, 0.55, 8.5), Vector3(x, road_height(z) + 0.55, z), StandardMaterial3D.new())
	if int(center_z / CHUNK_LENGTH) % 2 == 0:
		# Rest area with parking bays and a small service building.
		var x := road_center(center_z) - 34.0
		CarVisuals.box(chunk, "RestArea", Vector3(24, 0.08, 55), Vector3(x, road_height(center_z) + 0.03, center_z), road_material)
		CarVisuals.box(chunk, "ServiceBuilding", Vector3(10, 4.5, 13), Vector3(x - 5, road_height(center_z) + 2.25, center_z), StandardMaterial3D.new())
		var sign := Label3D.new()
		sign.text = "HAMO SERVICE  •  NEXT EXIT 2 km"
		sign.font_size = 64
		sign.pixel_size = 0.009
		sign.position = Vector3(road_center(center_z) - 12, road_height(center_z) + 4.0, center_z)
		chunk.add_child(sign)

func _decorate_mountain(chunk: Node3D, center_z: float, rng: RandomNumberGenerator) -> void:
	for i: int in 28:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := center_z + rng.randf_range(-120.0, 120.0)
		var x := road_center(z) + side * rng.randf_range(18.0, 180.0)
		var y := ground_height(x, z)
		if i % 4 == 0:
			var rock := MeshInstance3D.new()
			var rock_mesh := CylinderMesh.new()
			rock_mesh.top_radius = 0
			rock_mesh.bottom_radius = rng.randf_range(2.0, 7.0)
			rock_mesh.height = rng.randf_range(5.0, 15.0)
			rock_mesh.radial_segments = 6
			rock.mesh = rock_mesh
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.18, 0.19, 0.17)
			rock.material_override = mat
			rock.position = Vector3(x, y + rock_mesh.height * 0.4, z)
			chunk.add_child(rock)
		else:
			CarVisuals.box(chunk, "Trunk", Vector3(0.24, 1.7, 0.24), Vector3(x, y + 0.85, z), StandardMaterial3D.new())
			var crown := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0
			cone.bottom_radius = rng.randf_range(1.0, 1.8)
			cone.height = rng.randf_range(3.0, 5.0)
			cone.radial_segments = 7
			crown.mesh = cone
			var leaves := StandardMaterial3D.new()
			leaves.albedo_color = Color(0.035, 0.17, 0.06)
			crown.material_override = leaves
			crown.position = Vector3(x, y + 3.0, z)
			crown.visibility_range_end = 340.0
			chunk.add_child(crown)
	if int(center_z / CHUNK_LENGTH) % 4 == 2:
		_create_tunnel(chunk, center_z)

func _create_tunnel(chunk: Node3D, z_center: float) -> void:
	var length := 70.0
	var center_x := road_center(z_center)
	var y := road_height(z_center)
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color(0.19, 0.2, 0.21)
	concrete.roughness = 0.95
	for side: float in [-1.0, 1.0]:
		var wall := CarVisuals.box(chunk, "TunnelWall", Vector3(1.0, 5.5, length), Vector3(center_x + side * 9.0, y + 2.3, z_center), concrete)
		var body := StaticBody3D.new()
		body.position = wall.position
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.0, 5.5, length)
		collision.shape = shape
		body.add_child(collision)
		chunk.add_child(body)
	CarVisuals.box(chunk, "TunnelRoof", Vector3(19.0, 0.8, length), Vector3(center_x, y + 5.3, z_center), concrete)
	for z: float in [z_center - length * 0.5, z_center + length * 0.5]:
		var light := OmniLight3D.new()
		light.position = Vector3(center_x, y + 4.4, z)
		light.light_color = Color(1.0, 0.58, 0.25)
		light.light_energy = 3.0
		light.omni_range = 20.0
		chunk.add_child(light)

func _create_zone_signs(chunk: Node3D, center_z: float) -> void:
	for boundary: Dictionary in [
		{"z": -200.0, "text": "COASTAL HIGHWAY  →"}, {"z": 320.0, "text": "MOUNTAIN PASS  →"},
		{"z": 200.0, "text": "←  DOWNTOWN"}, {"z": -320.0, "text": "←  COASTAL HIGHWAY"},
	]:
		if absf(center_z - float(boundary["z"])) < CHUNK_LENGTH * 0.5:
			var z: float = boundary["z"]
			var sign := Label3D.new()
			sign.text = boundary["text"]
			sign.font_size = 96
			sign.pixel_size = 0.01
			sign.modulate = UIStyle.RED
			sign.outline_size = 14
			sign.position = Vector3(road_center(z) + 10.0, road_height(z) + 5.0, z)
			chunk.add_child(sign)

func _spawn_traffic(chunk: Node3D, center_z: float, zone: String, rng: RandomNumberGenerator) -> void:
	if zone == "mountain" and rng.randf() > 0.45:
		return
	var count := 2 if zone == "highway" else 1
	for i: int in count:
		var direction := -1.0 if i % 2 == 0 else 1.0
		var lane := 4.2 if direction < 0.0 else -4.2
		var traffic: AnimatableBody3D = TRAFFIC_SCRIPT.new()
		# Configure before entering the tree: _ready() places the body using the
		# road helpers, so the world reference must already exist.
		traffic.setup(self, center_z + rng.randf_range(-110, 110), direction, lane, CarCatalog.all_cars()[rng.randi_range(0, 4)].id)
		chunk.add_child(traffic)

func _spawn_player(z_position: float) -> void:
	player = CAR_SCENE.instantiate() as CarController
	player.car_id = GameState.selected_car_id()
	player.racer_id = "player"
	player.driver_name = str(GameState.data["profile"]["name"])
	player.is_player = true
	player.ai_controlled = false
	player.night_mode = str(GameState.data["settings"]["time"]) in ["night", "sunset"]
	player.collision_layer = 2
	player.collision_mask = 3
	add_child(player)
	player.track_builder = self
	player.global_transform = closest_transform(Vector3(road_center(z_position), road_height(z_position) + 1.0, z_position))
	player.controls_enabled = true
	camera = ChaseCamera.new()
	camera.target = player
	add_child(camera)
	camera.global_position = player.global_position + Vector3(6, 3, 6)
	camera.make_current()

func _create_weather() -> void:
	var weather_track := TrackBuilder.new()
	weather_track.name = "WeatherContext"
	weather_track.data = TrackData.new()
	weather_track.data.environment = "city"
	weather_track.sun = sun
	weather_track.world_environment = world_environment
	weather_track.road_material = road_material
	add_child(weather_track)
	weather_system = WeatherSystem.new()
	add_child(weather_system)
	weather_system.configure(weather_track, str(GameState.data["settings"]["weather"]), str(GameState.data["settings"]["time"]), player)
	player.weather_grip = weather_system.grip_multiplier()

func closest_transform(world_position: Vector3) -> Transform3D:
	var z := world_position.z
	var tangent := Vector3(road_center(z + 1.0) - road_center(z - 1.0), road_height(z + 1.0) - road_height(z - 1.0), 2.0).normalized()
	return Transform3D(TrackBuilder.basis_facing(tangent), Vector3(road_center(z), road_height(z) + 1.0, z))

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(root)
	var top := UIStyle.panel(0.75)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 18
	top.offset_right = -18
	top.offset_top = 14
	top.offset_bottom = 76
	root.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	top.add_child(row)
	row.add_child(UIStyle.label("★ HAMO RACING", 22, UIStyle.RED))
	row.add_child(UIStyle.label(Localization.t("free_roam"), 18))
	zone_label = UIStyle.label("", 19)
	zone_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(zone_label)
	speed_label = UIStyle.title("0 KM/H", 29)
	row.add_child(speed_label)
	var map_button := UIStyle.small_button("MAP  [M]")
	map_button.pressed.connect(_toggle_map)
	row.add_child(map_button)
	var menu_button := UIStyle.small_button("MENU")
	menu_button.pressed.connect(_toggle_pause)
	row.add_child(menu_button)
	toast_label = UIStyle.title("", 24, Color(1.0, 0.7, 0.1))
	toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_label.offset_left = -400
	toast_label.offset_right = 400
	toast_label.offset_top = 110
	toast_label.offset_bottom = 156
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(toast_label)
	var hint := UIStyle.label("WASD DRIVE  •  SPACE DRIFT  •  C CAMERA  •  R RECOVER  •  M WORLD MAP  •  ESC MENU", 13, Color(1, 1, 1, 0.6))
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position = Vector2(20, -30)
	root.add_child(hint)
	_build_touch_controls(root)

func _build_touch_controls(root: Control) -> void:
	var touch_setting := str(GameState.data["settings"]["touch"])
	if not (touch_setting == "on" or (touch_setting == "auto" and DisplayServer.is_touchscreen_available())):
		return
	for spec: Array in [
		["◀", "steer_left", Vector2(24, -120)], ["▶", "steer_right", Vector2(124, -120)],
		["BRAKE", "brake_reverse", Vector2(-220, -125)], ["GAS", "accelerate", Vector2(-108, -150)],
		["DRIFT", "handbrake", Vector2(-222, -220)],
	]:
		var button := Button.new()
		button.text = spec[0]
		button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if spec[2].x > 0 else Control.PRESET_BOTTOM_RIGHT)
		button.offset_left = spec[2].x
		button.offset_top = spec[2].y
		button.offset_right = spec[2].x + 90
		button.offset_bottom = spec[2].y + 82
		button.modulate.a = 0.72
		button.button_down.connect(func(): Input.action_press(spec[1]))
		button.button_up.connect(func(): Input.action_release(spec[1]))
		root.add_child(button)

func _process(delta: float) -> void:
	if player == null:
		return
	_chunk_timer -= delta
	if _chunk_timer <= 0.0:
		_chunk_timer = 0.5
		_update_chunks(player.global_position.z)
	speed_label.text = "%d %s" % [player.speed_in_unit(), player.speed_unit_text()]
	zone_label.text = "%s: %s" % [Localization.t("zone"), Localization.t(zone_at(player.global_position.z))]
	if _toast_timer > 0.0:
		_toast_timer -= delta
		toast_label.modulate.a = clampf(_toast_timer, 0.0, 1.0)
	else:
		toast_label.text = ""
	if absf(player.global_position.x) > 440.0 or absf(player.global_position.z) > 1450.0:
		player.reset_to_track()
		show_toast("RETURN TO THE HAMO ROUTE")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()
	elif event.is_action_pressed("camera_cycle") and camera:
		camera.cycle_mode()
	elif event.is_action_pressed("reset_vehicle"):
		player.reset_to_track()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_M:
		_toggle_map()

func show_toast(text: String) -> void:
	toast_label.text = text
	_toast_timer = 2.5

func _toggle_pause() -> void:
	if map_layer:
		_toggle_map()
		return
	get_tree().paused = not get_tree().paused
	if get_tree().paused:
		pause_layer = CanvasLayer.new()
		pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(pause_layer)
		var shade := ColorRect.new()
		shade.color = Color(0, 0, 0, 0.75)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pause_layer.add_child(shade)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pause_layer.add_child(center)
		var box := VBoxContainer.new()
		center.add_child(box)
		box.add_child(UIStyle.title(Localization.t("paused"), 42))
		for item: Array in [["RESUME", _resume], ["WORLD MAP", _toggle_map], ["MAIN MENU", _main_menu]]:
			var button := UIStyle.button(str(item[0]))
			button.pressed.connect(item[1])
			box.add_child(button)
	elif pause_layer:
		pause_layer.queue_free()
		pause_layer = null

func _resume() -> void:
	_toggle_pause()

func _main_menu() -> void:
	get_tree().paused = false
	get_tree().root.get_node("App").call("goto_main_menu")

func _toggle_map() -> void:
	if map_layer:
		map_layer.queue_free()
		map_layer = null
		return
	if get_tree().paused:
		get_tree().paused = false
		if pause_layer:
			pause_layer.queue_free()
			pause_layer = null
	map_layer = CanvasLayer.new()
	map_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(map_layer)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_layer.add_child(center)
	var panel := UIStyle.panel(0.98)
	panel.custom_minimum_size = Vector2(620, 420)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(UIStyle.title("HAMO WORLD MAP", 32))
	box.add_child(UIStyle.label("Choose a region. You can also drive between all regions on the same road network.", 14, UIStyle.MUTED))
	for zone: Array in [["city", "DOWNTOWN", "Dense streets, neon towers and technical corners."], ["highway", "COASTAL HIGHWAY", "Fast sweepers, ocean views and service areas."], ["mountain", "MOUNTAIN PASS", "Elevation, hairpins, forests and tunnels."]]:
		var button := UIStyle.button("%s\n%s" % [Localization.t(str(zone[0])), zone[2]], 16)
		button.custom_minimum_size.y = 70
		button.pressed.connect(func(): _travel_to(str(zone[0])))
		box.add_child(button)
	var close := UIStyle.button(Localization.t("back"))
	close.pressed.connect(_toggle_map)
	box.add_child(close)

func _travel_to(zone: String) -> void:
	GameState.world_spawn_zone = zone
	var z := _spawn_z(zone)
	player.global_transform = closest_transform(Vector3(road_center(z), road_height(z) + 1.0, z))
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	current_chunk = 99999
	_update_chunks(z, true)
	_toggle_map()
	show_toast(Localization.t(zone))