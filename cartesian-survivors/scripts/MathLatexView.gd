class_name MathLatexView
extends Control

## Renderizador visual de LaTeX em CanvasItem: desenha frações empilhadas,
## raízes com barra superior, expoentes/índices reais, limites e integrais.

var _lines: Array = []
var font_size: int = 28
var text_color: Color = Color("#f4f6fb")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false

func set_latex(source: String, size_px: int = 28, color: Color = Color("#f4f6fb")) -> void:
	font_size = size_px
	text_color = color
	_lines.clear()
	var raw_lines := source.split("\\\\")
	for raw_line in raw_lines:
		_lines.append(_parse_seq(raw_line.strip_edges(), 0, "")["nodes"])
	_update_min_size()
	queue_redraw()

func _update_min_size() -> void:
	var font := _font()
	var total_h: float = 0.0
	var max_w: float = 0.0
	for i in range(_lines.size()):
		var m := _measure_seq(_lines[i], font, font_size)
		total_h += float(m["ascent"]) + float(m["descent"])
		if i > 0:
			total_h += float(font_size) * 0.45
		max_w = maxf(max_w, float(m["w"]))
	custom_minimum_size = Vector2(max_w + 16.0, maxf(float(font_size) * 2.0, total_h + 16.0))

func _font() -> Font:
	if Engine.is_editor_hint() == false and has_node("/root/Icons"):
		var icons_node := get_node("/root/Icons")
		if "ui_font" in icons_node and icons_node.ui_font != null:
			return icons_node.ui_font
	var f := get_theme_font("font")
	return f if f != null else ThemeDB.fallback_font

func _draw() -> void:
	if _lines.is_empty():
		return
	var font := _font()
	var draw_sz := font_size
	var avail_w := maxf(80.0, size.x - 8.0)
	while draw_sz > 14:
		var widest := 0.0
		for line in _lines:
			widest = maxf(widest, float(_measure_seq(line, font, draw_sz)["w"]))
		if widest <= avail_w:
			break
		draw_sz -= 2

	var line_metrics: Array[Dictionary] = []
	var total_h: float = 0.0
	var line_gap: float = float(draw_sz) * 0.45
	for i in range(_lines.size()):
		var m := _measure_seq(_lines[i], font, draw_sz)
		line_metrics.append(m)
		total_h += float(m["ascent"]) + float(m["descent"])
		if i > 0:
			total_h += line_gap

	var y_cursor: float = maxf(4.0, (size.y - total_h) * 0.5)
	for i in range(_lines.size()):
		var m: Dictionary = line_metrics[i]
		var w: float = float(m["w"])
		var ascent: float = float(m["ascent"])
		var descent: float = float(m["descent"])
		var x_start: float = roundf(maxf(4.0, (size.x - w) * 0.5))
		var baseline_y: float = roundf(y_cursor + ascent)
		_draw_seq(_lines[i], x_start, baseline_y, font, draw_sz)
		y_cursor += ascent + descent + line_gap

# --- Parser ---

