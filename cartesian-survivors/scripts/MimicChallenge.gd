extends ColorRect

const MATH_LATEX = preload("res://scripts/MathLatex.gd")
const MATH_LATEX_VIEW = preload("res://scripts/MathLatexView.gd")

var coefficients: Array[int] = []
var solutions: Array = []
var answered := false
var was_correct := false
var error_count := 0
var equation: RichTextLabel
var equation_view: Control
var answer: LineEdit
var feedback: Label
var action_button: Button
var manager: WeaponManager
var target: Sprite2D
var title: Label
var instructions: Label
var icon: TextureRect
var station_reward: Callable
var graph: FunctionGraph
var _paused_before_open := false
var _demo_quarter: int = -1
var _demo_problem_id: int = -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Icons.ui_theme
	color = Color(0.07, 0.06, 0.13, 0.88)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Keep the challenge over the minimap and all other HUD elements.
	z_index = 110

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1180.0, 680.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#27243a")
	style.border_color = Color("#ffcb59")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var main_hbox := HBoxContainer.new()
	main_hbox.add_theme_constant_override("separation", 24)
	panel.add_child(main_hbox)

	# Left side: Problem info
	var left_vbox := VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 10)
	left_vbox.custom_minimum_size.x = 500.0
	main_hbox.add_child(left_vbox)

	icon = TextureRect.new()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(48, 48)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	left_vbox.add_child(icon)
	title = _label("", 26)
	left_vbox.add_child(title)
	instructions = _label("", 18)
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_vbox.add_child(instructions)
	equation = RichTextLabel.new()
	equation.bbcode_enabled = true
	equation.fit_content = true
	equation.scroll_active = false
	equation.custom_minimum_size.y = 56.0
	equation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	equation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	equation.add_theme_font_size_override("normal_font_size", 28)
	equation.add_theme_font_size_override("bold_font_size", 28)
	equation.add_theme_font_size_override("italics_font_size", 28)
	equation.add_theme_font_size_override("mono_font_size", 28)
	equation.add_theme_color_override("default_color", Color("#f4f6fb"))
	equation.visible = false
	left_vbox.add_child(equation)
	var paper_panel := PanelContainer.new()
	var paper_style := StyleBoxFlat.new()
	paper_style.bg_color = Color("#f7f2e6")
	paper_style.border_color = Color("#c8bfa8")
	paper_style.set_border_width_all(2)
	paper_style.set_corner_radius_all(8)
	paper_style.content_margin_left = 16
	paper_style.content_margin_right = 16
	paper_style.content_margin_top = 12
	paper_style.content_margin_bottom = 12
	paper_panel.add_theme_stylebox_override("panel", paper_style)
	left_vbox.add_child(paper_panel)

	equation_view = MATH_LATEX_VIEW.new()
	equation_view.custom_minimum_size.y = 110.0
	paper_panel.add_child(equation_view)
	answer = LineEdit.new()
	answer.custom_minimum_size.y = 46.0
	answer.placeholder_text = "Resposta"
	answer.alignment = HORIZONTAL_ALIGNMENT_CENTER
	answer.add_theme_font_size_override("font_size", 22)
	answer.max_length = 24
	answer.text_submitted.connect(_submit)
	left_vbox.add_child(answer)
	_create_math_keypad(left_vbox)
	feedback = _label("", 17)
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_vbox.add_child(feedback)
	action_button = Button.new()
	action_button.custom_minimum_size.y = 44.0
	action_button.add_theme_font_size_override("font_size", 19)
	action_button.pressed.connect(_on_action_pressed)
	left_vbox.add_child(action_button)

	# Right side: Function graph
	var graph_container := VBoxContainer.new()
	graph_container.add_theme_constant_override("separation", 8)
	graph_container.custom_minimum_size.x = 620.0
	main_hbox.add_child(graph_container)

	var graph_panel := PanelContainer.new()
	graph_panel.custom_minimum_size = Vector2(620, 460)
	var graph_style := StyleBoxFlat.new()
	graph_style.bg_color = Color("#f7f2e6")
	graph_style.border_color = Color("#c8bfa8")
	graph_style.set_border_width_all(2)
	graph_style.set_corner_radius_all(8)
	graph_panel.add_theme_stylebox_override("panel", graph_style)
	graph_container.add_child(graph_panel)

	graph = FunctionGraph.new()
	graph.graph_width = 620.0
	graph.graph_height = 450.0
	graph_panel.add_child(graph)

	hide()

