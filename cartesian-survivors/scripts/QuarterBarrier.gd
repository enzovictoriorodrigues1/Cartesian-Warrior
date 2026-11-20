extends Node2D

const WORLD_HALF := Vector2(3500.0, 2500.0)
const WALL_COLOR := Color(1.0, 0.12, 0.12, 0.9)
const WALL_WIDTH := 10.0

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var qm = QuarterManager
	if qm.is_quarter_unlocked(0) and not qm.is_quarter_unlocked(1):
		draw_line(Vector2(0.0, -WORLD_HALF.y), Vector2(0.0, 0.0), WALL_COLOR, WALL_WIDTH, true)
	if qm.is_quarter_unlocked(0) and not qm.is_quarter_unlocked(3):
		draw_line(Vector2(0.0, 0.0), Vector2(WORLD_HALF.x, 0.0), WALL_COLOR, WALL_WIDTH, true)
	if qm.is_quarter_unlocked(1) and not qm.is_quarter_unlocked(2):
		draw_line(Vector2(-WORLD_HALF.x, 0.0), Vector2(0.0, 0.0), WALL_COLOR, WALL_WIDTH, true)
	if qm.is_quarter_unlocked(3) and not qm.is_quarter_unlocked(2):
		draw_line(Vector2(0.0, 0.0), Vector2(0.0, WORLD_HALF.y), WALL_COLOR, WALL_WIDTH, true)