static func _parse_seq(s: String, start: int, stop_char: String) -> Dictionary:
	var nodes: Array = []
	var i := start
	var buf := ""
	while i < s.length():
		var ch := s[i]
		if stop_char != "" and ch == stop_char:
			if buf != "":
				nodes.append({"type": "text", "text": buf})
			return {"nodes": nodes, "next": i + 1}
		if ch == "\\":
			if buf != "":
				nodes.append({"type": "text", "text": buf})
				buf = ""
			var cmd := _read_command(s, i)
			var cmd_name: String = cmd["name"]
			i = int(cmd["next"])
			match cmd_name:
				"frac":
					var num_arg := _read_group(s, i)
					var den_arg := _read_group(s, int(num_arg["next"]))
					i = int(den_arg["next"])
					nodes.append({
						"type": "frac",
						"num": _parse_seq(String(num_arg["text"]), 0, "")["nodes"],
						"den": _parse_seq(String(den_arg["text"]), 0, "")["nodes"],
					})
				"sqrt":
					var body_arg := _read_group(s, i)
					i = int(body_arg["next"])
					nodes.append({
						"type": "sqrt",
						"body": _parse_seq(String(body_arg["text"]), 0, "")["nodes"],
					})
				"lim":
					var sub_nodes: Array = []
					i = _skip_spaces(s, i)
					if i < s.length() and s[i] == "_":
						var sub_arg := _read_group(s, i + 1)
						i = int(sub_arg["next"])
						sub_nodes = _parse_seq(String(sub_arg["text"]), 0, "")["nodes"]
					nodes.append({"type": "lim", "sub": sub_nodes})
				"int":
					var sub_nodes: Array = []
					var sup_nodes: Array = []
					for _pass in range(2):
						i = _skip_spaces(s, i)
						if i < s.length() and s[i] == "_":
							var sub_arg := _read_group(s, i + 1)
							i = int(sub_arg["next"])
							sub_nodes = _parse_seq(String(sub_arg["text"]), 0, "")["nodes"]
						elif i < s.length() and s[i] == "^":
							var sup_arg := _read_group(s, i + 1)
							i = int(sup_arg["next"])
							sup_nodes = _parse_seq(String(sup_arg["text"]), 0, "")["nodes"]
					nodes.append({"type": "int", "sub": sub_nodes, "sup": sup_nodes})
				"mathbb":
					var arg := _read_group(s, i)
					i = int(arg["next"])
					var letter := String(arg["text"]).strip_edges()
					nodes.append({"type": "text", "text": "ℝ" if letter == "R" else letter})
				"text", "mathrm", "operatorname", "mathit", "mathbf":
					var arg := _read_group(s, i)
					i = int(arg["next"])
					nodes.append({"type": "text", "text": String(arg["text"])})
				"left", "right":
					pass
				"sin", "cos", "tan", "ln", "log", "det":
					nodes.append({"type": "text", "text": cmd_name})
				"lambda":
					nodes.append({"type": "text", "text": "λ"})
				"to", "rightarrow":
					nodes.append({"type": "text", "text": "→"})
				"infty":
					nodes.append({"type": "text", "text": "∞"})
				"pi":
					nodes.append({"type": "text", "text": "π"})
				"cdot":
					nodes.append({"type": "text", "text": "·"})
				"times":
					nodes.append({"type": "text", "text": "×"})
				"setminus":
					nodes.append({"type": "text", "text": "\\"})
				"ldots", "dots":
					nodes.append({"type": "text", "text": "…"})
				"quad":
					nodes.append({"type": "text", "text": "   "})
				",", ";", ":":
					nodes.append({"type": "text", "text": " "})
				"{", "}":
					nodes.append({"type": "text", "text": cmd_name})
				_:
					nodes.append({"type": "text", "text": cmd_name})
			continue
		if ch == "^" or ch == "_":
			if buf != "":
				nodes.append({"type": "text", "text": buf})
				buf = ""
			var is_sup := (ch == "^")
			var script_arg := _read_group(s, i + 1)
			i = int(script_arg["next"])
			var script_nodes: Array = _parse_seq(String(script_arg["text"]), 0, "")["nodes"]
			var base: Dictionary = nodes.pop_back() if not nodes.is_empty() else {"type": "text", "text": ""}
			if base.get("type") == "script":
				if is_sup:
					base["sup"] = script_nodes
				else:
					base["sub"] = script_nodes
				nodes.append(base)
			else:
				nodes.append({
					"type": "script",
					"base": [base],
					"sup": script_nodes if is_sup else [],
					"sub": [] if is_sup else script_nodes,
				})
			continue
		if ch == "{" or ch == "}":
			i += 1
			continue
		buf += ch
		i += 1
	if buf != "":
		nodes.append({"type": "text", "text": buf})
	return {"nodes": nodes, "next": i}

static func _skip_spaces(s: String, i: int) -> int:
	while i < s.length() and s[i] == " ":
		i += 1
	return i

static func _read_command(s: String, slash_pos: int) -> Dictionary:
	var i := slash_pos + 1
	if i >= s.length():
		return {"name": "", "next": i}
	if not _is_letter(s[i]):
		return {"name": s[i], "next": i + 1}
	var start := i
	while i < s.length() and _is_letter(s[i]):
		i += 1
	return {"name": s.substr(start, i - start), "next": i}

static func _read_group(s: String, start: int) -> Dictionary:
	var i := _skip_spaces(s, start)
	if i >= s.length():
		return {"text": "", "next": i}
	if s[i] != "{":
		return {"text": s[i], "next": i + 1}
	var depth := 0
	var content_start := i + 1
	while i < s.length():
		if s[i] == "{":
			depth += 1
		elif s[i] == "}":
			depth -= 1
			if depth == 0:
				return {"text": s.substr(content_start, i - content_start), "next": i + 1}
		i += 1
	return {"text": s.substr(content_start), "next": s.length()}

static func _is_letter(ch: String) -> bool:
	var c := ch.unicode_at(0)
	return (c >= 65 and c <= 90) or (c >= 97 and c <= 122)

# --- Layout & Drawing ---

func _measure_seq(nodes: Array, font: Font, sz: int) -> Dictionary:
	var w: float = 0.0
	var ascent: float = font.get_ascent(sz)
	var descent: float = font.get_descent(sz)
	for node in nodes:
		var m := _measure_node(node, font, sz)
		w += float(m["w"])
		ascent = maxf(ascent, float(m["ascent"]))
		descent = maxf(descent, float(m["descent"]))
	return {"w": w, "ascent": ascent, "descent": descent}

