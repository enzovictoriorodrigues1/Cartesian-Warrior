extends Node

const PLAYER_SCRIPT = preload("res://scripts/Player.gd")

func _ready() -> void:
	var player := PLAYER_SCRIPT.new()
	if not player.has_method("adjust_camera_zoom"):
		push_error("Missing camera zoom interface")
		player.free()
		get_tree().quit(1)
		return
	player.target_zoom = 1.5
	player.adjust_camera_zoom(0.1)
	if not is_equal_approx(player.target_zoom, 1.6):
		push_error("Minus must zoom in")
		get_tree().quit(1)
		return
	player.target_zoom = 2.5
	player.adjust_camera_zoom(0.1)
	if not is_equal_approx(player.target_zoom, 2.5):
		push_error("Zoom in must respect the upper limit")
		get_tree().quit(1)
		return
	player.target_zoom = 1.0
	player.adjust_camera_zoom(-0.1)
	if not is_equal_approx(player.target_zoom, 1.0):
		push_error("Zoom out must respect the lower limit")
		get_tree().quit(1)
		return
	player.free()
	print("PASS: camera zoom limits")
	get_tree().quit(0)
