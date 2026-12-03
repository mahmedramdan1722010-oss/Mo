class_name CarVisuals
extends Node3D
## Builds original stylized 3D car bodies at runtime.
## No manufacturer logos, paid models or external textures are used.

static func material(color: Color, metallic: float = 0.1, roughness: float = 0.5, emission: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	if energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = energy
	return mat

static func box(parent: Node, node_name: String, size: Vector3, position: Vector3, mat: Material, rotation_degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = mat
	mesh_instance.position = position
	mesh_instance.rotation_degrees = rotation_degrees
	parent.add_child(mesh_instance)
	return mesh_instance

static func build_body(car: CarData, paint: Color, player_car: bool = false, night: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "BodyVisual"
	var length := 4.2
	var width := 1.84
	var body_height := 0.43
	var cabin_z := 0.18
	var cabin_height := 0.48
	match car.body_style:
		"muscle":
			length = 4.62
			width = 2.0
			body_height = 0.5
			cabin_height = 0.53
		"hyper":
			length = 4.38
			width = 1.98
			body_height = 0.36
			cabin_height = 0.4
			cabin_z = 0.28
		"prototype":
			length = 4.5
			width = 2.02
			body_height = 0.32
			cabin_height = 0.38
			cabin_z = 0.18
		"roadster":
			length = 4.1
			width = 1.86
			body_height = 0.39
			cabin_height = 0.34
	var paint_mat := material(paint, 0.72, 0.22)
	paint_mat.clearcoat_enabled = true
	paint_mat.clearcoat = 0.85
	paint_mat.clearcoat_roughness = 0.12
	var dark_paint := material(paint.darkened(0.32), 0.6, 0.3)
	var carbon := material(Color(0.025, 0.027, 0.032), 0.5, 0.4)
	var glass := material(Color(0.035, 0.075, 0.1, 0.78), 0.35, 0.08)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var chrome := material(Color(0.58, 0.62, 0.67), 0.92, 0.18)
	var headlight := material(Color(0.82, 0.94, 1.0), 0.15, 0.12, Color(0.7, 0.9, 1.0), 2.4)
	var brake_light := material(Color(0.75, 0.01, 0.015), 0.2, 0.18, Color(1.0, 0.0, 0.02), 1.6)
	# Main shell, sculpted with separate panels rather than one floating block.
	box(root, "LowerBody", Vector3(width, body_height, length * 0.88), Vector3(0, 0.64, 0), paint_mat)
	box(root, "Hood", Vector3(width * 0.91, 0.15, length * 0.28), Vector3(0, 0.91, -length * 0.3), paint_mat, Vector3(-2.5, 0, 0))
	box(root, "FrontBumper", Vector3(width * 0.97, 0.22, 0.24), Vector3(0, 0.55, -length * 0.47), dark_paint)
	box(root, "RearBumper", Vector3(width * 0.98, 0.24, 0.25), Vector3(0, 0.57, length * 0.46), dark_paint)
	box(root, "FrontSplitter", Vector3(width * 1.01, 0.07, 0.36), Vector3(0, 0.39, -length * 0.46), carbon)
	box(root, "LeftSkirt", Vector3(0.08, 0.12, length * 0.59), Vector3(-width * 0.5, 0.4, 0.05), carbon)
	box(root, "RightSkirt", Vector3(0.08, 0.12, length * 0.59), Vector3(width * 0.5, 0.4, 0.05), carbon)
	# Glasshouse and visible interior.
	box(root, "CabinGlass", Vector3(width * 0.76, cabin_height, length * 0.36), Vector3(0, 1.04 + cabin_height * 0.25, cabin_z), glass)
	box(root, "Roof", Vector3(width * 0.71, 0.09, length * 0.2), Vector3(0, 1.08 + cabin_height * 0.5, cabin_z + 0.08), paint_mat)
	box(root, "WindshieldBand", Vector3(width * 0.77, 0.055, 0.06), Vector3(0, 1.15 + cabin_height * 0.36, cabin_z - length * 0.17), carbon, Vector3(-18, 0, 0))
	box(root, "InteriorFloor", Vector3(width * 0.65, 0.08, length * 0.3), Vector3(0, 0.84, cabin_z), carbon)
	box(root, "SeatL", Vector3(0.36, 0.38, 0.36), Vector3(-0.36, 1.0, cabin_z + 0.17), carbon, Vector3(-10, 0, 0))
	box(root, "SeatR", Vector3(0.36, 0.38, 0.36), Vector3(0.36, 1.0, cabin_z + 0.17), carbon, Vector3(-10, 0, 0))
	# Doors, handles and mirrors make the body read as a car at close range.
	for side: float in [-1.0, 1.0]:
		box(root, "DoorL" if side < 0 else "DoorR", Vector3(0.025, 0.4, length * 0.32), Vector3(side * width * 0.505, 0.75, 0.24), dark_paint)
		box(root, "HandleL" if side < 0 else "HandleR", Vector3(0.035, 0.035, 0.22), Vector3(side * width * 0.525, 0.9, 0.42), chrome)
		box(root, "MirrorL" if side < 0 else "MirrorR", Vector3(0.23, 0.12, 0.28), Vector3(side * width * 0.54, 1.12, cabin_z - 0.37), paint_mat)
	# Lighting clusters.
	for side: float in [-1.0, 1.0]:
		box(root, "HeadlightL" if side < 0 else "HeadlightR", Vector3(0.43, 0.12, 0.045), Vector3(side * width * 0.29, 0.78, -length * 0.455), headlight)
		box(root, "TailLightL" if side < 0 else "TailLightR", Vector3(0.46, 0.11, 0.05), Vector3(side * width * 0.29, 0.77, length * 0.455), brake_light)
	box(root, "Grille", Vector3(width * 0.46, 0.14, 0.04), Vector3(0, 0.58, -length * 0.484), carbon)
	box(root, "RearPlate", Vector3(0.48, 0.13, 0.035), Vector3(0, 0.64, length * 0.482), chrome)
	if car.body_style in ["hyper", "prototype"] or car.category == "Racing":
		box(root, "WingBlade", Vector3(width * 1.02, 0.08, 0.35), Vector3(0, 1.22, length * 0.39), carbon)
		box(root, "WingPostL", Vector3(0.07, 0.4, 0.08), Vector3(-width * 0.33, 1.0, length * 0.38), carbon)
		box(root, "WingPostR", Vector3(0.07, 0.4, 0.08), Vector3(width * 0.33, 1.0, length * 0.38), carbon)
		box(root, "RearDiffuser", Vector3(width * 0.82, 0.12, 0.36), Vector3(0, 0.38, length * 0.45), carbon)
	if car.body_style == "roadster":
		box(root, "OpenCockpit", Vector3(width * 0.58, 0.06, length * 0.21), Vector3(0, 1.06, cabin_z + 0.03), carbon)
	if night:
		for side: float in [-1.0, 1.0]:
			var lamp := SpotLight3D.new()
			lamp.name = "HeadlampBeam"
			lamp.position = Vector3(side * width * 0.29, 0.82, -length * 0.43)
			lamp.rotation_degrees = Vector3(-7, 0, 0)
			lamp.light_color = Color(0.82, 0.92, 1.0)
			lamp.light_energy = 2.5 if player_car else 1.5
			lamp.spot_range = 34.0
			lamp.spot_angle = 34.0
			lamp.shadow_enabled = false
			root.add_child(lamp)
	root.set_meta("brake_material", brake_light)
	root.set_meta("paint_material", paint_mat)
	root.set_meta("body_width", width)
	root.set_meta("body_length", length)
	root.scale = Vector3.ONE * car.model_scale
	return root

static func add_wheel_visual(wheel_node: Node3D, style: int, radius: float, width: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "WheelVisual"
	wheel_node.add_child(pivot)
	var tire_mat := material(Color(0.012, 0.012, 0.014), 0.0, 0.9)
	var rim_colors := [Color(0.5, 0.53, 0.58), Color(0.05, 0.05, 0.055), Color(0.78, 0.61, 0.18), Color(0.7, 0.75, 0.82)]
	var rim_mat := material(rim_colors[clampi(style, 0, 3)], 0.92, 0.2)
	var brake_mat := material(Color(0.25, 0.26, 0.27), 0.75, 0.42)
	var tire := MeshInstance3D.new()
	tire.name = "Tire"
	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = radius
	tire_mesh.bottom_radius = radius
	tire_mesh.height = width
	tire_mesh.radial_segments = 20
	tire.mesh = tire_mesh
	tire.material_override = tire_mat
	tire.rotation_degrees.z = 90
	pivot.add_child(tire)
	for side: float in [-1.0, 1.0]:
		var rim := MeshInstance3D.new()
		rim.name = "Rim"
		var rim_mesh := CylinderMesh.new()
		rim_mesh.top_radius = radius * (0.58 + float(style) * 0.015)
		rim_mesh.bottom_radius = rim_mesh.top_radius
		rim_mesh.height = width + 0.018
		rim_mesh.radial_segments = 12 if style != 3 else 20
		rim.mesh = rim_mesh
		rim.material_override = rim_mat
		rim.rotation_degrees.z = 90
		pivot.add_child(rim)
		var hub := MeshInstance3D.new()
		var hub_mesh := CylinderMesh.new()
		hub_mesh.top_radius = radius * 0.16
		hub_mesh.bottom_radius = hub_mesh.top_radius
		hub_mesh.height = width + 0.035
		hub_mesh.radial_segments = 12
		hub.mesh = hub_mesh
		hub.material_override = brake_mat
		hub.rotation_degrees.z = 90
		pivot.add_child(hub)
	# Five visible spokes per outside face.
	if style != 1:
		for spoke: int in range(5):
			var arm := box(pivot, "Spoke%d" % spoke, Vector3(width + 0.035, radius * 0.09, radius * 0.47), Vector3.ZERO, rim_mat)
			arm.rotation.x = deg_to_rad(float(spoke) * 72.0)
	return pivot