class_name FunctionGraph extends Control

## Graph drawing area for mathematical function visualization
## Supports: functions, limits, derivatives, integrals

@export var graph_width: float = 620.0
@export var graph_height: float = 450.0
@export var margin: float = 48.0
@export var grid_color: Color = Color("#d8e2ee")
@export var axis_color: Color = Color("#2c3142")
@export var function_color: Color = Color("#1e5aa8")
@export var highlight_color: Color = Color("#168a53")
@export var point_color: Color = Color("#c93b44")
@export var area_color: Color = Color("#1e5aa8", 0.20)

var function_type: String = ""  # "polynomial", "rational", "sqrt", "composite", "callable", "limit", "derivative", "integral"
var custom_callable: Callable = Callable()
var coefficients: Array[float] = []  # [a, b, c] for ax²+bx+c
var rational_num: Array[float] = []
var rational_den: Array[float] = []
var sqrt_shift: float = 0.0
var sqrt_denom: bool = false
var composite_f: Callable
var composite_g: Callable
var x_eval: float = 0.0
var limit_point: float = 0.0
var limit_at_infinity: bool = false
var derivative_order: int = 1
var integral_lower: float = 0.0
var integral_upper: float = 1.0
var show_area: bool = false
var limit_callable: Callable = Callable()
var domain_exclude: Array[float] = []
var y_range: Vector2 = Vector2(-10, 10)
var x_range: Vector2 = Vector2(-10, 10)
var auto_range: bool = true

func _ready() -> void:
	clip_contents = true
	custom_minimum_size = Vector2(graph_width, graph_height)

func set_polynomial(coeffs: Array[float], eval_x: float = 0.0, _show_eval: bool = true) -> void:
	function_type = "polynomial"
	coefficients = coeffs
	x_eval = eval_x
	domain_exclude = []
	x_range = Vector2(-10, 10)
	auto_range = true
	_update_auto_range()
	queue_redraw()

func set_rational(num_coeffs: Array[float], den_coeffs: Array[float], eval_x: float = 0.0) -> void:
	function_type = "rational"
	rational_num = num_coeffs
	rational_den = den_coeffs
	x_eval = eval_x
	# Find domain exclusions (denominator roots)
	domain_exclude = _find_roots(den_coeffs)
	x_range = Vector2(-10, 10)
	auto_range = true
	_update_auto_range()
	queue_redraw()

func set_sqrt(shift: float, denom: bool, eval_x: float = 0.0) -> void:
	function_type = "sqrt"
	sqrt_shift = shift
	sqrt_denom = denom
	x_eval = eval_x
	domain_exclude = []
	if denom:
		domain_exclude = [shift]
	else:
		domain_exclude = []  # sqrt(x-shift) domain: x >= shift
	x_range = Vector2(-10, 10)
	auto_range = true
	_update_auto_range()
	queue_redraw()

func set_composite(f_func: Callable, g_func: Callable, eval_x: float = 0.0, _f_str: String = "", _g_str: String = "") -> void:
	function_type = "composite"
	custom_callable = Callable()
	composite_f = f_func
	composite_g = g_func
	x_eval = eval_x
	domain_exclude = []
	x_range = Vector2(-10, 10)
	auto_range = true
	_update_auto_range()
	queue_redraw()

func set_callable(fn: Callable, eval_x: float = 0.0, exclusions: Array[float] = []) -> void:
	function_type = "callable"
	custom_callable = fn
	x_eval = eval_x
	domain_exclude = exclusions
	x_range = Vector2(-10, 10)
	auto_range = true
	_update_auto_range()
	queue_redraw()

func set_limit(num_coeffs: Array[float], den_coeffs: Array[float], point: float, at_infinity: bool = false) -> void:
	function_type = "limit"
	limit_callable = Callable()
	rational_num = num_coeffs
	rational_den = den_coeffs
	limit_point = point
	limit_at_infinity = at_infinity
	domain_exclude = _find_roots(den_coeffs)
	x_range = Vector2(-20, 20) if at_infinity else Vector2(-10, 10)
	auto_range = true
	_update_auto_range()
	queue_redraw()