func _measure_node(node: Dictionary, font: Font, sz: int) -> Dictionary:
	var t: String = node.get("type", "text")
	match t:
		"text":
			var txt: String = node.get("text", "")
			var s := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz)
			return {"w": s.x, "ascent": font.get_ascent(sz), "descent": font.get_descent(sz)}
		"frac":
			var sub_sz := maxi(12, int(round(float(sz) * 0.78)))
			var nm := _measure_seq(node["num"], font, sub_sz)
			var dm := _measure_seq(node["den"], font, sub_sz)
			var w := maxf(float(nm["w"]), float(dm["w"])) + 12.0
			var mid_shift := float(sz) * 0.30
			var num_h := float(nm["ascent"]) + float(nm["descent"])
			var den_h := float(dm["ascent"]) + float(dm["descent"])
			return {
				"w": w,
				"ascent": maxf(font.get_ascent(sz), mid_shift + num_h + 5.0),
				"descent": maxf(font.get_descent(sz), den_h + 5.0 - mid_shift),
			}
		"sqrt":
			var bm := _measure_seq(node["body"], font, sz)
			var rad_w := float(sz) * 0.65
			return {
				"w": rad_w + float(bm["w"]) + 8.0,
				"ascent": float(bm["ascent"]) + 6.0,
				"descent": float(bm["descent"]),
			}
		"script":
			var bm := _measure_seq(node["base"], font, sz)
			var sup_sz := maxi(11, int(round(float(sz) * 0.62)))
			var sup_m := _measure_seq(node["sup"], font, sup_sz) if not node["sup"].is_empty() else {"w": 0.0, "ascent": 0.0, "descent": 0.0}
			var sub_m := _measure_seq(node["sub"], font, sup_sz) if not node["sub"].is_empty() else {"w": 0.0, "ascent": 0.0, "descent": 0.0}
			var extra_w := maxf(float(sup_m["w"]), float(sub_m["w"]))
			var sup_rise := float(sz) * 0.42
			var sub_drop := float(sz) * 0.24
			return {
				"w": float(bm["w"]) + extra_w,
				"ascent": maxf(float(bm["ascent"]), sup_rise + float(sup_m["ascent"])) if not node["sup"].is_empty() else float(bm["ascent"]),
				"descent": maxf(float(bm["descent"]), sub_drop + float(sub_m["descent"])) if not node["sub"].is_empty() else float(bm["descent"]),
			}
		"lim":
			var lim_s := font.get_string_size("lim", HORIZONTAL_ALIGNMENT_LEFT, -1, sz)
			var sub_sz := maxi(11, int(round(float(sz) * 0.58)))
			var sm := _measure_seq(node["sub"], font, sub_sz) if not node["sub"].is_empty() else {"w": 0.0, "ascent": 0.0, "descent": 0.0}
			var sub_h := float(sm["ascent"]) + float(sm["descent"]) + 2.0 if not node["sub"].is_empty() else 0.0
			return {
				"w": maxf(lim_s.x, float(sm["w"])) + 8.0,
				"ascent": font.get_ascent(sz),
				"descent": font.get_descent(sz) + sub_h,
			}
		"int":
			var int_sz := int(round(float(sz) * 1.45))
			var int_s := font.get_string_size("∫", HORIZONTAL_ALIGNMENT_LEFT, -1, int_sz)
			var sub_sz := maxi(11, int(round(float(sz) * 0.58)))
			var sup_m := _measure_seq(node["sup"], font, sub_sz) if not node["sup"].is_empty() else {"w": 0.0, "ascent": 0.0, "descent": 0.0}
			var sub_m := _measure_seq(node["sub"], font, sub_sz) if not node["sub"].is_empty() else {"w": 0.0, "ascent": 0.0, "descent": 0.0}
			var w := int_s.x + maxf(float(sup_m["w"]), float(sub_m["w"])) + 6.0
			var sup_h := float(sup_m["ascent"]) + float(sup_m["descent"]) if not node["sup"].is_empty() else 0.0
			var sub_h := float(sub_m["ascent"]) + float(sub_m["descent"]) if not node["sub"].is_empty() else 0.0
			return {
				"w": w,
				"ascent": maxf(font.get_ascent(int_sz) * 0.8, font.get_ascent(sz) * 0.7 + sup_h),
				"descent": maxf(font.get_descent(int_sz) * 0.8, font.get_descent(sz) * 0.7 + sub_h),
			}
	return {"w": 0.0, "ascent": font.get_ascent(sz), "descent": font.get_descent(sz)}

