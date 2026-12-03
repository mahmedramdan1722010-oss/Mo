extends Control
## Region-select map for the seamless free-roam world.

signal close_requested

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.8)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UIStyle.panel(0.98)
	panel.custom_minimum_size = Vector2(840, 570)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	header.add_child(UIStyle.title("HAMO WORLD MAP", 34))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var close := UIStyle.small_button(Localization.t("back"))
	close.pressed.connect(func(): close_requested.emit())
	header.add_child(close)
	box.add_child(UIStyle.label("One seamless road network. Select a starting region or drive between all three.", 15, UIStyle.MUTED))
	# Stylized route map: city → coastal highway → mountain pass.
	var map := Control.new()
	map.custom_minimum_size = Vector2(780, 115)
	box.add_child(map)
	var line := ColorRect.new()
	line.color = UIStyle.RED
	line.position = Vector2(90, 54)
	line.size = Vector2(600, 4)
	map.add_child(line)
	for item: Array in [["city", 90, "DOWNTOWN"], ["highway", 390, "COASTAL HIGHWAY"], ["mountain", 690, "MOUNTAIN PASS"]]:
		var node := Button.new()
		node.text = "●"
		node.flat = true
		node.add_theme_font_size_override("font_size", 38)
		node.add_theme_color_override("font_color", UIStyle.RED)
		node.position = Vector2(int(item[1]) - 24, 26)
		node.size = Vector2(50, 50)
		node.pressed.connect(func(): _select(str(item[0])))
		map.add_child(node)
		var label := UIStyle.label(str(item[2]), 14)
		label.position = Vector2(int(item[1]) - 90, 82)
		label.size = Vector2(180, 25)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		map.add_child(label)
	for zone: Array in [
		["city", "DOWNTOWN", "Modern towers, wide streets, intersections, neon and technical city routes."],
		["highway", "COASTAL HIGHWAY", "Multi-lane coastal sweepers, ocean, guardrails, rest areas and traffic."],
		["mountain", "MOUNTAIN PASS", "Elevation, forests, cliffs, hairpins, tunnels and mountain traffic."],
	]:
		var button := UIStyle.button("%s\n%s" % [Localization.t(str(zone[0])), zone[2]], 16)
		button.custom_minimum_size.y = 70
		button.pressed.connect(func(): _select(str(zone[0])))
		box.add_child(button)

func _select(zone: String) -> void:
	GameState.world_spawn_zone = zone
	Audio.play_ui()
	get_tree().root.get_node("App").call("goto_world")