func set_limit_callable(fn: Callable, point: float, exclusions: Array[float] = []) -> void:
	function_type = "limit"
	limit_callable = fn
	limit_point = point
	limit_at_infinity = false
	domain_exclude = exclusions
	x_range = Vector2(-10, 10)
	auto_range = true
	_update_auto_range()
	queue_redraw()

func set_derivative(coeffs: Array[float], order: int = 1, eval_x: float = 0.0) -> void:
	function_type = "derivative"
	custom_callable = Callable()
	coefficients = coeffs
	derivative_order = order
	x_eval = eval_x
	domain_exclude = []
	x_range = Vector2(-10, 10)
	auto_range = true
	_update_auto_range()
	queue_redraw()

func set_derivative_callable(fn: Callable, eval_x: float = 0.0, exclusions: Array[float] = []) -> void:
	function_type = "derivative"
	custom_callable = fn
	coefficients = []
	derivative_order = 1
	x_eval = eval_x
	domain_exclude = exclusions
	x_range = Vector2(-10, 10)
	auto_range = true
	_update_auto_range()
	queue_redraw()

func set_integral(coeffs: Array[float], lower: float, upper: float, show_area_flag: bool = true) -> void:
	function_type = "integral"
	custom_callable = Callable()
	coefficients = coeffs
	integral_lower = lower
	integral_upper = upper
	show_area = show_area_flag
	domain_exclude = []
	x_range = Vector2(-10, 10)
	auto_range = true
	_update_auto_range()
	queue_redraw()

func set_integral_callable(fn: Callable, lower: float, upper: float, show_area_flag: bool = true) -> void:
	function_type = "integral"
	custom_callable = fn
	coefficients = []
	integral_lower = lower
	integral_upper = upper
	show_area = show_area_flag
	domain_exclude = []
	x_range = Vector2(-10, 10)
	auto_range = true
	_update_auto_range()
	queue_redraw()

func _update_auto_range() -> void:
	if not auto_range:
		return
	# Sample function to find reasonable y-range
	var samples: Array[float] = []
	for i in range(101):
		var x := x_range.x + (x_range.y - x_range.x) * i / 100.0
		var y := _evaluate(x)
		if not is_nan(y) and not is_inf(y):
			samples.append(y)
	if samples.is_empty():
		y_range = Vector2(-10, 10)
		return
	var min_y: float = samples.min()
	var max_y: float = samples.max()
	var padding := maxf(2.0, (max_y - min_y) * 0.15)
	y_range = Vector2(min_y - padding, max_y + padding)
	# Ensure 0 is visible if close
	if y_range.x > -1.0: y_range.x = -1.0
	if y_range.y < 1.0: y_range.y = 1.0

func _evaluate(x: float) -> float:
	if _is_excluded(x):
		return NAN
	match function_type:
		"polynomial":
			return _eval_poly(coefficients, x)
		"rational":
			var den := _eval_poly(rational_den, x)
			if abs(den) < 0.0001:
				return NAN
			return _eval_poly(rational_num, x) / den
		"sqrt":
			var arg := x - sqrt_shift
			if sqrt_denom:
				if arg <= 0.0: return NAN
				return 1.0 / sqrt(arg)
			else:
				if arg < 0.0: return NAN
				return sqrt(arg)
		"composite":
			if composite_g and composite_f:
				return composite_f.call(composite_g.call(x))
			return NAN
		"callable":
			if custom_callable.is_valid():
				return float(custom_callable.call(x))
			return NAN
		"limit":
			if limit_callable.is_valid():
				return float(limit_callable.call(x))
			var den := _eval_poly(rational_den, x)
			if abs(den) < 0.0001:
				return NAN
			return _eval_poly(rational_num, x) / den
		"derivative":
			if custom_callable.is_valid():
				return float(custom_callable.call(x))
			return _eval_derivative(coefficients, x, derivative_order)
		"integral":
			if custom_callable.is_valid():
				return float(custom_callable.call(x))
			return _eval_poly(coefficients, x)
	return NAN