func _label(value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	return label

## Mostra o enunciado matemático renderizado a partir de LaTeX.
func _set_equation(latex: String) -> void:
	equation.text = "[center]%s[/center]" % MATH_LATEX.math(latex)
	if equation_view != null:
		equation_view.set_latex(latex, equation_view.font_size, Color("#1f1d2e"))

func _create_math_keypad(parent: VBoxContainer) -> void:
	var keypad_title := Label.new()
	keypad_title.text = Icons.with("keyboard", "Teclado matemático")
	keypad_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keypad_title.add_theme_font_size_override("font_size", 15)
	keypad_title.add_theme_color_override("font_color", Color("#a9b8cc"))
	parent.add_child(keypad_title)

	var grid := GridContainer.new()
	grid.name = "MathKeypad"
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	parent.add_child(grid)

	var rows := [
		["-", "+", "/", ".", "x", "^"],
		["R", "\\", "{", "}", ">", "≥"],
		["∞", "(", ")", "⌫", "C", "✓"],
	]
	for row in rows:
		for key in row:
			var button := Button.new()
			button.text = key
			if key == "⌫":
				button.text = Icons.glyph("arrow-left")
				button.tooltip_text = "Apagar último caractere"
				button.add_theme_color_override("font_color", Color("#ff8a8a"))
			elif key == "C":
				button.tooltip_text = "Limpar resposta"
			elif key == "✓":
				button.text = Icons.glyph("check")
				button.tooltip_text = "Enviar resposta"
				button.add_theme_color_override("font_color", Color("#ffcb59"))
			button.custom_minimum_size = Vector2(48, 36)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.focus_mode = Control.FOCUS_NONE
			button.add_theme_font_size_override("font_size", 18)
			button.pressed.connect(_keypad_press.bind(key))
			grid.add_child(button)

func _keypad_press(symbol: String) -> void:
	if answered or not answer.editable:
		return
	if symbol == "✓":
		_submit(answer.text)
		return
	if symbol == "⌫":
		if answer.text.length() > 0:
			answer.text = answer.text.substr(0, answer.text.length() - 1)
	elif symbol == "C":
		answer.clear()
	elif answer.text.length() < answer.max_length:
		answer.text += symbol
	answer.caret_column = answer.text.length()
	answer.grab_focus()

## Ajusta o tamanho do enunciado (RichTextLabel usa "normal_font_size").
func _set_equation_size(px: int) -> void:
	for key in ["normal_font_size", "bold_font_size", "italics_font_size", "mono_font_size"]:
		equation.add_theme_font_size_override(key, px)
	if equation_view != null:
		equation_view.font_size = px
		equation_view.queue_redraw()

func start(weapon_manager: WeaponManager, opened_chest: Sprite2D) -> void:
	manager = weapon_manager
	target = opened_chest
	station_reward = Callable()
	title.text = "Desafio do mimic"
	instructions.text = "Encontre um valor inteiro de x."
	icon.texture = opened_chest.texture
	answer.placeholder_text = "Digite ou use o teclado"
	_set_equation_size(36)
	_generate_equation()
	_open(_rules_text("Acertar concede poder ×%.1f por %d segundos." % [WeaponManager.MIMIC_POWER_MULTIPLIER, int(WeaponManager.MIMIC_BOOST_DURATION)]))

func start_station(kind: String, station: Sprite2D, reward: Callable) -> void:
	manager = null
	target = station
	station_reward = reward
	icon.texture = station.texture
	answer.placeholder_text = "Digite ou use o teclado"
	_set_equation_size(30)
	_generate_station_problem(kind)
	_open(_rules_text("Acertar concede 1 ponto de habilidade."))

func _rules_text(reward_text: String) -> String:
	return "O 1º erro custa %d de vida e aumenta +%d a cada erro. Você tem %d tentativas; errar todas deixa você com 1 de vida.\n%s" % [
		int(round(BalanceConfig.math_error_hp_cost)), int(round(BalanceConfig.math_error_hp_step)), _attempts_available(), reward_text]

func _open(reward_text: String) -> void:
	answered = false
	was_correct = false
	error_count = 0
	title.text = Icons.with("brain-circuit", title.text)
	instructions.text = Icons.with("circle-help", instructions.text)
	feedback.text = reward_text
	feedback.add_theme_color_override("font_color", Color("#d7e0ee"))
	answer.clear()
	answer.editable = true
	action_button.text = Icons.with("check", "Responder")
	_paused_before_open = get_tree().paused
	get_tree().paused = true
	show()
	answer.grab_focus()

func _generate_station_problem(kind: String) -> void:
	# Get current quarter's math type
	var qm := get_node_or_null("/root/QuarterManager")
	var math_type: String = "coordinates"
	var station_pos := target.global_position if is_instance_valid(target) else Vector2.ZERO
	var q_idx := 0
	if qm:
		q_idx = qm.get_quarter_index_at(station_pos)
		math_type = qm.get_current_math_type(station_pos)

	var forced_idx := -1
	_demo_quarter = -1
	_demo_problem_id = -1
	if has_node("/root/GameState") and get_node("/root/GameState").demo_mode:
		_demo_quarter = q_idx
		forced_idx = get_node("/root/GameState").pop_demo_problem(q_idx)
		_demo_problem_id = forced_idx

	# Map math type to challenge (Álgebra Linear e Geometria Analítica)
	match math_type:
		"Vetores (produto escalar, norma, projeção)":
			_generate_vector_problem(forced_idx)
		"Matrizes (determinante, inversa, Ax=b)":
			_generate_matrix_problem(forced_idx)
		"Transformações Lineares (T(v)=Av, rotação, reflexão)":
			_generate_transform_problem(forced_idx)
		"Autovalores e Autovetores (Av=λv, covariância)":
			_generate_eigen_problem(forced_idx)
		"Funções (f(x), domínio, imagem, composição)":
			_generate_function_problem(forced_idx)
		"Limites (lim x→a, ∞, indeterminações)":
			_generate_limit_problem(forced_idx)
		"Derivadas (definição, regras, aplicações)":
			_generate_derivative_problem(forced_idx)
		"Integrais (indefinida, definida, TFC)":
			_generate_integral_problem(forced_idx)
		_:  # Fallback to original types
			_generate_legacy_problem(kind)

func _generate_vector_problem(forced_type: int = -1) -> void:
	var problem_type := forced_type if forced_type >= 0 and forced_type <= 3 else randi_range(0, 3)
	match problem_type:
		0:  # Produto escalar u·v
			title.text = "Vetores — Produto Escalar"
			var ux := randi_range(-4, 4)
			var uy := randi_range(-4, 4)
			var vx := randi_range(-4, 4)
			var vy := randi_range(-4, 4)
			instructions.text = "Calcule o produto escalar u · v = ux·vx + uy·vy."
			_set_equation("u = (%d, %d), \\quad v = (%d, %d) \\\\ u \\cdot v = ?" % [ux, uy, vx, vy])
			solutions = [ux * vx + uy * vy]
			graph.set_polynomial([float(uy) / (float(ux) if ux != 0 else 1.0), 0.0], float(ux))
		1:  # Norma ao quadrado / norma inteira (tripla pitagórica)
			title.text = "Vetores — Norma ||v||"
			var triples := [[3, 4, 5], [6, 8, 10], [5, 12, 13]]
			var t: Array = triples[randi_range(0, triples.size() - 1)]
			var sx := -1 if randi_range(0, 1) == 0 else 1
			var sy := -1 if randi_range(0, 1) == 0 else 1
			var vx: int = int(t[0]) * sx
			var vy: int = int(t[1]) * sy
			instructions.text = "Calcule a norma euclidiana ||v|| = √(vx² + vy²)."
			_set_equation("v = (%d, %d) \\\\ ||v|| = ?" % [vx, vy])
			solutions = [int(t[2])]
			graph.set_polynomial([float(vy) / float(vx), 0.0], float(vx))
		2:  # Ortogonalidade (encontrar k para u ⊥ v)
			title.text = "Vetores — Ortogonalidade"
			var ux := randi_range(1, 4)
			var uy := randi_range(1, 4)
			var vx := randi_range(-3, 3)
			if vx == 0:
				vx = 2
			# ux * (k * uy) + uy * vx = 0 → se v = (k, -ux), u·v = ux*k - uy*ux -> k = uy
			instructions.text = "Encontre k para que u e v sejam ortogonais (u · v = 0)."
			_set_equation("u = (%d, %d), \\quad v = (k, %d) \\\\ k = ?" % [ux, uy, -ux])
			solutions = [uy]
			graph.set_polynomial([float(uy) / float(ux), 0.0], float(ux))
		3:  # Projeção ortogonal (componente escalar na direção de v = (1, 0) ou (3, 4))
			title.text = "Vetores — Projeção Ortogonal"
			var k := randi_range(1, 3)
			var ux := 3 * k
			var uy := 4 * k
			var wx := randi_range(-3, 5)
			var wy := randi_range(-3, 5)
			# proj de w sobre v=(3,4): fator (w·v)/(v·v) = (3*wx+4*wy)/25; escolhemos w = c*(3,4) + d*(-4,3)
			var c := randi_range(-2, 3)
			var d := randi_range(-2, 2)
			wx = 3 * c - 4 * d
			wy = 4 * c + 3 * d
			instructions.text = "Calcule a coordenada x da projeção ortogonal de w sobre v."
			_set_equation("w = (%d, %d), \\quad v = (3, 4) \\\\ (\\operatorname{proj}_{v} w)_{x} = ?" % [wx, wy])
			solutions = [3 * c]
			graph.set_polynomial([4.0 / 3.0, 0.0], float(3 * c))

func _generate_matrix_problem(forced_type: int = -1) -> void:
	var problem_type := forced_type if forced_type >= 0 and forced_type <= 3 else randi_range(0, 3)
	match problem_type:
		0:  # Determinante 2x2
			title.text = "Matrizes — Determinante 2×2"
			var a := randi_range(-4, 5)
			var b := randi_range(-4, 5)
			var c := randi_range(-4, 5)
			var d := randi_range(-4, 5)
			instructions.text = "Calcule det(A) = a·d − b·c."
			_set_equation("A = [%d, %d ; %d, %d] \\\\ \\det(A) = ?" % [a, b, c, d])
			solutions = [a * d - b * c]
			graph.set_polynomial([float(a), float(b)], float(c))
		1:  # Traço de A
			title.text = "Matrizes — Traço tr(A)"
			var a := randi_range(-6, 6)
			var b := randi_range(-6, 6)
			var c := randi_range(-6, 6)
			var d := randi_range(-6, 6)
			instructions.text = "Calcule o traço da matriz: soma da diagonal principal."
			_set_equation("A = [%d, %d ; %d, %d] \\\\ \\operatorname{tr}(A) = ?" % [a, b, c, d])
			solutions = [a + d]
			graph.set_polynomial([float(a), float(d)], 0.0)
		2:  # Sistema linear Ax = b (2x2 com solução inteira)
			title.text = "Sistemas Lineares — Ax = b"
			var x_sol := randi_range(-3, 4)
			var y_sol := randi_range(-3, 4)
			var a11 := randi_range(1, 3)
			var a12 := randi_range(1, 3)
			var a21 := randi_range(1, 3)
			var a22 := -a12
			var b1 := a11 * x_sol + a12 * y_sol
			var b2 := a21 * x_sol + a22 * y_sol
			instructions.text = "Resolva o sistema Ax = b e informe o valor de x."
			_set_equation("%dx + %dy = %d \\\\ %dx − %dy = %d" % [a11, a12, b1, a21, absi(a22), b2])
			solutions = [x_sol]
			graph.set_polynomial([float(-a11) / float(a12), float(b1) / float(a12)], float(x_sol))
		3:  # Multiplicação matriz-vetor Av
			title.text = "Matrizes — Produto A·v"
			var a := randi_range(-3, 3)
			var b := randi_range(-3, 3)
			var c := randi_range(-3, 3)
			var d := randi_range(-3, 3)
			var vx := randi_range(-3, 3)
			var vy := randi_range(-3, 3)
			instructions.text = "Calcule a primeira coordenada de A·v."
			_set_equation("A = [%d, %d ; %d, %d], \\quad v = (%d, %d) \\\\ (A \\cdot v)_{1} = ?" % [a, b, c, d, vx, vy])
			solutions = [a * vx + b * vy]
			graph.set_polynomial([float(a), float(b)], float(vx))

func _generate_transform_problem(forced_type: int = -1) -> void:
	var problem_type := forced_type if forced_type >= 0 and forced_type <= 3 else randi_range(0, 3)
	match problem_type:
		0:  # Rotação de 90 graus: (x, y) -> (-y, x)
			title.text = "Transformações — Rotação 90°"
			var vx := randi_range(-5, 5)
			var vy := randi_range(-5, 5)
			instructions.text = "Aplique R(90°) = [0, -1; 1, 0] em v e informe a coordenada x'."
			_set_equation("T(x, y) = (-y, x), \\quad v = (%d, %d) \\\\ x' = ?" % [vx, vy])
			solutions = [-vy]
			graph.set_polynomial([1.0, 0.0], float(-vy))
		1:  # Reflexão no eixo x: (x, y) -> (x, -y) ou na reta y=x: (y, x)
			title.text = "Transformações — Reflexão"
			var vx := randi_range(-5, 5)
			var vy := randi_range(-5, 5)
			instructions.text = "Aplique a reflexão no eixo x: T(x, y) = (x, -y). Informe y'."
			_set_equation("T(x, y) = (x, -y), \\quad v = (%d, %d) \\\\ y' = ?" % [vx, vy])
			solutions = [-vy]
			graph.set_polynomial([-1.0, 0.0], float(vx))
		2:  # Escala e área (det(T))
			title.text = "Transformações — Escala e Área"
			var sx := randi_range(2, 5)
			var sy := randi_range(2, 4)
			var area0 := randi_range(2, 6)
			instructions.text = "Uma área de %d u² sofre T(x, y) = (%dx, %dy). Qual a nova área?" % [area0, sx, sy]
			_set_equation("A = [%d, 0 ; 0, %d] \\\\ \\text{Área'} = |\\det(A)| \\cdot %d = ?" % [sx, sy, area0])
			solutions = [sx * sy * area0]
			graph.set_polynomial([float(sy) / float(sx), 0.0], float(sx))
		3:  # Cisalhamento (shear)
			title.text = "Transformações — Cisalhamento"
			var k := randi_range(1, 4)
			var vx := randi_range(-4, 4)
			var vy := randi_range(-4, 4)
			instructions.text = "Aplique o cisalhamento T(x, y) = (x + %dy, y). Informe x'." % k
			_set_equation("T(x, y) = (x + %dy, y), \\quad v = (%d, %d) \\\\ x' = ?" % [k, vx, vy])
			solutions = [vx + k * vy]
			graph.set_polynomial([1.0, float(k)], float(vx))

func _generate_eigen_problem(forced_type: int = -1) -> void:
	var problem_type := forced_type if forced_type >= 0 and forced_type <= 3 else randi_range(0, 3)
	match problem_type:
		0:  # Autovalor maior de matriz diagonal
			title.text = "Autovalores — Matriz Diagonal"
			var l1 := randi_range(1, 5)
			var l2 := l1 + randi_range(1, 4)
			instructions.text = "Determine o maior autovalor λ₁ da matriz diagonal A."
			_set_equation("A = [%d, 0 ; 0, %d] \\\\ \\lambda_{1} = ?" % [l1, l2])
			solutions = [l2]
			graph.set_polynomial([1.0, -float(l1 + l2), float(l1 * l2)], float(l2))
		1:  # Autovalor de matriz triangular (A = [a, b; 0, d])
			title.text = "Autovalores — Matriz Triangular"
			var l1 := randi_range(-3, 2)
			var l2 := randi_range(3, 7)
			var b := randi_range(1, 5)
			instructions.text = "Determine o maior autovalor λ₁ da matriz triangular superior A."
			_set_equation("A = [%d, %d ; 0, %d] \\\\ \\lambda_{1} = ?" % [l1, b, l2])
			solutions = [l2]
			graph.set_polynomial([1.0, -float(l1 + l2), float(l1 * l2)], float(l2))
		2:  # Polinômio característico: soma dos autovalores = tr(A)
			title.text = "Autovalores — Traço e Soma"
			var l1 := randi_range(1, 5)
			var l2 := randi_range(2, 6)
			var c := randi_range(1, 3)
			# A = [l1, c; 0, l2] -> soma = l1 + l2
			instructions.text = "Pelo polinômio característico, calcule a soma λ₁ + λ₂ = tr(A)."
			_set_equation("A = [%d, %d ; 0, %d] \\\\ \\lambda_{1} + \\lambda_{2} = ?" % [l1, c, l2])
			solutions = [l1 + l2]
			graph.set_polynomial([1.0, -float(l1 + l2), float(l1 * l2)], float(l1 + l2))
		3:  # Verificar Av = λv (encontrar λ)
			title.text = "Autovetores — Equação Av = λv"
			var lam := randi_range(2, 6)
			var vx := randi_range(1, 3)
			var vy := randi_range(1, 3)
			instructions.text = "Sabendo que A·v = λ·v, encontre o autovalor λ."
			_set_equation("A \\cdot (%d, %d) = (%d, %d) \\\\ \\lambda = ?" % [vx, vy, lam * vx, lam * vy])
			solutions = [lam]
			graph.set_polynomial([float(lam), 0.0], float(vx))

# --- Helpers de formatação matemática -------------------------------------

func _num_str(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(int(roundf(value)))
	return "%.2f" % value

func _gcd(a: int, b: int) -> int:
	a = absi(a)
	b = absi(b)
	while b != 0:
		var t := b
		b = a % b
		a = t
	return maxi(1, a)

func _fraction(num: int, den: int) -> String:
	if den == 0:
		return "indefinido"
	var g := _gcd(num, den)
	num /= g
	den /= g
	if den == 1:
		return str(num)
	return "%d/%d" % [num, den]

## Converte {grau: coeficiente} para o formato do FunctionGraph
## (índice 0 = maior grau).
func _poly_coeffs(terms: Dictionary) -> Array[float]:
	var max_deg := 0
	for d in terms:
		max_deg = maxi(max_deg, int(d))
	var out: Array[float] = []
	out.resize(max_deg + 1)
	out.fill(0.0)
	for d in terms:
		out[max_deg - int(d)] = float(terms[d])
	return out

func _join_terms(terms: Array[String]) -> String:
	var out := ""
	for term in terms:
		if term == "":
			continue
		if out == "":
			out = term
		elif term.begins_with("−"):
			out += " − " + term.substr(1)
		else:
			out += " + " + term
	return out

## ∫ coef·x^degree dx, como string.
func _integral_term(coef: int, degree: int) -> String:
	var new_degree := degree + 1
	var g := _gcd(coef, new_degree)
	var num := coef / g
	var den := new_degree / g
	var var_part := "x" if new_degree == 1 else ("x²" if new_degree == 2 else "x^%d" % new_degree)
	if den == 1:
		if num == 1:
			return var_part
		if num == -1:
			return "−" + var_part
		if num < 0:
			return "−%d%s" % [-num, var_part]
		return "%d%s" % [num, var_part]
	if num == 1:
		return "1/%d %s" % [den, var_part]
	if num == -1:
		return "−1/%d %s" % [den, var_part]
	if num < 0:
		return "−%d/%d %s" % [-num, den, var_part]
	return "%d/%d %s" % [num, den, var_part]

# --- Variantes em LaTeX (exibidas pelo RichTextLabel) ---------------------

## terms: {grau: coeficiente}. Ex.: {2: 1.0, 0: -3.0} → "x^{2} − 3".
func _poly_latex(terms: Dictionary) -> String:
	var degrees := terms.keys()
	degrees.sort()
	degrees.reverse()
	var out := ""
	for d in degrees:
		var coef: float = float(terms[d])
		if is_zero_approx(coef):
			continue
		var mag := absf(coef)
		var body: String
		if int(d) == 0:
			body = _num_str(mag)
		else:
			var var_part := "x" if int(d) == 1 else "x^{%d}" % int(d)
			body = var_part if is_equal_approx(mag, 1.0) else _num_str(mag) + var_part
		if out == "":
			out = ("−" if coef < 0.0 else "") + body
		else:
			out += (" − " if coef < 0.0 else " + ") + body
	return out if out != "" else "0"

## "x − a" (ou "x + |a|" para a negativo), usado em domínios e limites.
func _x_minus_latex(a: int) -> String:
	if a == 0:
		return "x"
	return "x %s %d" % ["−" if a > 0 else "+", absi(a)]

## Termo com sinal explícito para somar a uma expressão: " + 8", " − 8" ou "".
func _signed_latex(value: int) -> String:
	if value == 0:
		return ""
	return (" − %d" if value < 0 else " + %d") % absi(value)

## Converte expressões simples ("x²-3", "2x+1") para LaTeX.
func _expr_latex(expr: String) -> String:
	return expr.replace("²", "^{2}").replace("-", " − ")

func _binomial(n: int, k: int) -> int:
	var result := 1
	for i in range(k):
		result = result * (n - i) / (i + 1)
	return result

## (m·x + k)^n expandido em {grau: coeficiente}.
func _expand_power(m: int, k: int, n: int) -> Dictionary:
	var terms := {}
	for j in range(n + 1):
		var coef := float(_binomial(n, j)) * pow(float(m), float(j)) * pow(float(k), float(n - j))
		terms[j] = terms.get(j, 0.0) + coef
	return terms

func _generate_function_problem(forced_type: int = -1) -> void:
	var problem_type := forced_type if forced_type >= 0 and forced_type <= 8 else randi_range(0, 8)
	match problem_type:
		0:  # f(x) evaluation (Quadrática)
			title.text = "Funções — Quadrática"
			var a := randi_range(-5, 5)
			var b := randi_range(-5, 5)
			var c := randi_range(-5, 5)
			var x_val := randi_range(-5, 5)
			if a == 0:
				a = 1
			var result := a * x_val * x_val + b * x_val + c
			instructions.text = "Tipo: Quadrática | D(f) = ℝ. Calcule f(%d)." % x_val
			_set_equation("f(x) = %s \\\\ f(%d) = ?" % [_poly_latex({2: float(a), 1: float(b), 0: float(c)}), x_val])
			solutions = [result]
			graph.set_polynomial([float(a), float(b), float(c)], float(x_val))
		1:  # Domain (Racional / Raiz)
			title.text = "Funções — Domínio"
			instructions.text = "Identifique o domínio (ex.: R \\ {a}, x >= a, x > a)."
			var denom_type := randi_range(0, 2)
			match denom_type:
				0:  # 1/(x-a)
					var a := randi_range(-5, 5)
					_set_equation("f(x) = \\frac{1}{%s}" % _x_minus_latex(a))
					solutions = ["R \\ {%d}" % a]
					graph.set_rational([1.0], [1.0, float(-a)])
				1:  # sqrt(x-a)
					var a := randi_range(-5, 5)
					_set_equation("f(x) = \\sqrt{%s}" % _x_minus_latex(a))
					solutions = ["x ≥ %d" % a]
					graph.set_sqrt(float(a), false)
				2:  # 1/sqrt(x-a)
					var a := randi_range(-5, 5)
					_set_equation("f(x) = \\frac{1}{\\sqrt{%s}}" % _x_minus_latex(a))
					solutions = ["x > %d" % a]
					graph.set_sqrt(float(a), true)
		2:  # Composition f(g(x))
			title.text = "Funções — Composição"
			instructions.text = "Tipo: Composta f(g(x)) | Domínio: ℝ. Calcule f(g(x)) para o x dado."
			var f_type := randi_range(0, 2)
			var g_type := randi_range(0, 2)
			var x_val := randi_range(-3, 3)
			var f_str: String
			var g_str: String
			var f_func: Callable
			var g_func: Callable
			match f_type:
				0: f_str = "2x+1"; f_func = func(x): return 2*x+1
				1: f_str = "x²-3"; f_func = func(x): return x*x-3
				2: f_str = "3x"; f_func = func(x): return 3*x
			match g_type:
				0: g_str = "x+2"; g_func = func(x): return x+2
				1: g_str = "x-1"; g_func = func(x): return x-1
				2: g_str = "2x"; g_func = func(x): return 2*x
			_set_equation("f(x) = %s \\\\ g(x) = %s \\\\ f(g(%d)) = ?" % [_expr_latex(f_str), _expr_latex(g_str), x_val])
			solutions = [f_func.call(g_func.call(x_val))]
			graph.set_composite(f_func, g_func, float(x_val), f_str, g_str)
		3:  # Image/Range
			title.text = "Funções — Imagem"
			instructions.text = "Tipo: Quadrática | Domínio: ℝ | Imagem: [y_min, +∞). Calcule o mínimo inteiro."
			var a := randi_range(1, 3)
			var b := randi_range(-6, 6)
			var c := randi_range(-5, 5)
			_set_equation("f(x) = %s" % _poly_latex({2: float(a), 1: float(b), 0: float(c)}))
			var vertex_x := -b / (2.0 * a)
			var min_val := a * vertex_x * vertex_x + b * vertex_x + c
			solutions = [int(round(min_val))]
			graph.set_polynomial([float(a), float(b), float(c)], vertex_x)
		4:  # Constante / Afim
			var is_const := randi_range(0, 1) == 0
			var x_val := randi_range(-4, 4)
			if is_const:
				var c := randi_range(-6, 6)
				title.text = "Funções — Constante"
				instructions.text = "Tipo: Constante | D(f) = ℝ | Im(f) = {%d}." % c
				_set_equation("f(x) = %d \\\\ f(%d) = ?" % [c, x_val])
				solutions = [c]
				graph.set_polynomial([float(c)], float(x_val))
			else:
				var a := randi_range(-4, 4)
				if a == 0:
					a = 2
				var b := randi_range(-5, 5)
				title.text = "Funções — Afim"
				instructions.text = "Tipo: Afim | D(f) = ℝ | Im(f) = ℝ."
				_set_equation("f(x) = %s \\\\ f(%d) = ?" % [_poly_latex({1: float(a), 0: float(b)}), x_val])
				solutions = [a * x_val + b]
				graph.set_polynomial([float(a), float(b)], float(x_val))
		5:  # Modular
			title.text = "Funções — Modular"
			var h := randi_range(-4, 4)
			var k := randi_range(-3, 4)
			var x_val := randi_range(-5, 5)
			instructions.text = "Tipo: Modular | D(f) = ℝ | Im(f) = [%d, +∞)." % k
			_set_equation("f(x) = |%s|%s \\\\ f(%d) = ?" % [_x_minus_latex(h), _signed_latex(k), x_val])
			solutions = [absi(x_val - h) + k]
			var hf := float(h)
			var kf := float(k)
			graph.set_callable(func(x: float) -> float: return absf(x - hf) + kf, float(x_val))
		6:  # Exponencial
			title.text = "Funções — Exponencial"
			var base := randi_range(2, 3)
			var x_val := randi_range(0, 3)
			instructions.text = "Tipo: Exponencial | D(f) = ℝ | Im(f) = (0, +∞)."
			_set_equation("f(x) = %d^{x} \\\\ f(%d) = ?" % [base, x_val])
			solutions = [int(pow(float(base), float(x_val)))]
			var bf := float(base)
			graph.set_callable(func(x: float) -> float: return pow(bf, x), float(x_val))
		7:  # Logarítmica
			title.text = "Funções — Logarítmica"
			var h := randi_range(-3, 3)
			var exp_val := randi_range(0, 3)
			var x_val := h + int(pow(2.0, float(exp_val)))
			instructions.text = "Tipo: Logarítmica | D(f) = (%d, +∞) | Im(f) = ℝ." % h
			_set_equation("f(x) = \\log_{2}(%s) \\\\ f(%d) = ?" % [_x_minus_latex(h), x_val])
			solutions = [exp_val]
			var hf := float(h)
			graph.set_callable(func(x: float) -> float:
				if x - hf <= 0.0:
					return NAN
				return log(x - hf) / log(2.0),
				float(x_val), [hf])
		8:  # Trigonométrica
			title.text = "Funções — Trigonométrica"
			var amp := randi_range(1, 5)
			var use_cos := randi_range(0, 1) == 0
			var k := randi_range(0, 2)  # 0, π/2, π
			var angle_tex := "0" if k == 0 else ("\\frac{\\pi}{2}" if k == 1 else "\\pi")
			var fn_name := "\\cos" if use_cos else "\\sin"
			var x_val := float(k) * PI * 0.5
			var res := int(roundf(float(amp) * (cos(x_val) if use_cos else sin(x_val))))
			instructions.text = "Tipo: Trigonométrica | D(f) = ℝ | Im(f) = [-%d, %d]." % [amp, amp]
			_set_equation("f(x) = %d%s(x) \\\\ f\\left(%s\\right) = ?" % [amp, fn_name, angle_tex])
			solutions = [res]
			var af := float(amp)
			graph.set_callable(func(x: float) -> float: return af * (cos(x) if use_cos else sin(x)), x_val)

func _generate_limit_problem(forced_type: int = -1) -> void:
	var problem_type := forced_type if forced_type >= 0 and forced_type <= 3 else randi_range(0, 3)
	match problem_type:
		0:  # Limit at point
			title.text = "Limites — Ponto finito"
			instructions.text = "Calcule o limite."
			var a := randi_range(-5, 5)
			var limit_type := randi_range(0, 3)
			match limit_type:
				0:  # (x²-a²)/(x-a)
					_set_equation("\\lim_{x \\to %d} \\frac{x^{2}%s}{%s}" % [a, _signed_latex(-a*a), _x_minus_latex(a)])
					solutions = [2 * a]
					graph.set_limit([1.0, 0.0, float(-a*a)], [1.0, float(-a)], float(a))
				1:  # (x³-a³)/(x-a)
					_set_equation("\\lim_{x \\to %d} \\frac{x^{3}%s}{%s}" % [a, _signed_latex(-a*a*a), _x_minus_latex(a)])
					solutions = [3 * a * a]
					graph.set_limit([1.0, 0.0, 0.0, float(-a*a*a)], [1.0, float(-a)], float(a))
				2:  # (sqrt(x+a) - sqrt(a)) / x → 1/(2√a)
					# Quadrados perfeitos: a resposta vira uma fração simples.
					var roots := [1, 4, 9, 16]
					a = roots[randi_range(0, roots.size() - 1)]
					_set_equation("\\lim_{x \\to 0} \\frac{\\sqrt{x + %d} - \\sqrt{%d}}{x}" % [a, a])
					solutions = [_fraction(1, 2 * int(sqrt(float(a))))]
					var a_f := float(a)
					graph.set_limit_callable(func(x: float) -> float:
						if absf(x) < 0.0001 or x + a_f < 0.0:
							return NAN
						return (sqrt(x + a_f) - sqrt(a_f)) / x,
						0.0, [0.0])
				3:  # sin(x)/x style - (sin(ax))/x
					a = randi_range(1, 3)
					_set_equation("\\lim_{x \\to 0} \\frac{\\sin(%dx)}{x}" % a)
					solutions = [a]
					var a_f := float(a)
					graph.set_limit_callable(func(x: float) -> float:
						if absf(x) < 0.0001:
							return NAN
						return sin(a_f * x) / x,
						0.0, [0.0])
		1:  # Limit at infinity
			title.text = "Limites — Infinito"
			instructions.text = "Calcule o limite no infinito."
			var deg_num := randi_range(1, 3)
			var deg_den := randi_range(1, 3)
			var coeffs_num: Array[int] = []
			for _i in range(deg_num + 1):
				coeffs_num.append(randi_range(1, 5))
			var coeffs_den: Array[int] = []
			for _i in range(deg_den + 1):
				coeffs_den.append(randi_range(1, 5))
			var num_terms := {}
			for i in range(deg_num + 1):
				num_terms[deg_num - i] = float(coeffs_num[i])
			var den_terms := {}
			for i in range(deg_den + 1):
				den_terms[deg_den - i] = float(coeffs_den[i])
			_set_equation("\\lim_{x \\to \\infty} \\frac{%s}{%s}" % [_poly_latex(num_terms), _poly_latex(den_terms)])
			if deg_num < deg_den:
				solutions = [0]
			elif deg_num > deg_den:
				solutions = ["∞"]
			else:
				if coeffs_num[0] % coeffs_den[0] == 0:
					solutions = [coeffs_num[0] / coeffs_den[0]]
				else:
					solutions = [_fraction(coeffs_num[0], coeffs_den[0])]
			# Convert to float arrays
			var num_floats: Array[float] = []
			for c in coeffs_num:
				num_floats.append(float(c))
			var den_floats: Array[float] = []
			for c in coeffs_den:
				den_floats.append(float(c))
			graph.set_limit(num_floats, den_floats, 0.0, true)
		2:  # Indeterminate form 0/0
			title.text = "Limites — Forma 0/0"
			instructions.text = "Resolva a indeterminação."
			var a := randi_range(-5, 5)
			var b := randi_range(1, 5)
			# (x - a)(x + a + b) = x² + bx - a(a + b) → simplifica para x + a + b, em x = a vale 2a + b.
			var c_coeff := -a * (a + b)
			_set_equation("\\lim_{x \\to %d} \\frac{%s}{%s}" % [a, _poly_latex({2: 1.0, 1: float(b), 0: float(c_coeff)}), _x_minus_latex(a)])
			solutions = [2*a + b]
			graph.set_limit([1.0, float(b), float(c_coeff)], [1.0, float(-a)], float(a))
		3:  # Limit of rational function
			title.text = "Limites — Função racional"
			instructions.text = "Calcule o limite."
			var a := randi_range(-5, 5)
			var b := randi_range(1, 5)
			var c := randi_range(-5, 5)
			_set_equation("\\lim_{x \\to %d} \\frac{%s}{%s}" % [a, _poly_latex({2: 1.0, 1: float(b), 0: float(c)}), _x_minus_latex(a)])
			# Check if x-a is factor
			var num_at_a := a*a + b*a + c
			if num_at_a == 0:
				solutions = [2 * a + b]
			else:
				solutions = ["não existe (infinito)"]
			graph.set_limit([1.0, float(b), float(c)], [1.0, float(-a)], float(a))

func _generate_derivative_problem(forced_type: int = -1) -> void:
	var problem_type := forced_type if forced_type >= 0 and forced_type <= 5 else randi_range(0, 5)
	match problem_type:
		0:  # Power rule
			title.text = "Derivadas — Regra da potência"
			instructions.text = "Derive f(x) e calcule f'(x) no ponto dado."
			var n := randi_range(2, 5)
			var coeff := randi_range(1, 4)
			var x_val := randi_range(-3, 3)
			_set_equation("f(x) = %dx^{%d} \\\\ f'(%d) = ?" % [coeff, n, x_val])
			var deriv := coeff * n
			for i in range(n - 1):
				deriv *= x_val
			solutions = [deriv]
			var coeffs: Array[float] = [float(coeff)]
			for _i in range(n):
				coeffs.append(0.0)
			graph.set_derivative(coeffs, 1, float(x_val))
		1:  # Sum/difference rule
			title.text = "Derivadas — Soma/Diferença"
			instructions.text = "Derive e avalie no ponto."
			var a := randi_range(1, 4)
			var b := randi_range(-4, 4)
			var c := randi_range(1, 4)
			var n := randi_range(2, 4)
			var x_val := randi_range(-3, 3)
			var terms := {2: float(a), 1: float(b)}
			terms[n] = terms.get(n, 0.0) + float(c)
			_set_equation("f(x) = %s \\\\ f'(%d) = ?" % [_poly_latex(terms), x_val])
			var result := 2*a*x_val + b
			var term := c * n
			for i in range(n - 1):
				term *= x_val
			result += term
			solutions = [result]
			graph.set_derivative(_poly_coeffs(terms), 1, float(x_val))
		2:  # Product rule
			title.text = "Derivadas — Regra do produto"
			instructions.text = "Use a regra do produto: (uv)' = u'v + uv'."
			var a := randi_range(1, 3)
			var b := randi_range(1, 3)
			var x_val := randi_range(-2, 2)
			_set_equation("f(x) = (%dx) \\cdot (x^{2} + %d) \\\\ f'(%d) = ?" % [a, b, x_val])
			var result := 3*a*x_val*x_val + a*b
			solutions = [result]
			var coeffs: Array[float] = [float(a), 0.0, float(a*b), 0.0]
			graph.set_derivative(coeffs, 1, float(x_val))
		3:  # Chain rule
			title.text = "Derivadas — Regra da cadeia"
			instructions.text = "Use a regra da cadeia."
			var n := randi_range(2, 4)
			var inner_coeff := randi_range(1, 3)
			var inner_const := randi_range(-3, 3)
			var x_val := randi_range(-2, 2)
			_set_equation("f(x) = (%dx %s %d)^{%d} \\\\ f'(%d) = ?" % [inner_coeff, "+" if inner_const >= 0 else "−", abs(inner_const), n, x_val])
			var u := inner_coeff*x_val + inner_const
			var result := n
			for i in range(n - 1):
				result *= u
			result *= inner_coeff
			solutions = [result]
			graph.set_derivative(_poly_coeffs(_expand_power(inner_coeff, inner_const, n)), 1, float(x_val))
		4:  # Constant rule
			title.text = "Derivadas — Regra da constante"
			instructions.text = "A derivada de qualquer constante é nula."
			var c := randi_range(-9, 9)
			var x_val := randi_range(-4, 4)
			_set_equation("f(x) = %d \\\\ f'(%d) = ?" % [c, x_val])
			solutions = [0]
			graph.set_derivative([float(c)], 1, float(x_val))
		5:  # Quotient rule
			title.text = "Derivadas — Regra do quociente"
			instructions.text = "Use a regra do quociente: (u/v)' = (u'v - uv') / v²."
			var a := randi_range(1, 4)
			var b := randi_range(-4, 4)
			var d := randi_range(-3, 3)
			var offset := 1 if randi_range(0, 1) == 0 else -1
			var x_val := -d + offset  # (x + d)^2 == 1 → resposta inteira exata
			_set_equation("f(x) = \\frac{%s}{%s} \\\\ f'(%d) = ?" % [_poly_latex({1: float(a), 0: float(b)}), _x_minus_latex(-d), x_val])
			solutions = [a * d - b]
			var af := float(a)
			var bf := float(b)
			var df := float(d)
			graph.set_derivative_callable(func(x: float) -> float:
				var den := x + df
				if absf(den) < 0.05:
					return NAN
				return (af * df - bf) / (den * den),
				float(x_val), [-df])

func _generate_integral_problem(forced_type: int = -1) -> void:
	var problem_type := forced_type if forced_type >= 0 and forced_type <= 7 else randi_range(0, 7)
	match problem_type:
		0:  # Power rule integral
			title.text = "Integrais — Regra da potência"
			instructions.text = "Calcule a integral indefinida (omitir +C)."
			var n := randi_range(1, 4)
			var coeff := randi_range(1, 4)
			_set_equation("\\int %s \\, dx" % _poly_latex({n: float(coeff)}))
			solutions = [_integral_term(coeff, n)]
			graph.set_integral(_poly_coeffs({n: float(coeff)}), 0.0, 2.0, false)
		1:  # Sum rule integral
			title.text = "Integrais — Soma"
			instructions.text = "Calcule a integral indefinida (omitir +C)."
			var a := 3 * randi_range(1, 2)
			var b := 2 * randi_range(-2, 2)
			var c := randi_range(1, 4)
			_set_equation("\\int (%s) \\, dx" % _poly_latex({2: float(a), 1: float(b), 0: float(c)}))
			var parts: Array[String] = []
			parts.append(_integral_term(a, 2))
			if b != 0:
				parts.append(_integral_term(b, 1))
			parts.append(_integral_term(c, 0))
			solutions = [_join_terms(parts)]
			graph.set_integral(_poly_coeffs({2: float(a), 1: float(b), 0: float(c)}), 0.0, 2.0, false)
		2:  # Definite integral (FTC)
			title.text = "Integrais — TFC (Integral definida)"
			instructions.text = "Calcule a integral definida."
			var a := randi_range(1, 3)
			var b := randi_range(-3, 3)
			var c := randi_range(0, 3)
			var lower := randi_range(0, 2)
			var upper := lower + randi_range(1, 3)
			_set_equation("\\int_{%d}^{%d} (%s) \\, dx" % [lower, upper, _poly_latex({2: float(a), 1: float(b), 0: float(c)})])
			var num := 2 * a * (upper * upper * upper - lower * lower * lower) + 3 * b * (upper * upper - lower * lower) + 6 * c * (upper - lower)
			if num % 6 == 0:
				solutions = [num / 6]
			else:
				solutions = [_fraction(num, 6)]
			graph.set_integral(_poly_coeffs({2: float(a), 1: float(b), 0: float(c)}), float(lower), float(upper), true)
		3:  # Area under curve
			title.text = "Integrais — Área"
			instructions.text = "Área sob a curva no intervalo."
			var a := randi_range(1, 3)
			var lower := 0
			var upper := randi_range(2, 5)
			_set_equation("\\int_{%d}^{%d} %s \\, dx" % [lower, upper, _poly_latex({1: float(a)})])
			var result := a/2.0 * (upper*upper - lower*lower)
			if is_equal_approx(result, roundf(result)):
				solutions = [int(roundf(result))]
			else:
				solutions = [_fraction(a * upper * upper, 2)]
			graph.set_integral(_poly_coeffs({1: float(a)}), float(lower), float(upper), true)
		4:  # Constant rule integral
			title.text = "Integrais — Regra da constante"
			instructions.text = "Calcule a integral definida da constante."
			var c := randi_range(1, 6)
			var lower := randi_range(0, 2)
			var upper := lower + randi_range(1, 4)
			_set_equation("\\int_{%d}^{%d} %d \\, dx" % [lower, upper, c])
			solutions = [c * (upper - lower)]
			graph.set_integral([float(c)], float(lower), float(upper), true)
		5:  # Exponential rule integral
			title.text = "Integrais — Regra exponencial"
			instructions.text = "Calcule a integral definida exponencial (lembre: e^{ln(k)} = k)."
			var k := randi_range(2, 6)
			_set_equation("\\int_{0}^{\\ln(%d)} e^{x} \\, dx" % k)
			solutions = [k - 1]
			graph.set_integral_callable(func(x: float) -> float: return exp(x), 0.0, log(float(k)), true)
		6:  # Trigonometric rule integral
			title.text = "Integrais — Regra trigonométrica"
			instructions.text = "Calcule a integral definida trigonométrica no intervalo [0, π/2]."
			var amp := randi_range(1, 5)
			var use_cos := randi_range(0, 1) == 0
			var fn_tex := "\\cos(x)" if use_cos else "\\sin(x)"
			_set_equation("\\int_{0}^{\\frac{\\pi}{2}} %d%s \\, dx" % [amp, fn_tex])
			solutions = [amp]
			var af := float(amp)
			graph.set_integral_callable(func(x: float) -> float: return af * (cos(x) if use_cos else sin(x)), 0.0, PI * 0.5, true)
		7:  # Substitution rule integral
			title.text = "Integrais — Regra da substituição"
			instructions.text = "Use substituição u = x + k para calcular a integral definida."
			var n := randi_range(2, 3)
			var k := randi_range(1, 3)
			_set_equation("\\int_{0}^{1} %d(x + %d)^{%d} \\, dx" % [n, k, n - 1])
			solutions = [int(pow(float(1 + k), float(n)) - pow(float(k), float(n)))]
			var nf := float(n)
			var kf := float(k)
			graph.set_integral_callable(func(x: float) -> float: return nf * pow(x + kf, nf - 1.0), 0.0, 1.0, true)

func _generate_legacy_problem(kind: String) -> void:
	match kind:
		"coordinates":
			title.text = "Plano cartesiano"
			instructions.text = "Qual é o novo valor de y após o deslocamento?"
			var x := randi_range(-8, 8)
			var y := randi_range(-8, 8)
			var move_x := randi_range(-6, 6)
			var move_y := randi_range(2, 7) * (-1 if randi_range(0, 1) == 0 else 1)
			_set_equation("(%d, %d) + (%d, %d)" % [x, y, move_x, move_y])
			solutions = [y + move_y]
			graph.set_polynomial([0.0, 0.0, 0.0])
		"pythagoras":
			title.text = "Teorema de Pitágoras"
			instructions.text = "Qual é a hipotenusa deste triângulo retângulo?"
			var triplet: Vector3i = [Vector3i(3, 4, 5), Vector3i(5, 12, 13), Vector3i(8, 15, 17)].pick_random()
			var scale := randi_range(1, 3)
			_set_equation("\\text{Catetos de } %d \\text{ e } %d" % [triplet.x * scale, triplet.y * scale])
			solutions = [triplet.z * scale]
			graph.set_polynomial([0.0, 0.0, 0.0])
		"progression":
			title.text = "Progressão aritmética"
			instructions.text = "Qual é o próximo termo da sequência?"
			var first := randi_range(-10, 12)
			var step := randi_range(2, 8) * (-1 if randi_range(0, 1) == 0 else 1)
			_set_equation("%d, %d, %d, %d, \\ldots" % [first, first + step, first + 2 * step, first + 3 * step])
			solutions = [first + 4 * step]
			graph.set_polynomial([0.0, 0.0, 0.0])
		"system":
			title.text = "Sistema de equações"
			instructions.text = "Qual é o valor inteiro de x?"
			var x := randi_range(-9, 9)
			var y := randi_range(-9, 9)
			_set_equation("x + y = %d \\\\ x - y = %d" % [x + y, x - y])
			solutions = [x]
			graph.set_polynomial([0.0, 0.0, 0.0])

func _generate_equation() -> void:
	var first_root := randi_range(-8, 8)
	if randi_range(0, 1) == 0:
		var factor := randi_range(2, 9)
		coefficients = [0, factor, -factor * first_root]
		solutions = [first_root]
		_set_equation("%dx%s = 0" % [factor, _term(coefficients[2])])
	else:
		var second_root := wrapi(first_root + randi_range(1, 16), -8, 9)
		coefficients = [1, -(first_root + second_root), first_root * second_root]
		solutions = [first_root, second_root]
		_set_equation("x^{2}%s%s = 0" % [_term(coefficients[1], "x"), _term(coefficients[2])])
	# Graph the quadratic
	graph.set_polynomial([float(coefficients[0]), float(coefficients[1]), float(coefficients[2])])

func _term(coefficient: int, suffix: String = "") -> String:
	if coefficient == 0:
		return ""
	var magnitude := absi(coefficient)
	var value := "" if magnitude == 1 and not suffix.is_empty() else str(magnitude)
	return (" − " if coefficient < 0 else " + ") + value + suffix

func _normalize(text: String) -> String:
	var out := text.strip_edges().to_lower()
	out = out.replace("−", "-").replace("–", "-").replace("—", "-")
	out = out.replace(" ", "").replace("\t", "")
	out = out.replace(",", ".")
	out = out.replace("√", "sqrt")
	out = out.replace("∞", "inf")
	out = out.replace("²", "^2").replace("³", "^3").replace("⁴", "^4")
	out = out.replace("≥", ">=").replace("≤", "<=")
	out = out.replace("ã", "a").replace("á", "a").replace("à", "a").replace("â", "a")
	out = out.replace("é", "e").replace("ê", "e").replace("í", "i")
	out = out.replace("ó", "o").replace("ô", "o").replace("õ", "o")
	out = out.replace("ú", "u").replace("ç", "c")
	return out

## Aceita inteiros, decimais e frações ("3/2", "-1/4").
func _parse_numeric(text: String) -> float:
	var t := _normalize(text)
	if t == "":
		return NAN
	if "/" in t:
		var parts := t.split("/")
		if parts.size() == 2 and parts[0].is_valid_float() and parts[1].is_valid_float():
			var den := parts[1].to_float()
			if not is_zero_approx(den):
				return parts[0].to_float() / den
		return NAN
	if t.is_valid_float():
		return t.to_float()
	return NAN

func _answers_match(user_text: String, solution) -> bool:
	if typeof(solution) == TYPE_INT or typeof(solution) == TYPE_FLOAT:
		var numeric := _parse_numeric(user_text)
		return not is_nan(numeric) and is_equal_approx(numeric, float(solution))
	var user_clean := _normalize(user_text)
	var sol_clean := _normalize(str(solution))
	if user_clean == sol_clean:
		return true
	if (user_clean.ends_with("+c") or user_clean.ends_with("-c")) and user_clean.substr(0, user_clean.length() - 2) == sol_clean:
		return true
	# Respostas fracionárias aceitam a forma decimal e vice-versa.
	var user_num := _parse_numeric(user_clean)
	var sol_num := _parse_numeric(sol_clean)
	if not is_nan(user_num) and not is_nan(sol_num):
		return is_equal_approx(user_num, sol_num)
	return _symbolic_alias_match(user_clean, sol_clean)

func _symbolic_alias_match(user_clean: String, sol_clean: String) -> bool:
	if sol_clean == "inf":
		return user_clean in ["inf", "+inf", "infinito", "+infinito", "infinity"]
	if sol_clean in ["naoexiste", "naoexiste(infinito)", "∅"]:
		return user_clean in ["naoexiste", "inexistente", "infinito", "inf", "∅", "naoexiste(infinito)"]
	if sol_clean.begins_with("r\\{"):
		var inside := sol_clean.substr(3, sol_clean.length() - 4)
		for form in ["r\\{%s}" % inside, "r-{%s}" % inside, "r/{%s}" % inside,
				"x!=%s" % inside, "x≠%s" % inside, "r-%s" % inside]:
			if user_clean == form:
				return true
	if sol_clean.begins_with("x>="):
		var value := sol_clean.substr(3)
		for form in ["x>=%s" % value, "[%s,+inf)" % value, "[%s,inf)" % value]:
			if user_clean == form:
				return true
	if sol_clean.begins_with("x>"):
		var value := sol_clean.substr(2)
		for form in ["x>%s" % value, "(%s,+inf)" % value, "(%s,inf)" % value]:
			if user_clean == form:
				return true
	return false

func _find_player() -> Node:
	if is_instance_valid(manager) and is_instance_valid(manager.player):
		return manager.player
	return get_tree().get_first_node_in_group("player")

func _current_hp() -> float:
	var p := _find_player()
	if p == null or not ("current_hp" in p):
		return 0.0
	return float(p.current_hp)

func _current_error_cost() -> float:
	return BalanceConfig.math_error_hp_cost + float(error_count) * BalanceConfig.math_error_hp_step

## Quantas respostas erradas a vida atual ainda permite antes de chegar a 1.
## Quanto mais vida o personagem tiver, mais tentativas ele ganha.
func _attempts_available() -> int:
	var hp := _current_hp()
	if hp <= 1.0:
		return 1
	var remaining := hp - 1.0
	var count := 0
	var step := error_count
	while remaining > 0.0 and count < 100:
		var cost := BalanceConfig.math_error_hp_cost + float(step) * BalanceConfig.math_error_hp_step
		remaining -= cost
		count += 1
		step += 1
	return maxi(1, count)

## Gasta vida real do personagem. Nunca deixa abaixo de 1.
func _apply_error_penalty() -> float:
	var cost := _current_error_cost()
	error_count += 1
	var p := _find_player()
	if p == null or not ("current_hp" in p) or not ("max_hp" in p) or not p.has_signal("hp_changed"):
		return 0.0
	var before: float = p.current_hp
	var after := maxf(1.0, before - cost)
	p.current_hp = after
	p.hp_changed.emit(after, p.max_hp)
	return before - after

func _wrong_answer_text() -> String:
	if solutions.size() == 1:
		return "A resposta era %s." % str(solutions[0])
	var sol_strs: Array[String] = []
	for s in solutions:
		sol_strs.append(str(s))
	return "As soluções eram %s." % ", ".join(sol_strs)

func _current_quarter_index() -> int:
	var qm := get_node_or_null("/root/QuarterManager")
	if qm == null:
		return 0
	if is_instance_valid(target):
		return qm.get_quarter_index_at(target.global_position)
	var p := _find_player()
	if p != null and p is Node2D:
		return qm.get_quarter_index_at((p as Node2D).global_position)
	return 0

func _submit(text: String) -> void:
	if answered or not visible:
		return
	var value := text.strip_edges()
	if value == "":
		feedback.text = "Digite uma resposta."
		answer.grab_focus()
		return
	was_correct = false
	for sol in solutions:
		if _answers_match(value, sol):
			was_correct = true
			break
	if was_correct:
		answered = true
		var quarter_idx := _current_quarter_index()
		var knowledge_reward := quarter_idx + 1
		MetaShop.acquire().grant_knowledge(knowledge_reward)
		feedback.add_theme_color_override("font_color", Color("#8fe6a8"))
		if is_instance_valid(manager):
			manager.grant_mimic_boost()
			feedback.text = "Resposta certa! +%d Conhecimento e poder ×%.1f por %d s." % [knowledge_reward, WeaponManager.MIMIC_POWER_MULTIPLIER, int(WeaponManager.MIMIC_BOOST_DURATION)]
		else:
			feedback.text = "Resposta certa! +%d Conhecimento e bônus do quadrante Q%d." % [knowledge_reward, quarter_idx + 1]
		answer.editable = false
		action_button.text = Icons.with("arrow-right", "Continuar")
		action_button.grab_focus()
		return

	var hp_before := _current_hp()
	var final_attempt := hp_before - _current_error_cost() <= 1.0
	var lost := _apply_error_penalty()
	feedback.add_theme_color_override("font_color", Color("#ff8a8a"))
	if final_attempt:
		answered = true
		feedback.text = "Resposta incorreta. %s Você gastou sua última tentativa e saiu com 1 de vida." % _wrong_answer_text()
		_continue()
	else:
		var loss_text := "Você perdeu %d de vida." % int(round(lost)) if lost > 0.0 else "Você já está com 1 de vida."
		feedback.text = "Resposta incorreta. %s Próximo erro: %d de vida. Tentativas restantes: %d." % [loss_text, int(round(_current_error_cost())), _attempts_available()]
		answer.clear()
		answer.editable = true
		answer.grab_focus()
		action_button.text = Icons.with("rotate-ccw", "Tentar de novo")

func _on_action_pressed() -> void:
	if answered:
		_continue()
	else:
		_submit(answer.text)

func _continue() -> void:
	if not answered:
		return
	if not visible:
		return
	var reward := station_reward
	if is_instance_valid(target):
		target.queue_free()
	target = null
	manager = null
	station_reward = Callable()
	hide()
	# Restaura o estado anterior em vez de despausar sempre.
	get_tree().paused = _paused_before_open
	if was_correct and reward.is_valid():
		reward.call()
	if not was_correct and _demo_quarter >= 0 and _demo_problem_id >= 0 and has_node("/root/GameState"):
		var gs_re := get_node("/root/GameState")
		if gs_re.demo_mode:
			gs_re.requeue_demo_problem(_demo_quarter, _demo_problem_id)
	if was_correct and _demo_quarter >= 0 and has_node("/root/GameState"):
		var gs := get_node("/root/GameState")
		if gs.demo_mode and not gs.has_demo_problems(_demo_quarter):
			var ui := get_tree().get_first_node_in_group("ui")
			var next_q: int = int(gs.get_next_demo_quarter(_demo_quarter))
			if next_q < 0:
				if ui and ui.has_method("show_victory"):
					ui.show_victory()
			else:
				while QuarterManager.unlocked_quarters <= next_q:
					QuarterManager.unlock_next_quarter()
				if not gs.demo_boss_spawned[_demo_quarter]:
					gs.demo_boss_spawned[_demo_quarter] = true
					var spawner := get_tree().get_first_node_in_group("enemy_spawner")
					if spawner and spawner.has_method("spawn_demo_sector_boss"):
						spawner.spawn_demo_sector_boss(_demo_quarter)
				if ui and ui.has_method("show_boss_banner"):
					ui.show_boss_banner("shield-check", "Q%d COMPLETO!" % (_demo_quarter + 1),
						"Chefe do setor apareceu e Q%d foi liberado!" % (next_q + 1),
						Color("#6bc56a"))
	_demo_quarter = -1
	_demo_problem_id = -1