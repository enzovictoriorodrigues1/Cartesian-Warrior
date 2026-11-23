extends Node2D

const WORLD_HALF := Vector2(3500.0, 2500.0)
const WALL_GLOW := Color(0.95, 0.08, 0.16, 0.22)
const WALL_COLOR := Color(0.96, 0.12, 0.18, 0.96)
const WALL_CORE := Color(1.0, 0.78, 0.22, 1.0)
const WALL_WIDTH := 12.0
const WARNING_TEXT := "QUADRANTE BLOQUEADO"

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var qm = QuarterManager
	if qm.is_quarter_unlocked(0) and not qm.is_quarter_unlocked(1):
		_draw_barrier(Vector2(0.0, -WORLD_HALF.y), Vector2(0.0, 0.0), Vector2(24.0, 0.0))
	if qm.is_quarter_unlocked(0) and not qm.is_quarter_unlocked(3):
		_draw_barrier(Vector2(0.0, 0.0), Vector2(WORLD_HALF.x, 0.0), Vector2(0.0, -24.0))
	if qm.is_quarter_unlocked(1) and not qm.is_quarter_unlocked(2):
		_draw_barrier(Vector2(-WORLD_HALF.x, 0.0), Vector2(0.0, 0.0), Vector2(0.0, -24.0))
	if qm.is_quarter_unlocked(3) and not qm.is_quarter_unlocked(2):
		_draw_barrier(Vector2(0.0, 0.0), Vector2(0.0, WORLD_HALF.y), Vector2(24.0, 0.0))

func _draw_barrier(from: Vector2, to: Vector2, label_offset: Vector2) -> void:
	draw_line(from, to, WALL_GLOW, 34.0, true)
	draw_line(from, to, WALL_COLOR, WALL_WIDTH, true)
	draw_line(from, to, WALL_CORE, 3.0, true)
	var length := from.distance_to(to)
	var warning_count := maxi(1, floori(length / 680.0))
	var font := ThemeDB.fallback_font
	for index in range(warning_count):
		var ratio := (float(index) + 0.5) / float(warning_count)
		var point := from.lerp(to, ratio) + label_offset
		draw_string_outline(font, point - Vector2(180.0, 0.0), WARNING_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 360.0, 22, 6, Color("#3b1020"))
		draw_string(font, point - Vector2(180.0, 0.0), WARNING_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 360.0, 22, Color.WHITE)