func _eval_poly(coeffs: Array[float], x: float) -> float:
	var result: float = 0.0
	for i in range(coeffs.size()):
		var deg := coeffs.size() - 1 - i
		result += coeffs[i] * pow(x, deg)
	return result

func _eval_derivative(coeffs: Array[float], x: float, order: int) -> float:
	# Compute derivative coefficients
	var deriv_coeffs := coeffs.duplicate()
	for o in range(order):
		var new_coeffs: Array[float] = []
		for i in range(deriv_coeffs.size()):
			var deg := deriv_coeffs.size() - 1 - i
			if deg > 0:
				new_coeffs.append(deriv_coeffs[i] * deg)
		deriv_coeffs = new_coeffs
		if deriv_coeffs.is_empty():
			return 0.0
	return _eval_poly(deriv_coeffs, x)

func _find_roots(coeffs: Array[float]) -> Array[float]:
	var roots: Array[float] = []
	if coeffs.size() == 2:  # linear: ax + b = 0
		if coeffs[0] != 0:
			roots.append(-coeffs[1] / coeffs[0])
	elif coeffs.size() == 3:  # quadratic: ax² + bx + c = 0
		var a := coeffs[0]
		var b := coeffs[1]
		var c := coeffs[2]
		if a != 0:
			var disc := b*b - 4*a*c
			if disc >= 0:
				roots.append((-b + sqrt(disc)) / (2*a))
				roots.append((-b - sqrt(disc)) / (2*a))
	return roots

func _is_excluded(x: float) -> bool:
	for ex in domain_exclude:
		if abs(x - ex) < 0.01:
			return true
	return false

func _graph_font() -> Font:
	if not Engine.is_editor_hint() and has_node("/root/Icons"):
		var icons_node := get_node("/root/Icons")
		if "ui_font" in icons_node and icons_node.ui_font != null:
			return icons_node.ui_font
	var f := get_theme_font("font")
	return f if f != null else ThemeDB.fallback_font

