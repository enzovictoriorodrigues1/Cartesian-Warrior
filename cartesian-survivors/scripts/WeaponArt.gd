class_name WeaponArt extends Node2D

const ATLAS = preload("res://assets/Arts/armas-em-acao.png")
const ATLAS_REGIONS := {
	"pencil": Rect2(0, 0, 32, 12),
	"compass": Rect2(34, 0, 26, 34),
	"set_square": Rect2(64, 0, 34, 34),
	"protractor": Rect2(0, 36, 64, 24),
	"ruler": Rect2(0, 64, 128, 22),
}
const IMPACT_DURATION := 0.26
const GRAPHITE_TRAIL_POINTS := 10

var kind: StringName
var extent: Vector2
var duration: float
var travel_direction: Vector2
var tint := Color.WHITE

var elapsed := 0.0
var pencil_trail := PackedVector2Array()

func configure(weapon: StringName, visual_size: Vector2, lifetime: float = INF, direction: Vector2 = Vector2.ZERO) -> void:
	kind = weapon
	extent = visual_size
	duration = lifetime
	travel_direction = direction
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 2
	name = "Art"

static func spawn_impact(parent: Node2D, point: Vector2, color: Color, radius: float) -> void:
	if not is_instance_valid(parent):
		return
	var art := WeaponArt.new()
	art.configure(&"impact", Vector2.ONE * radius, IMPACT_DURATION)
	art.tint = color
	art.position = parent.to_local(point)
	parent.add_child.call_deferred(art, true)

func _process(delta: float) -> void:
	var p := get_parent()
	if p != null and p.has_meta("dropping") and bool(p.get_meta("dropping")):
		queue_redraw()
		return
	elapsed += delta
	if kind == &"impact" and elapsed >= duration:
		queue_free()
		return
	if kind == &"pencil":
		_sample_pencil_trail()
	queue_redraw()

func _draw() -> void:
	match kind:
		&"pencil": _draw_pencil()
		&"compass": _draw_compass()
		&"set_square": _draw_set_square()
		&"protractor": _draw_protractor()
		&"ruler": _draw_ruler()
		&"impact": _draw_impact()

func _draw_sprite(size: Vector2, center: Vector2 = Vector2.ZERO, color: Color = Color.WHITE) -> void:
	var region: Rect2 = ATLAS_REGIONS[kind]
	draw_texture_rect_region(ATLAS, Rect2(center - size * 0.5, size), region, color)

func _sample_pencil_trail() -> void:
	if not pencil_trail.is_empty() and pencil_trail[-1].distance_squared_to(global_position) < 36.0:
		return
	pencil_trail.append(global_position)
	if pencil_trail.size() > GRAPHITE_TRAIL_POINTS:
		pencil_trail.remove_at(0)

func _draw_pencil() -> void:
	for index in range(pencil_trail.size() - 1):
		var strength := float(index + 1) / float(pencil_trail.size())
		var point := to_local(pencil_trail[index])
		var next := to_local(pencil_trail[index + 1])
		draw_line(point, next, Color(0.27, 0.22, 0.36, 0.75 * strength), 2.0 + 4.0 * strength)
		if index % 2 == 0:
			draw_rect(Rect2(point + Vector2(-2, 3), Vector2(3, 3)), Color(1.0, 0.73, 0.38, 0.7 * strength))
	draw_line(Vector2(-26, 0), Vector2(-10, 0), Color("#ffcb59"), 2.0)
	_draw_sprite(extent)

func _draw_compass() -> void:
	var radius := extent.x * 0.5
	var glow := 0.26 + 0.08 * sin(elapsed * 5.0)
	draw_circle(Vector2.ZERO, radius, Color(0.15, 0.62, 0.79, 0.07))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, Color(0.14, 0.63, 0.83, glow), 10.0)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, Color("#438da5"), 2.0)
	for index in range(12):
		var angle := index * TAU / 12.0
		draw_arc(Vector2.ZERO, radius - 10.0, angle, angle + 0.22, 6, Color(0.32, 0.75, 0.85, 0.46), 2.0)
	var num_points: int = int(get_parent().get_meta("compass_points", 2)) if get_parent() and get_parent().has_meta("compass_points") else 2
	for index in range(num_points):
		var angle := float(index) * (TAU / float(num_points))
		var center := Vector2.from_angle(angle) * (radius - 8.0)
		draw_arc(Vector2.ZERO, radius, angle - 0.68, angle + 0.12, 16, Color("#92faec"), 4.0)
		draw_set_transform(center, angle - PI * 0.5)
		_draw_sprite(Vector2(26, 34))
	draw_set_transform(Vector2.ZERO)

func _draw_set_square() -> void:
	var fade := clampf((duration - elapsed) * 5.0, 0.0, 1.0)
	var glow := 0.42 + 0.14 * sin(elapsed * 20.0)
	draw_line(Vector2(-extent.x * 0.5, -extent.y * 0.5), Vector2(extent.x * 0.5, extent.y * 0.5), Color(1.0, 0.65, 0.25, glow * fade), maxf(6.0, extent.x * 0.08))
	_draw_sprite(extent, Vector2.ZERO, Color(1.0, 1.0, 1.0, fade))

func _draw_protractor() -> void:
	var shift := sin(elapsed * 9.0) * 5.0
	var glow := 0.35 + 0.12 * sin(elapsed * 11.0)
	for layer in range(3, 0, -1):
		var offset := Vector2(-layer * 9.0, shift + layer * 3.0)
		draw_line(offset + Vector2(-extent.x * 0.42, 2), offset + Vector2(extent.x * 0.46, 2), Color(0.29, 0.91, 0.66, glow / float(layer + 1)), 2.0)
	_draw_sprite(Vector2(extent.x, maxf(24.0, extent.y * 1.6)))
	draw_rect(Rect2(Vector2(-2, 9), Vector2(4, 4)), Color("#ffcb59"))

func _draw_ruler() -> void:
	var side := signf(travel_direction.rotated(-global_rotation).y)
	for index in range(3, 0, -1):
		var offset := -side * float(index) * 9.0
		var strength := 0.23 / float(index)
		draw_rect(Rect2(Vector2(-extent.x * 0.5, offset - 2), Vector2(extent.x, 4)), Color(1.0, 0.59, 0.25, strength))
	_draw_sprite(Vector2(extent.x, maxf(extent.y, 17.0)))
	for index in range(8):
		var x := extent.x * (float(index + 1) / 9.0 - 0.5)
		var wave := 3.0 + fposmod(elapsed * 45.0 + index * 3.0, 15.0)
		draw_rect(Rect2(Vector2(x, -side * (9.0 + wave)), Vector2(3, 3)), Color("#ffd590"))

func _draw_impact() -> void:
	var progress := clampf(elapsed / duration, 0.0, 1.0)
	var fade := 1.0 - progress
	var distance := extent.x * (0.25 + progress * 0.75)
	draw_arc(Vector2.ZERO, distance, 0.0, TAU, 16, Color(tint, fade * 0.65), 2.0)
	for index in range(8):
		var bearing := Vector2.from_angle(index * TAU / 8.0)
		var center := bearing * distance
		var size := Vector2.ONE * (2.0 + fade * 3.0)
		draw_rect(Rect2(center - size * 0.5, size), Color(tint, fade))
