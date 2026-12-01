extends Node2D

var WORLD_HALF: Vector2 = BalanceConfig.world_half_size
const WALL_COLOR := Color(1.0, 0.12, 0.12, 0.9)
const WALL_WIDTH := 10.0
var _last_unlocked: int = -1

func _process(_delta: float) -> void:
	var current_unlocked := QuarterManager.unlocked_quarters
	if current_unlocked != _last_unlocked:
		_last_unlocked = current_unlocked
		queue_redraw()

func _draw() -> void:
	# Outer map boundary so the player can clearly see the edge of the world
	var world_rect := Rect2(-WORLD_HALF, WORLD_HALF * 2.0)
	draw_rect(world_rect, Color(0.65, 0.08, 0.12, 0.65), false, 28.0)
	draw_rect(world_rect, Color(1.0, 0.45, 0.2, 0.95), false, 10.0)

	var qm = QuarterManager
	if qm.is_quarter_unlocked(0) and not qm.is_quarter_unlocked(1):
		draw_line(Vector2(0.0, -WORLD_HALF.y), Vector2(0.0, 0.0), WALL_COLOR, WALL_WIDTH, true)
	if qm.is_quarter_unlocked(0) and not qm.is_quarter_unlocked(3):
		draw_line(Vector2(0.0, 0.0), Vector2(WORLD_HALF.x, 0.0), WALL_COLOR, WALL_WIDTH, true)
	if qm.is_quarter_unlocked(1) and not qm.is_quarter_unlocked(2):
		draw_line(Vector2(-WORLD_HALF.x, 0.0), Vector2(0.0, 0.0), WALL_COLOR, WALL_WIDTH, true)
	if qm.is_quarter_unlocked(2) and not qm.is_quarter_unlocked(3):
		draw_line(Vector2(0.0, 0.0), Vector2(0.0, WORLD_HALF.y), WALL_COLOR, WALL_WIDTH, true)