func _draw() -> void:
	var rect_size := size
	if rect_size.x <= 0.0 or rect_size.y <= 0.0:
		rect_size = custom_minimum_size
	var rect := Rect2(Vector2.ZERO, rect_size)
	var plot_rect := Rect2(margin, margin, rect.size.x - 2*margin, rect.size.y - 2*margin)

	# Background (graph paper)
	draw_rect(rect, Color("#f7f2e6"))

	# Grid lines
	var grid_step_x := _nice_grid_step((x_range.y - x_range.x) / 8.0)
	var grid_step_y := _nice_grid_step((y_range.y - y_range.x) / 6.0)

	# Vertical grid lines
	var x_start: float = ceilf(x_range.x / grid_step_x) * grid_step_x
	var x: float = x_start
	while x <= x_range.y + grid_step_x:
		var px := _world_to_screen_x(x, plot_rect)
		if px >= plot_rect.position.x and px <= plot_rect.position.x + plot_rect.size.x:
			draw_line(Vector2(px, plot_rect.position.y), Vector2(px, plot_rect.position.y + plot_rect.size.y), grid_color, 1.0)
		x += grid_step_x

	# Horizontal grid lines
	var y_start: float = ceilf(y_range.x / grid_step_y) * grid_step_y
	var y: float = y_start
	while y <= y_range.y + grid_step_y:
		var py := _world_to_screen_y(y, plot_rect)
		if py >= plot_rect.position.y and py <= plot_rect.position.y + plot_rect.size.y:
			draw_line(Vector2(plot_rect.position.x, py), Vector2(plot_rect.position.x + plot_rect.size.x, py), grid_color, 1.0)
		y += grid_step_y

	# Axes
	var zero_x := _world_to_screen_x(0.0, plot_rect)
	var zero_y := _world_to_screen_y(0.0, plot_rect)

	var gfont := _graph_font()
	# Y-axis with arrowhead + "y"
	if zero_x >= plot_rect.position.x and zero_x <= plot_rect.position.x + plot_rect.size.x:
		var top_pt := Vector2(roundf(zero_x), plot_rect.position.y)
		draw_line(top_pt, Vector2(roundf(zero_x), plot_rect.position.y + plot_rect.size.y), axis_color, 2.0)
		draw_polyline(PackedVector2Array([top_pt + Vector2(-5, 8), top_pt, top_pt + Vector2(5, 8)]), axis_color, 2.0, true)
		draw_string(gfont, top_pt + Vector2(8, 14), "y", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, axis_color)

	# X-axis with arrowhead + "x"
	if zero_y >= plot_rect.position.y and zero_y <= plot_rect.position.y + plot_rect.size.y:
		var right_pt := Vector2(plot_rect.position.x + plot_rect.size.x, roundf(zero_y))
		draw_line(Vector2(plot_rect.position.x, roundf(zero_y)), right_pt, axis_color, 2.0)
		draw_polyline(PackedVector2Array([right_pt + Vector2(-8, -5), right_pt, right_pt + Vector2(-8, 5)]), axis_color, 2.0, true)
		draw_string(gfont, right_pt + Vector2(-14, -10), "x", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, axis_color)

	# Axis labels
	var font_size := 13
	# X-axis labels
	x = x_start
	while x <= x_range.y + grid_step_x:
		var px := _world_to_screen_x(x, plot_rect)
		if px >= plot_rect.position.x and px <= plot_rect.position.x + plot_rect.size.x and abs(x) > 0.001:
			var label := _format_number(x)
			draw_string(gfont, Vector2(roundf(px - 10), roundf(plot_rect.position.y + plot_rect.size.y + 20)), label, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, axis_color)
		x += grid_step_x

	# Y-axis labels
	y = y_start
	while y <= y_range.y + grid_step_y:
		var py := _world_to_screen_y(y, plot_rect)
		if py >= plot_rect.position.y and py <= plot_rect.position.y + plot_rect.size.y and abs(y) > 0.001:
			var label := _format_number(y)
			draw_string(gfont, Vector2(4.0, roundf(py + 4)), label, HORIZONTAL_ALIGNMENT_RIGHT, margin - 8.0, font_size, axis_color)
		y += grid_step_y

	# Origin label
	draw_string(gfont, Vector2(roundf(zero_x + 5), roundf(zero_y + 18)), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, axis_color)

	# Function curve
	_draw_function(plot_rect)

	# Highlight evaluation point / limit point / integral area
	_draw_highlights(plot_rect)

	# Domain exclusion markers (vertical asymptotes) — sem rótulo numérico:
	# o gráfico não deve entregar a resposta de domínio.
	for ex in domain_exclude:
		var px := _world_to_screen_x(ex, plot_rect)
		if _in_plot_x(px, plot_rect):
			draw_line(Vector2(px, plot_rect.position.y), Vector2(px, plot_rect.position.y + plot_rect.size.y), Color("#ea4e58", 0.35), 1.0, true)