func _draw_seq(nodes: Array, x: float, baseline_y: float, font: Font, sz: int) -> void:
	var cursor_x := x
	for node in nodes:
		var m := _measure_node(node, font, sz)
		_draw_node(node, cursor_x, baseline_y, font, sz, m)
		cursor_x += float(m["w"])

func _draw_node(node: Dictionary, x: float, baseline_y: float, font: Font, sz: int, m: Dictionary) -> void:
	var t: String = node.get("type", "text")
	match t:
		"text":
			draw_string(font, Vector2(roundf(x), roundf(baseline_y)), node.get("text", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, sz, text_color)
		"frac":
			var sub_sz := maxi(12, int(round(float(sz) * 0.78)))
			var nm := _measure_seq(node["num"], font, sub_sz)
			var dm := _measure_seq(node["den"], font, sub_sz)
			var w: float = float(m["w"])
			var bar_y: float = baseline_y - float(sz) * 0.30
			draw_line(Vector2(x + 3.0, bar_y), Vector2(x + w - 3.0, bar_y), text_color, 2.0, true)
			var num_x := x + (w - float(nm["w"])) * 0.5
			var num_baseline := bar_y - 4.0 - float(nm["descent"])
			_draw_seq(node["num"], num_x, num_baseline, font, sub_sz)
			var den_x := x + (w - float(dm["w"])) * 0.5
			var den_baseline := bar_y + 4.0 + float(dm["ascent"])
			_draw_seq(node["den"], den_x, den_baseline, font, sub_sz)
		"sqrt":
			var bm := _measure_seq(node["body"], font, sz)
			var rad_w := float(sz) * 0.65
			var top_y := baseline_y - float(bm["ascent"]) - 3.0
			var bot_y := baseline_y + float(bm["descent"]) * 0.45
			var mid_y := (top_y + bot_y) * 0.55
			var rx := x + 2.0
			var pts := PackedVector2Array([
				Vector2(rx, mid_y),
				Vector2(rx + rad_w * 0.30, bot_y),
				Vector2(rx + rad_w * 0.75, top_y),
				Vector2(x + float(m["w"]) - 2.0, top_y),
			])
			draw_polyline(pts, text_color, 2.0, true)
			_draw_seq(node["body"], x + rad_w + 2.0, baseline_y, font, sz)
		"script":
			var bm := _measure_seq(node["base"], font, sz)
			_draw_seq(node["base"], x, baseline_y, font, sz)
			var sup_sz := maxi(11, int(round(float(sz) * 0.62)))
			var sx := x + float(bm["w"])
			if not node["sup"].is_empty():
				_draw_seq(node["sup"], sx, baseline_y - float(sz) * 0.42, font, sup_sz)
			if not node["sub"].is_empty():
				_draw_seq(node["sub"], sx, baseline_y + float(sz) * 0.24, font, sup_sz)
		"lim":
			var lim_s := font.get_string_size("lim", HORIZONTAL_ALIGNMENT_LEFT, -1, sz)
			var w: float = float(m["w"])
			draw_string(font, Vector2(x + (w - lim_s.x) * 0.5, baseline_y), "lim", HORIZONTAL_ALIGNMENT_LEFT, -1, sz, text_color)
			if not node["sub"].is_empty():
				var sub_sz := maxi(11, int(round(float(sz) * 0.58)))
				var sm := _measure_seq(node["sub"], font, sub_sz)
				var sub_x := x + (w - float(sm["w"])) * 0.5
				var sub_y := baseline_y + font.get_descent(sz) + float(sm["ascent"]) + 1.0
				_draw_seq(node["sub"], sub_x, sub_y, font, sub_sz)
		"int":
			var int_sz := int(round(float(sz) * 1.45))
			var int_s := font.get_string_size("∫", HORIZONTAL_ALIGNMENT_LEFT, -1, int_sz)
			var int_y := baseline_y + float(sz) * 0.14
			draw_string(font, Vector2(x + 2.0, int_y), "∫", HORIZONTAL_ALIGNMENT_LEFT, -1, int_sz, text_color)
			var sub_sz := maxi(11, int(round(float(sz) * 0.58)))
			var sx := x + int_s.x + 2.0
			if not node["sup"].is_empty():
				var sup_m := _measure_seq(node["sup"], font, sub_sz)
				_draw_seq(node["sup"], sx, baseline_y - float(sz) * 0.55 - float(sup_m["descent"]) * 0.2, font, sub_sz)
			if not node["sub"].is_empty():
				var sub_m := _measure_seq(node["sub"], font, sub_sz)
				_draw_seq(node["sub"], sx, baseline_y + float(sz) * 0.35 + float(sub_m["ascent"]) * 0.5, font, sub_sz)
