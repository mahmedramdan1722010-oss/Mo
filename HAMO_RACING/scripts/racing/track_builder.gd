class_name TrackBuilder
extends Node3D
## Builds a drivable 3D circuit from a TrackData resource: road mesh, terrain,
## collision, checkpoints, barriers, scenery, lighting and start gantry.

signal checkpoint_entered(body: Node, checkpoint_index: int)

var data: TrackData
var curve := Curve3D.new()
var track_length := 0.0
var checkpoint_areas: Array[Area3D] = []
var minimap_points := PackedVector2Array()
var world_environment: WorldEnvironment
var sun: DirectionalLight3D
var road_material: StandardMaterial3D
var terrain_material: StandardMaterial3D

func build(track_data: TrackData) -> void:
	data = track_data
	for child: Node in get_children():
		child.queue_free()
	checkpoint_areas.clear()
	_create_curve()
	_create_environment()
	_create_terrain()
	_create_road()
	_create_checkpoints_and_gantry()
	_create_barriers()
	_create_scenery()
	_create_track_labels()

func _create_curve() -> void:
	curve = Curve3D.new()
	curve.bake_interval = 0.8
	curve.up_vector_enabled = true
	var points := data.control_points
	var count := points.size()
	for i: int in count:
		var previous := points[(i - 1 + count) % count] if data.closed else points[maxi(0, i - 1)]
		var next := points[(i + 1) % count] if data.closed else points[mini(count - 1, i + 1)]
		var tangent := (next - previous).normalized()
		if i == 0 and not data.closed:
			tangent = (points[1] - points[0]).normalized()
		elif i == count - 1 and not data.closed:
			tangent = (points[-1] - points[-2]).normalized()
		# Independent in/out handle lengths keep the spline from overshooting short
		# segments, which previously produced self-intersecting loops at hairpins.
		var in_length := minf(points[i].distance_to(previous) * 0.32, points[i].distance_to(next) * 0.5)
		var out_length := minf(points[i].distance_to(next) * 0.32, points[i].distance_to(previous) * 0.5)
		curve.add_point(points[i], -tangent * in_length, tangent * out_length)
	track_length = curve.get_baked_length()
	minimap_points.clear()
	var samples := curve.get_baked_points()
	for i: int in range(0, samples.size(), maxi(1, samples.size() / 160)):
		minimap_points.append(Vector2(samples[i].x, samples[i].z))
	var path := Path3D.new()
	path.name = "TrackPath"
	path.curve = curve
	add_child(path)

func _create_environment() -> void:
	world_environment = WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.055, 0.09, 0.16)
	sky_material.sky_horizon_color = Color(0.52, 0.6, 0.68)
	sky_material.ground_bottom_color = Color(0.05, 0.05, 0.055)
	sky_material.ground_horizon_color = Color(0.25, 0.27, 0.3)
	sky_material.sun_angle_max = 25.0
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.65
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.05
	environment.fog_enabled = data.environment != "city"
	environment.fog_light_color = Color(0.55, 0.63, 0.7)
	environment.fog_density = 0.0018 if data.environment == "mountain" else 0.0008
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	world_environment.environment = environment
	add_child(world_environment)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_color = Color(1.0, 0.94, 0.85)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 170.0
	add_child(sun)