func _draw_function(plot_rect: Rect2) -> void:
	var points: Array[Vector2] = []
	var steps := 400
	var y_min := plot_rect.position.y
	var y_max := plot_rect.position.y + plot_rect.size.y
	var prev_pt := Vector2(NAN, NAN)

	for i in range(steps + 1):
		var x := x_range.x + (x_range.y - x_range.x) * i / steps
		var y := _evaluate(x)

		if is_nan(y) or is_inf(y) or abs(y) >= 1e6:
			if points.size() > 1:
				draw_polyline(points, function_color, 2.5)
			points = []
			prev_pt = Vector2(NAN, NAN)
			continue

		var pt := Vector2(_world_to_screen_x(x, plot_rect), _world_to_screen_y(y, plot_rect))
		if is_nan(prev_pt.x):
			if pt.y >= y_min and pt.y <= y_max:
				points.append(pt)
			prev_pt = pt
			continue

		# Break across asymptote jumps
		if absf(pt.y - prev_pt.y) > plot_rect.size.y * 0.85 and (pt.y < y_min or pt.y > y_max or prev_pt.y < y_min or prev_pt.y > y_max):
			if points.size() > 1:
				draw_polyline(points, function_color, 2.5)
			points = []
			if pt.y >= y_min and pt.y <= y_max:
				points.append(pt)
			prev_pt = pt
			continue

		var clipped := _clip_segment_to_y(prev_pt, pt, y_min, y_max)
		if clipped.is_empty():
			if points.size() > 1:
				draw_polyline(points, function_color, 2.5)
			points = []
		else:
			if points.is_empty():
				points.append(clipped[0])
			points.append(clipped[1])
			if pt.y < y_min or pt.y > y_max:
				if points.size() > 1:
					draw_polyline(points, function_color, 2.5)
				points = []
		prev_pt = pt

	if points.size() > 1:
		draw_polyline(points, function_color, 2.5)

static func _clip_segment_to_y(p1: Vector2, p2: Vector2, y_min: float, y_max: float) -> Array[Vector2]:
	var dy := p2.y - p1.y
	var t0 := 0.0
	var t1 := 1.0
	if absf(dy) < 0.00001:
		if p1.y < y_min or p1.y > y_max:
			return []
		return [p1, p2]
	var t_low := (y_min - p1.y) / dy
	var t_high := (y_max - p1.y) / dy
	if dy > 0.0:
		t0 = maxf(t0, t_low)
		t1 = minf(t1, t_high)
	else:
		t0 = maxf(t0, t_high)
		t1 = minf(t1, t_low)
	if t0 > t1:
		return []
	return [p1.lerp(p2, t0), p1.lerp(p2, t1)]

func _draw_highlights(plot_rect: Rect2) -> void:
	match function_type:
		"polynomial", "rational", "sqrt", "composite", "callable":
			# Marca só a posição de x. Sem ponto em f(x), sem linhas-guia e sem
			# rótulo de coordenadas: o gráfico apoia a leitura, não entrega a
			# resposta do desafio.
			if x_eval != 0.0 or function_type == "polynomial":
				_draw_vertical_marker(plot_rect, x_eval)

		"limit":
			if limit_at_infinity:
				draw_string(get_theme_font("font"), Vector2(plot_rect.position.x + plot_rect.size.x - 10, plot_rect.position.y + 20), "x → ∞", HORIZONTAL_ALIGNMENT_RIGHT, -1, 14, highlight_color)
			else:
				_draw_vertical_marker(plot_rect, limit_point)
				var px := _world_to_screen_x(limit_point, plot_rect)
				if _in_plot_x(px, plot_rect):
					draw_string(_graph_font(), Vector2(roundf(px + 6), roundf(plot_rect.position.y + 18)), "x → %s" % _format_number(limit_point), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, point_color)

		"derivative":
			# Apenas o ponto sobre a curva em x. Sem reta tangente (a inclinação
			# é a resposta) e sem rótulo f'(x).
			if not coefficients.is_empty() or custom_callable.is_valid():
				var px := _world_to_screen_x(x_eval, plot_rect)
				if _in_plot_x(px, plot_rect):
					var y_func := float(custom_callable.call(x_eval)) if custom_callable.is_valid() else _eval_poly(coefficients, x_eval)
					if not is_nan(y_func) and not is_inf(y_func):
						_draw_vertical_marker(plot_rect, x_eval)
						var py := _world_to_screen_y(y_func, plot_rect)
						if py >= plot_rect.position.y and py <= plot_rect.position.y + plot_rect.size.y:
							draw_circle(Vector2(px, py), 5.0, point_color)
							draw_circle(Vector2(px, py), 3.0, highlight_color)

		"integral":
			if show_area:
				_draw_integral_area(plot_rect)

