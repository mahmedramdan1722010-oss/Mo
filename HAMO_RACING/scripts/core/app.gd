extends Node
## Root scene flow controller with short cinematic fades.

const INTRO_SCRIPT := preload("res://scripts/ui/intro.gd")
const MAIN_MENU_SCENE := preload("res://scenes/main_menu/main_menu.tscn")
const RACE_SCENE := preload("res://scenes/racing/race.tscn")
const WORLD_SCENE := preload("res://scenes/world/world.tscn")
const GARAGE_SCENE := preload("res://scenes/garage/garage.tscn")
const REPLAY_SCENE := preload("res://scenes/racing/replay.tscn")
const CAREER_SCRIPT := preload("res://scripts/ui/career_screen.gd")
const CHAMPIONSHIP_SCRIPT := preload("res://scripts/ui/championship_screen.gd")

var current_screen: Node
var fade_layer: CanvasLayer
var fade_rect: ColorRect
var _transitioning := false

func _ready() -> void:
	name = "App"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_fade()
	Audio.start_music()
	show_intro()

func _create_fade() -> void:
	fade_layer = CanvasLayer.new()
	fade_layer.layer = 100
	add_child(fade_layer)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_layer.add_child(fade_rect)

func show_intro() -> void:
	_replace_screen(INTRO_SCRIPT.new())

func goto_main_menu() -> void:
	_transition_to(MAIN_MENU_SCENE)

func goto_race() -> void:
	_transition_to(RACE_SCENE)

func goto_world() -> void:
	_transition_to(WORLD_SCENE)

func goto_garage() -> void:
	_transition_to(GARAGE_SCENE)

func goto_replay() -> void:
	_transition_to(REPLAY_SCENE)

func goto_career() -> void:
	_transition_to(CAREER_SCRIPT.new())

func goto_championships() -> void:
	_transition_to(CHAMPIONSHIP_SCRIPT.new())

func _transition_to(next: Variant) -> void:
	if _transitioning:
		return
	_transitioning = true
	get_tree().paused = false
	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, 0.22)
	await tween.finished
	if next is PackedScene:
		_replace_screen((next as PackedScene).instantiate())
	elif next is Node:
		_replace_screen(next)
	else:
		push_error("Invalid scene transition")
	var fade_in := create_tween()
	fade_in.tween_property(fade_rect, "color:a", 0.0, 0.32)
	await fade_in.finished
	_transitioning = false

func _replace_screen(screen: Node) -> void:
	if current_screen and is_instance_valid(current_screen):
		current_screen.queue_free()
	current_screen = screen
	add_child(current_screen)
	_apply_reading_direction(current_screen)

func _apply_reading_direction(screen_node: Node) -> void:
	# Top-level controls switch to RTL when Arabic is active; every child control
	# inherits the direction, so screens do not need per-label handling.
	var direction := Control.LAYOUT_DIRECTION_RTL if Localization.is_rtl() else Control.LAYOUT_DIRECTION_LTR
	for child: Node in screen_node.get_children():
		if child is Control:
			(child as Control).layout_direction = direction

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		GameState.save()
		get_tree().quit()