func _create_terrain() -> void:
	terrain_material = StandardMaterial3D.new()
	match data.environment:
		"city", "pro": terrain_material.albedo_color = Color(0.09, 0.105, 0.11)
		"highway": terrain_material.albedo_color = Color(0.16, 0.19, 0.16)
		_: terrain_material.albedo_color = Color(0.14, 0.2, 0.11)
	terrain_material.roughness = 1.0
	terrain_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if data.elevation_amplitude <= 0.01:
		var ground := MeshInstance3D.new()
		ground.name = "Ground"
		var plane := PlaneMesh.new()
		plane.size = Vector2(2200, 2200)
		ground.mesh = plane
		ground.material_override = terrain_material
		add_child(ground)
		var body := StaticBody3D.new()
		body.name = "GroundCollision"
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2200, 0.4, 2200)
		shape.shape = box
		body.add_child(shape)
		body.position.y = -0.2
		add_child(body)
	else:
		var size := 1400.0
		var resolution := 100
		var vertices := PackedVector3Array()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()
		for z: int in resolution + 1:
			for x: int in resolution + 1:
				var px := (float(x) / resolution - 0.5) * size
				var pz := (float(z) / resolution - 0.5) * size
				vertices.append(Vector3(px, height_at(px, pz), pz))
				uvs.append(Vector2(float(x) / resolution * 30.0, float(z) / resolution * 30.0))
		for z: int in resolution:
			for x: int in resolution:
				var a := z * (resolution + 1) + x
				var b := a + 1
				var c := a + resolution + 1
				var d := c + 1
				indices.append_array(PackedInt32Array([a, b, c, b, d, c]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var terrain := MeshInstance3D.new()
		terrain.name = "MountainTerrain"
		terrain.mesh = mesh
		terrain.material_override = terrain_material
		add_child(terrain)
		terrain.create_trimesh_collision()

func height_at(x: float, z: float) -> float:
	if data == null or data.elevation_amplitude <= 0.0:
		return 0.0
	var frequency := data.elevation_frequency
	return data.elevation_amplitude * (
		sin(x * frequency) * 0.5 + cos(z * frequency * 0.73) * 0.3 + sin((x + z) * frequency * 0.41) * 0.2
	)

func _road_frame(distance: float) -> Dictionary:
	var offset := fposmod(distance, track_length) if data.closed else clampf(distance, 0.0, track_length)
	var point := curve.sample_baked(offset, true)
	point.y = height_at(point.x, point.z) + 0.02
	var ahead := curve.sample_baked(fposmod(offset + 0.7, track_length) if data.closed else minf(offset + 0.7, track_length), true)
	var behind := curve.sample_baked(fposmod(offset - 0.7, track_length) if data.closed else maxf(offset - 0.7, 0.0), true)
	var tangent := ahead - behind
	tangent.y = 0.0
	if tangent.length_squared() < 0.001:
		tangent = Vector3.FORWARD
	tangent = tangent.normalized()
	var side := tangent.cross(Vector3.UP).normalized()
	return {"point": point, "tangent": tangent, "side": side, "offset": offset}

func _create_road() -> void:
	road_material = StandardMaterial3D.new()
	road_material.albedo_color = Color(0.055, 0.058, 0.064)
	road_material.roughness = 0.92
	road_material.metallic = 0.02
	road_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_create_ribbon("RoadSurface", 0.0, data.road_width, road_material, 0.0)
	var line_material := StandardMaterial3D.new()
	line_material.albedo_color = Color(0.9, 0.9, 0.84)
	line_material.emission_enabled = true
	line_material.emission = Color(0.35, 0.35, 0.32)
	line_material.emission_energy_multiplier = 0.15
	line_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_create_ribbon("LeftEdgeLine", -data.road_width * 0.45, 0.16, line_material, 0.018)
	_create_ribbon("RightEdgeLine", data.road_width * 0.45, 0.16, line_material, 0.018)
	# Broken centre markings are generated as small ribbons to keep draw calls low.
	var dash_material := StandardMaterial3D.new()
	dash_material.albedo_color = Color(0.82, 0.72, 0.35)
	dash_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dash_length := 4.0
	var gap := 8.0
	var distance := 4.0
	while distance < track_length:
		_create_ribbon("CentreDash", 0.0, 0.13, dash_material, 0.025, distance, minf(distance + dash_length, track_length))
		distance += dash_length + gap

func _create_ribbon(node_name: String, lateral: float, width: float, mat: Material, lift: float, start: float = 0.0, end: float = -1.0) -> void:
	var finish := track_length if end < 0.0 else end
	var step := 2.0
	var distances: Array[float] = []
	var d := start
	while d < finish:
		distances.append(d)
		d += step
	distances.append(finish)
	if distances.size() < 2:
		return
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i: int in distances.size():
		var frame := _road_frame(distances[i])
		var center: Vector3 = frame["point"] + frame["side"] * lateral + Vector3.UP * lift
		vertices.append(center - frame["side"] * width * 0.5)
		vertices.append(center + frame["side"] * width * 0.5)
		uvs.append(Vector2(0, distances[i] * 0.1))
		uvs.append(Vector2(1, distances[i] * 0.1))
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
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = mat
	add_child(instance)

func _create_checkpoints_and_gantry() -> void:
	for i: int in data.checkpoints:
		var distance := track_length * float(i) / (float(data.checkpoints) if data.closed else float(data.checkpoints - 1))
		var frame := _road_frame(distance)
		var area := Area3D.new()
		area.name = "Checkpoint%02d" % i
		area.collision_layer = 0
		area.collision_mask = 2
		area.monitoring = true
		area.position = frame["point"] + Vector3.UP * 1.2
		area.rotation.y = atan2(-(frame["tangent"] as Vector3).x, -(frame["tangent"] as Vector3).z)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(data.road_width + 3.0, 3.5, 2.0)
		shape.shape = box
		area.add_child(shape)
		area.body_entered.connect(func(body: Node): checkpoint_entered.emit(body, i))
		add_child(area)
		checkpoint_areas.append(area)
		if i > 0:
			_checkpoint_marker(frame, i)
	_create_start_gantry()

func _checkpoint_marker(frame: Dictionary, index: int) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.02, 0.06)
	mat.emission_enabled = true
	mat.emission = Color(0.8, 0.0, 0.03)
	mat.emission_energy_multiplier = 0.4
	for side: float in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.18, 2.2, 0.18)
		post.mesh = mesh
		post.material_override = mat
		post.position = frame["point"] + frame["side"] * side * (data.road_width * 0.55) + Vector3.UP * 1.1
		add_child(post)
	if index % 3 == 0:
		var label := Label3D.new()
		label.text = "%02d" % index
		label.font_size = 72
		label.pixel_size = 0.008
		label.modulate = Color(1, 0.1, 0.15)
		label.position = frame["point"] + Vector3.UP * 2.8
		add_child(label)