func _in_plot_x(px: float, plot_rect: Rect2) -> bool:
	return px >= plot_rect.position.x and px <= plot_rect.position.x + plot_rect.size.x

func _draw_vertical_marker(plot_rect: Rect2, x: float) -> void:
	var px := _world_to_screen_x(x, plot_rect)
	if not _in_plot_x(px, plot_rect):
		return
	draw_line(Vector2(px, plot_rect.position.y), Vector2(px, plot_rect.position.y + plot_rect.size.y), Color(highlight_color, 0.35), 1.0, true)

func _draw_integral_area(plot_rect: Rect2) -> void:
	var points: Array[Vector2] = []
	var steps := 100

	# Bottom edge
	var x_start := integral_lower
	var x_end := integral_upper
	if x_start > x_end:
		var tmp := x_start
		x_start = x_end
		x_end = tmp

	# Left vertical
	var y_min := plot_rect.position.y
	var y_max := plot_rect.position.y + plot_rect.size.y
	var y_bottom := clampf(_world_to_screen_y(0.0, plot_rect), y_min, y_max)
	var x_left := clampf(_world_to_screen_x(x_start, plot_rect), plot_rect.position.x, plot_rect.position.x + plot_rect.size.x)
	var x_right := clampf(_world_to_screen_x(x_end, plot_rect), plot_rect.position.x, plot_rect.position.x + plot_rect.size.x)

	points.append(Vector2(x_left, y_bottom))

	# Top curve
	for i in range(steps + 1):
		var x := x_start + (x_end - x_start) * i / steps
		var y := _evaluate(x)
		if not is_nan(y) and not is_inf(y):
			var px := clampf(_world_to_screen_x(x, plot_rect), plot_rect.position.x, plot_rect.position.x + plot_rect.size.x)
			var py := clampf(_world_to_screen_y(y, plot_rect), y_min, y_max)
			points.append(Vector2(px, py))

	# Right vertical
	points.append(Vector2(x_right, y_bottom))

	if points.size() > 2:
		draw_polygon(points, [area_color])
		# Border
		draw_polyline(points, Color("#ffcb59", 0.6), 1.5)

	# Integral bounds labels
	draw_string(get_theme_font("font"), Vector2(x_left - 2, y_bottom + 18), _format_number(x_start), HORIZONTAL_ALIGNMENT_CENTER, -1, 11, axis_color)
	draw_string(get_theme_font("font"), Vector2(x_right - 2, y_bottom + 18), _format_number(x_end), HORIZONTAL_ALIGNMENT_CENTER, -1, 11, axis_color)

func _world_to_screen_x(x: float, plot_rect: Rect2) -> float:
	return plot_rect.position.x + (x - x_range.x) / (x_range.y - x_range.x) * plot_rect.size.x

func _world_to_screen_y(y: float, plot_rect: Rect2) -> float:
	return plot_rect.position.y + plot_rect.size.y - (y - y_range.x) / (y_range.y - y_range.x) * plot_rect.size.y

func _nice_grid_step(raw_step: float) -> float:
	var magnitude: float = pow(10.0, floorf(log(raw_step) / log(10.0)))
	var normalized: float = raw_step / magnitude
	if normalized < 1.5: return 1 * magnitude
	if normalized < 3: return 2 * magnitude
	if normalized < 7: return 5 * magnitude
	return 10 * magnitude

func _format_number(val: float) -> String:
	if abs(val) < 0.001: return "0"
	if abs(val - round(val)) < 0.01:
		return str(int(round(val)))
	return "%.1f" % val