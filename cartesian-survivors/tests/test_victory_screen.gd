extends Node

const UI_SCENE = preload("res://scenes/UI.tscn")

func _ready() -> void:
	var ui := UI_SCENE.instantiate() as GameUI
	add_child(ui)
	if not ui.has_method("show_victory") or not ui.has_method("continue_after_victory"):
		_fail("Victory screen interfaces are missing")
		return
	var panel := ui.get_node_or_null("CanvasLayer/VictoryPanel") as Control
	if panel == null or panel.visible:
		_fail("Victory panel must exist and start hidden")
		return
	ui.survival_time = 125.0
	ui.kill_count = 42
	ui.show_victory()
	if not panel.visible or not get_tree().paused:
		_fail("Victory must show the panel and pause the game")
		return
	var escape := InputEventKey.new()
	escape.pressed = true
	escape.keycode = KEY_ESCAPE
	ui._unhandled_input(escape)
	if not get_tree().paused:
		_fail("Escape must not unpause gameplay behind the victory panel")
		return
	var stats := ui.get_node("CanvasLayer/VictoryPanel/CenterContainer/VictoryBox/StatsLabel") as Label
	if not stats.text.contains("02:05") or not stats.text.contains("42"):
		_fail("Victory must display run statistics")
		return
	ui.continue_after_victory()
	if panel.visible or get_tree().paused:
		_fail("Continue must hide victory and resume the same run")
		return
	ui.show_victory()
	ui._on_player_died()
	var game_over := ui.get_node("CanvasLayer/GameOverPanel") as Control
	if panel.visible or not game_over.visible or not get_tree().paused:
		_fail("Game over must take priority when death and victory overlap")
		return
	print("PASS: victory screen flow")
	get_tree().quit(0)

func _fail(message: String) -> void:
	push_error(message)
	get_tree().paused = false
	get_tree().quit(1)