func _create_start_gantry() -> void:
	var frame := _road_frame(0.0)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.025, 0.025, 0.03)
	dark.metallic = 0.7
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.92, 0.92, 0.9)
	for side: float in [-1.0, 1.0]:
		CarVisuals.box(self, "GantryPost", Vector3(0.35, 5.8, 0.35), frame["point"] + frame["side"] * side * (data.road_width * 0.58) + Vector3.UP * 2.9, dark)
	CarVisuals.box(self, "GantryBeam", Vector3(data.road_width + 2.0, 0.65, 0.5), frame["point"] + Vector3.UP * 5.65, dark)
	var title := Label3D.new()
	title.text = "★ HAMO RACING ★"
	title.font_size = 120
	title.pixel_size = 0.009
	title.modulate = Color(1.0, 0.03, 0.08)
	title.outline_size = 12
	title.position = frame["point"] + Vector3.UP * 5.65 + frame["tangent"] * 0.29
	title.rotation.y = atan2(-(frame["tangent"] as Vector3).x, -(frame["tangent"] as Vector3).z)
	add_child(title)
	# Checkered start/finish strip.
	var cells := 14
	for i: int in cells:
		var lateral := (float(i) + 0.5) / cells * data.road_width - data.road_width * 0.5
		var tile := CarVisuals.box(self, "StartTile", Vector3(data.road_width / cells, 0.025, 0.9), frame["point"] + frame["side"] * lateral + Vector3.UP * 0.04, white if i % 2 == 0 else dark)
		tile.rotation.y = atan2(-(frame["tangent"] as Vector3).x, -(frame["tangent"] as Vector3).z)
	# Direction lights along the start straight.
	for i: int in range(4, 50, 8):
		var light_frame := _road_frame(float(i))
		for side: float in [-1.0, 1.0]:
			var bulb := OmniLight3D.new()
			bulb.position = light_frame["point"] + light_frame["side"] * side * (data.road_width * 0.55) + Vector3.UP * 3.7
			bulb.light_color = Color(1.0, 0.1, 0.14)
			bulb.light_energy = 1.5
			bulb.omni_range = 10.0
			bulb.shadow_enabled = false
			add_child(bulb)

func _create_barriers() -> void:
	var barrier_mat := StandardMaterial3D.new()
	barrier_mat.albedo_color = Color(0.48, 0.5, 0.53)
	barrier_mat.metallic = 0.55
	barrier_mat.roughness = 0.42
	var red_mat := StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.72, 0.015, 0.04)
	var spacing := 9.0
	var count := int(track_length / spacing)
	for i: int in count:
		var frame := _road_frame(float(i) * spacing)
		var yaw := atan2(-(frame["tangent"] as Vector3).x, -(frame["tangent"] as Vector3).z)
		for side: float in [-1.0, 1.0]:
			var offset := data.road_width * 0.5 + 1.0
			var position: Vector3 = frame["point"] + frame["side"] * side * offset + Vector3.UP * 0.42
			var visual := CarVisuals.box(self, "Barrier", Vector3(0.22, 0.65, spacing * 0.94), position, red_mat if i % 6 == 0 else barrier_mat)
			visual.rotation.y = yaw
			if i % 2 == 0:
				var body := StaticBody3D.new()
				body.position = position
				body.rotation.y = yaw
				var collision := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(0.32, 0.85, spacing * 1.9)
				collision.shape = box
				body.add_child(collision)
				add_child(body)

