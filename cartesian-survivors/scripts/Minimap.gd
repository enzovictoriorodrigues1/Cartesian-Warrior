extends Control

var WORLD_HALF_SIZE: Vector2 = BalanceConfig.world_half_size
const MAP_SIZE: Vector2 = Vector2(260.0, 180.0)
const MAP_MARGIN: float = 18.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -MAP_SIZE.x - MAP_MARGIN
	offset_top = 82.0
	offset_right = -MAP_MARGIN
	offset_bottom = 82.0 + MAP_SIZE.y
	custom_minimum_size = MAP_SIZE
	z_index = 100
	visible = true
	var quarter_label: Label
	quarter_label = Label.new()
	quarter_label.name = "QuarterLabel"
	quarter_label.position = Vector2(0.0, MAP_SIZE.y + 8.0)
	quarter_label.size = Vector2(MAP_SIZE.x, 30.0)
	quarter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quarter_label.add_theme_font_size_override("font_size", 18)
	var bold_font := FontVariation.new()
	bold_font.base_font = preload("res://assets/Fonts/JetBrainsMono-Regular.ttf")
	bold_font.variation_embolden = 0.8
	quarter_label.add_theme_font_override("font", bold_font)
	quarter_label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05))
	quarter_label.add_theme_constant_override("outline_size", 5)
	add_child(quarter_label)

	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	queue_redraw()

func _process(_delta: float) -> void:
	if get_tree().paused:
		return
	queue_redraw()
	if has_node("/root/QuarterManager"):
		var qm = get_node("/root/QuarterManager")
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			var q = qm.get_quarter_index_at(players[0].global_position)
			var q_name = qm.QUARTERS[q]
			if not qm.is_quarter_unlocked(q):
				$QuarterLabel.text = q_name + " (LOCKED)"
				$QuarterLabel.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
			else:
				$QuarterLabel.text = q_name
				$QuarterLabel.add_theme_color_override("font_color", Color(1, 1, 1))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color(0.025, 0.035, 0.05, 0.84), true)
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color(0.65, 0.72, 0.8, 0.85), false, 1.5)
	var origin: Vector2 = MAP_SIZE * 0.5
	draw_line(Vector2(origin.x, 5.0), Vector2(origin.x, MAP_SIZE.y - 5.0), Color(0.85, 0.35, 0.3, 0.9), 1.0)
	draw_line(Vector2(5.0, origin.y), Vector2(MAP_SIZE.x - 5.0, origin.y), Color(0.85, 0.35, 0.3, 0.9), 1.0)
	draw_circle(origin, 3.0, Color(1.0, 0.8, 0.2))
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	var expansion: float = 1.0
	for group in [players, enemies]:
		for node in group:
			var body := node as Node2D
			if body:
				var pos: Vector2 = body.global_position
				var ratio: float = maxf(absf(pos.x) / WORLD_HALF_SIZE.x, absf(pos.y) / WORLD_HALF_SIZE.y)
				expansion = maxf(expansion, ratio * 1.08)
	var world_half_size: Vector2 = WORLD_HALF_SIZE * expansion
	for node in players:
		var body := node as Node2D
		if body:
			draw_dot(body.global_position, Color(0.2, 1.0, 0.45), 4.0, world_half_size)
	for node in enemies:
		var enemy := node as Node2D
		if enemy:
			var boss := node.is_in_group("bosses")
			var elite := node.is_in_group("minibosses")
			draw_dot(enemy.global_position, Color("#ff9054") if boss or elite else Color(1.0, 0.25, 0.25), 5.0 if boss else (4.0 if elite else 2.5), world_half_size)
	for node in get_tree().get_nodes_in_group("chests"):
		var chest := node as Node2D
		if chest:
			draw_dot(chest.global_position, Color("#ffcb59"), 3.0, world_half_size)

	for node in get_tree().get_nodes_in_group("math_stations"):
		var station := node as Node2D
		if station:
			draw_dot(station.global_position, Color("#79d9e7"), 3.5, world_half_size)

func draw_dot(world_position: Vector2, color: Color, radius: float, world_half_size: Vector2) -> void:
	var map_position: Vector2 = Vector2(world_position.x / (world_half_size.x * 2.0) + 0.5, world_position.y / (world_half_size.y * 2.0) + 0.5) * MAP_SIZE
	if Rect2(Vector2.ZERO, MAP_SIZE).has_point(map_position):
		draw_circle(map_position, radius, color)