func _create_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(data.id)
	match data.environment:
		"city": _create_city(rng)
		"mountain": _create_mountains(rng)
		"highway": _create_coast(rng)
		_: _create_stadium(rng)

func _distance_to_track(point: Vector3) -> float:
	var closest := curve.get_closest_point(point)
	return Vector2(point.x - closest.x, point.z - closest.z).length()

func _create_city(rng: RandomNumberGenerator) -> void:
	var palette := [Color(0.08, 0.09, 0.12), Color(0.13, 0.14, 0.17), Color(0.17, 0.15, 0.16), Color(0.06, 0.12, 0.16)]
	for i: int in 72:
		var angle := rng.randf_range(0, TAU)
		var radius := rng.randf_range(90.0, 620.0)
		var position := Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		if _distance_to_track(position) < data.road_width + 22.0:
			continue
		var height := rng.randf_range(10.0, 72.0)
		var width := rng.randf_range(12.0, 30.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = palette[i % palette.size()]
		mat.metallic = 0.45
		mat.roughness = 0.35
		var building := CarVisuals.box(self, "Building", Vector3(width, height, width * rng.randf_range(0.7, 1.4)), position + Vector3.UP * height * 0.5, mat)
		building.visibility_range_end = 500.0
		building.visibility_range_end_margin = 30.0
		if i % 3 == 0:
			var strip := CarVisuals.box(self, "NeonStrip", Vector3(width * 0.8, 0.16, 0.12), position + Vector3(0, height * rng.randf_range(0.35, 0.9), -width * 0.51), StandardMaterial3D.new())
			var neon := strip.material_override as StandardMaterial3D
			neon.albedo_color = Color(0.8, 0.01, 0.06)
			neon.emission_enabled = true
			neon.emission = Color(1.0, 0.0, 0.08)
			neon.emission_energy_multiplier = 3.0
	# Street light poles are visual; only a sparse subset emits real light.
	for i: int in range(20, int(track_length), 42):
		var frame := _road_frame(float(i))
		var side := -1.0 if (i / 42) % 2 == 0 else 1.0
		var base: Vector3 = frame["point"] + frame["side"] * side * (data.road_width * 0.5 + 2.4)
		CarVisuals.box(self, "LightPole", Vector3(0.1, 5.4, 0.1), base + Vector3.UP * 2.7, StandardMaterial3D.new())
		if i % 3 == 0:
			var light := OmniLight3D.new()
			light.position = base + Vector3.UP * 5.2
			light.light_color = Color(1.0, 0.34, 0.25)
			light.light_energy = 2.0
			light.omni_range = 17.0
			add_child(light)

func _create_mountains(rng: RandomNumberGenerator) -> void:
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.17, 0.19, 0.17)
	rock_mat.roughness = 1.0
	for i: int in 34:
		var angle := rng.randf_range(0, TAU)
		var radius := rng.randf_range(120.0, 640.0)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		var height := rng.randf_range(35.0, 120.0)
		var mountain := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = rng.randf_range(25.0, 60.0)
		cone.height = height
		cone.radial_segments = 7
		mountain.mesh = cone
		mountain.material_override = rock_mat
		mountain.position = Vector3(x, height_at(x, z) + height * 0.4, z)
		add_child(mountain)
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.17, 0.09, 0.035)
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.035, 0.17, 0.06)
	for i: int in 110:
		var frame := _road_frame(rng.randf_range(0, track_length))
		var side := -1.0 if i % 2 == 0 else 1.0
		var distance := data.road_width + rng.randf_range(8.0, 60.0)
		var pos: Vector3 = frame["point"] + frame["side"] * side * distance
		pos.y = height_at(pos.x, pos.z)
		CarVisuals.box(self, "Trunk", Vector3(0.25, 1.8, 0.25), pos + Vector3.UP * 0.9, trunk_mat)
		var crown := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = rng.randf_range(1.0, 1.8)
		cone.height = rng.randf_range(3.0, 5.0)
		cone.radial_segments = 7
		crown.mesh = cone
		crown.material_override = leaf_mat
		crown.position = pos + Vector3.UP * 3.0
		crown.visibility_range_end = 350.0
		add_child(crown)

func _create_coast(_rng: RandomNumberGenerator) -> void:
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2000, 2000)
	water.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.015, 0.16, 0.25)
	mat.metallic = 0.65
	mat.roughness = 0.16
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.9
	water.material_override = mat
	water.position = Vector3(480, -1.0, -150)
	add_child(water)
	for i: int in 28:
		var frame := _road_frame(float(i) * track_length / 28.0)
		var pole := CarVisuals.box(self, "CoastalPost", Vector3(0.16, 1.4, 0.16), frame["point"] + frame["side"] * (data.road_width * 0.5 + 1.3) + Vector3.UP * 0.6, StandardMaterial3D.new())
		(pole.material_override as StandardMaterial3D).albedo_color = Color(0.9, 0.9, 0.85)

func _create_stadium(_rng: RandomNumberGenerator) -> void:
	for sector: int in 6:
		var frame := _road_frame(track_length * float(sector) / 6.0)
		for side: float in [-1.0, 1.0]:
			var base: Vector3 = frame["point"] + frame["side"] * side * (data.road_width + 14.0)
			for row: int in 4:
				var stand := CarVisuals.box(self, "Grandstand", Vector3(15.0, 0.55, 1.4), base + Vector3.UP * (0.5 + row * 0.65) + frame["side"] * side * row * 0.8, StandardMaterial3D.new())
				(stand.material_override as StandardMaterial3D).albedo_color = Color(0.13, 0.14, 0.16) if row % 2 == 0 else Color(0.55, 0.02, 0.05)
	var board_mat := StandardMaterial3D.new()
	board_mat.albedo_color = Color(0.03, 0.03, 0.035)
	for i: int in range(30, int(track_length), 105):
		var frame := _road_frame(float(i))
		var side := -1.0 if (i / 105) % 2 == 0 else 1.0
		var board := CarVisuals.box(self, "AdBoard", Vector3(9.0, 1.7, 0.18), frame["point"] + frame["side"] * side * (data.road_width * 0.5 + 1.7) + Vector3.UP * 1.0, board_mat)
		var label := Label3D.new()
		label.text = "HAMO RACING — DRIVE YOUR LEGEND"
		label.font_size = 60
		label.pixel_size = 0.008
		label.modulate = Color(1.0, 0.03, 0.08)
		label.position = board.position + frame["side"] * side * 0.11
		add_child(label)

func _create_track_labels() -> void:
	# Floating route markers are visible from a distance and aid navigation.
	for i: int in range(1, data.checkpoints):
		if i % 2 != 0:
			continue
		var frame := _road_frame(track_length * float(i) / float(data.checkpoints))
		var label := Label3D.new()
		label.text = "HAMO  //  %s  //  %02d" % [data.display_name, i]
		label.font_size = 58
		label.pixel_size = 0.009
		label.modulate = Color(0.92, 0.92, 0.9)
		label.position = frame["point"] + Vector3.UP * 4.5
		add_child(label)

## Builds a right-handed basis whose local -Z axis (the car's nose) points along
## the supplied forward vector. VehicleBody3D applies positive engine force along
## local +Z, so every spawn transform must follow this exact convention.
static func basis_facing(forward: Vector3) -> Basis:
	var z_axis := -forward.normalized()
	var up := Vector3.UP if absf(z_axis.dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
	var x_axis := up.cross(z_axis).normalized()
	var y_axis := z_axis.cross(x_axis).normalized()
	return Basis(x_axis, y_axis, z_axis)

func transform_at_distance(distance: float, lateral: float = 0.0) -> Transform3D:
	var frame := _road_frame(distance)
	var origin: Vector3 = frame["point"] + frame["side"] * lateral + Vector3.UP * 1.0
	return Transform3D(basis_facing(frame["tangent"]), origin)

func closest_transform(world_position: Vector3) -> Transform3D:
	return transform_at_distance(curve.get_closest_offset(world_position), 0.0)

func closest_offset(world_position: Vector3) -> float:
	return curve.get_closest_offset(world_position)

func tangent_at(distance: float) -> Vector3:
	return _road_frame(distance)["tangent"]

func set_quality(level: String) -> void:
	if sun:
		sun.shadow_enabled = level != "low"
		sun.directional_shadow_max_distance = {"low": 45.0, "medium": 90.0, "high": 150.0, "ultra": 260.0}.get(level, 150.0)
	if world_environment and world_environment.environment:
		world_environment.environment.glow_enabled = level in ["high", "ultra"]
		world_environment.environment.fog_enabled = level != "low"