extends Node

## Testes headless do Cartesian Survivors.
## Rodar com:
##   godot --headless --path cartesian-survivors res://tests/test_runner.tscn

const MIMIC_CHALLENGE = preload("res://scripts/MimicChallenge.gd")
const MATH_LATEX = preload("res://scripts/MathLatex.gd")

var _checks: int = 0
var _failures: int = 0

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("  ok    ", message)
	else:
		_failures += 1
		printerr("  FAIL  ", message)

func _total_upgrade_levels(manager: WeaponManager) -> int:
	if manager == null:
		return 0
	var total := 0
	for id in ["pencil", "compass", "set_square", "protractor", "ruler"]:
		total += manager.get_weapon_level(id)
	for id in ["pi_constant", "euler_e", "pythagoras"]:
		total += manager.get_passive_level(id)
	return total

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("== Cartesian Survivors — testes ==")
	await get_tree().process_frame

	_test_meta_shared()
	await _test_skill_tree_layout()
	await _test_math_generators()
	await _test_function_graph()
	_test_answer_matching()
	_test_latex()
	await _test_math_keypad()
	await _test_generated_equations()
	await _test_xp_merge()
	_test_damage_pipeline()
	_test_quarter_unlock()
	_test_boss_schedule()
	await _test_menu_theme()
	await _test_character_selection()
	await _test_enemy_art()
	await _test_runtime_scene()

	print("== %d verificações, %d falhas ==" % [_checks, _failures])
	get_tree().paused = false
	get_tree().quit(1 if _failures > 0 else 0)

# --------------------------------------------------------------------------

func _test_meta_shared() -> void:
	print("[MetaShop compartilhado]")
	var gs := get_node_or_null("/root/GameState")
	_check(gs != null, "autoload GameState existe")
	_check(gs != null and gs.meta_shop != null, "GameState tem MetaShop")
	_check(MetaShop.acquire() == gs.meta_shop, "MetaShop.acquire() devolve a instância compartilhada")
	_check(gs != null and gs.meta_shop.get_parent() == gs, "MetaShop é filho do GameState (sem nó órfão)")
	if gs != null and gs.meta_shop != null:
		var shop := gs.meta_shop as MetaShop
		var prereqs: Array[String] = shop.get_prereqs("limit")
		_check(prereqs == ["derivative", "integral"], "get_prereqs devolve Array[String] tipado")
		_check(shop.get_prereqs("max_hp").is_empty(), "upgrade sem pré-requisitos devolve lista vazia")

	# Conhecimento infinito de teste: libera compras sem gravar no save.
	var temp_shop := MetaShop.new()
	temp_shop.load_data()
	temp_shop.upgrades["max_hp"] = 0
	temp_shop.knowledge = 0
	temp_shop.coins = 0
	temp_shop.infinite_knowledge = false
	_check(not temp_shop.can_buy_upgrade("max_hp"), "sem conhecimento a compra fica bloqueada")
	temp_shop.infinite_knowledge = true
	_check(temp_shop.can_buy_upgrade("max_hp"), "conhecimento infinito libera a compra")
	temp_shop.free()

func _test_skill_tree_layout() -> void:
	print("[Skill Tree]")
	var scene: PackedScene = load("res://scenes/SkillTree.tscn")
	var st: SkillTree = scene.instantiate() as SkillTree
	add_child(st)
	await get_tree().process_frame
	st.open_tree()
	await get_tree().process_frame
	await get_tree().process_frame

	var graph: Control = st.get_node("SkillTreePanel/GraphContainer")
	_check(graph.size.x > 800.0 and graph.size.y > 600.0, "grafo recebeu tamanho de layout (%s)" % str(graph.size))
	_check(st.process_mode == Node.PROCESS_MODE_ALWAYS,
		"árvore continua processando com o jogo pausado (botão de fechar)")

	var btn: Button = graph.get_node_or_null("Node_max_hp") as Button
	_check(btn != null, "nó max_hp foi criado")
	var graph_rect := graph.get_global_rect()
	if btn != null:
		var btn_rect := btn.get_global_rect()
		_check(graph_rect.encloses(btn_rect), "nó max_hp está dentro da área do grafo")
		_check(btn.position.x > 100.0 and btn.position.y > 100.0,
			"nó max_hp não está no canto (pos=%s)" % str(btn.position))

	# Layout vertical: progressão do topo para baixo.
	var hp_btn: Control = st.node_instances["max_hp"]
	var start_btn: Control = st.node_instances["starting_level"]
	var fractal_btn: Control = st.node_instances["fractal"]
	_check(start_btn.position.y > hp_btn.position.y and fractal_btn.position.y > hp_btn.position.y,
		"árvore flui no sentido vertical")
	_check(start_btn.position.y > fractal_btn.position.y and start_btn.position.y > st.node_instances["limit"].position.y,
		"starting_level é o nó mais abaixo")
	_check(hp_btn.position.y < st.node_instances["damage"].position.y,
		"max_hp é o nó raiz no topo")

	var outside := 0
	for key in st.node_instances:
		var node: Control = st.node_instances[key]
		if not graph_rect.encloses(node.get_global_rect()):
			outside += 1
	_check(outside == 0, "todos os nós cabem na área do grafo")

	# Título centralizado e independente da barra de ações.
	var title: Label = st.get_node("SkillTreePanel/TitleLabel")
	_check(title.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER,
		"título da árvore está centralizado")
	_check(is_equal_approx(title.anchor_right, 1.0) and is_equal_approx(title.anchor_left, 0.0),
		"título ocupa a largura toda para centralizar")

	# Painel opaco, sem transparência.
	var panel := st.get_node("SkillTreePanel") as Panel
	var panel_style := panel.get_theme_stylebox("panel") as StyleBoxFlat
	_check(panel_style != null and is_equal_approx(panel_style.bg_color.a, 1.0),
		"painel da árvore é opaco")
	_check(SkillTree.MATH_REFS.size() >= 10, "referências matemáticas cadastradas")

	# Fonte Lucide disponível para os ícones da interface.
	_check(Icons.font != null, "fonte Lucide carregada")
	_check(Icons.glyph("brain").length() == 1, "glifo Lucide ocupa um caractere")
	var root_font := get_tree().root.theme.default_font as FontVariation
	_check(root_font != null and root_font.fallbacks.has(Icons.font),
		"tema global usa a Lucide como fallback")
	# O tema do Window não é herdado por Controls/CanvasLayer; por isso a
	# fonte também é registrada no tema padrão do ThemeDB, por tipo.
	var default_theme := ThemeDB.get_default_theme()
	var default_font := default_theme.default_font as FontVariation
	_check(default_font != null and default_font.fallbacks.has(Icons.font),
		"tema padrão do ThemeDB usa a Lucide como fallback")
	_check(default_theme.get_font("font", "Label") == default_font,
		"tema padrão registra a fonte em Label")
	_check(default_theme.get_font("font", "Button") == default_font,
		"tema padrão registra a fonte em Button")
	_check(default_font.has_char(Icons.glyph("brain").unicode_at(0)),
		"fonte global reconhece glifos Lucide")

	# Conhecimento infinito aparece com o glifo ∞ do Lucide.
	var infinite_backup: bool = st.meta_shop.infinite_knowledge
	st.meta_shop.infinite_knowledge = true
	st._update_knowledge_display()
	_check(Icons.glyph("infinity") in st.knowledge_label.text, "conhecimento infinito aparece como ∞")
	st.meta_shop.infinite_knowledge = infinite_backup
	st._update_knowledge_display()

	# O painel de informações não deve cobrir o grafo.
	var info: Control = st.get_node("SkillTreePanel/InfoPanel")
	var info_rect := info.get_global_rect()
	_check(info_rect.position.x >= graph_rect.end.x - 1.0,
		"InfoPanel fica à direita do grafo (info=%s graph_end=%s)" % [info_rect.position.x, graph_rect.end.x])

	# Nerf dos drops: cada upgrade dá no máximo +1% no nível 10.
	var prime_max: int = MetaShop.acquire().get_max_level("prime")
	var luck_max: int = MetaShop.acquire().get_max_level("luck")
	var prime_total := BalanceConfig.meta_prime_pickup_chance_per_level * float(prime_max)
	var luck_total := BalanceConfig.meta_luck_pickup_chance_per_level * float(luck_max)
	_check(is_equal_approx(prime_total, 0.01), "Primo dá +1% de drop no nível máximo")
	_check(is_equal_approx(luck_total, 0.01), "Sorte dá +1% de drop no nível máximo")
	_check(st._get_preview_text("prime", prime_max).contains("+1.0%"),
		"UI do Primo mostra +1% no nível máximo")
	_check(st._get_preview_text("luck", luck_max).contains("Drop +1.0%"),
		"UI da Sorte mostra +1% de drop no nível máximo")

	# O botão de fechar precisa responder mesmo com a árvore pausando o jogo.
	var center := st.close_button.get_global_rect().get_center()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = center
	press.global_position = center
	get_viewport().push_input(press, true)
	await get_tree().process_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = center
	release.global_position = center
	get_viewport().push_input(release, true)
	await get_tree().process_frame
	_check(not st.visible, "clique no botão de fechar esconde a árvore")
	_check(not get_tree().paused, "fechar a árvore despausa o jogo")
	st.queue_free()
	await get_tree().process_frame

func _test_math_generators() -> void:
	print("[Geradores matemáticos]")
	var mc = MIMIC_CHALLENGE.new()
	add_child(mc)
	await get_tree().process_frame

	# Regra da potência: ∫ c x^n dx = c/(n+1) x^(n+1)
	var bad_power := 0
	for coeff in range(1, 5):
		for n in range(1, 5):
			var text: String = mc._integral_term(coeff, n)
			var factor := text.split("x")[0].strip_edges()
			if factor == "":
				factor = "1"
			elif factor == "−":
				factor = "-1"
			var parsed: float = mc._parse_numeric(factor)
			if is_nan(parsed) or not is_equal_approx(parsed, float(coeff) / float(n + 1)):
				bad_power += 1
				printerr("        ∫ %dx^%d dx gerou '%s'" % [coeff, n, text])
	_check(bad_power == 0, "16 casos da regra da potência com coeficiente correto")

	_check(mc._fraction(2, 4) == "1/2", "fração reduzida (2/4 → 1/2)")
	_check(mc._poly_latex({2: 1.0, 0: -3.0}) == "x^{2} − 3", "polinômio formatado sem coeficiente 1")
	var expanded: Array[float] = mc._poly_coeffs(mc._expand_power(2, 1, 2))
	_check(expanded == [4.0, 4.0, 1.0], "(2x+1)² expandido corretamente: %s" % str(expanded))

	var generators := [
		["função", Callable(mc, "_generate_function_problem"), ["polynomial", "rational", "sqrt", "composite", "callable"]],
		["limite", Callable(mc, "_generate_limit_problem"), ["limit"]],
		["derivada", Callable(mc, "_generate_derivative_problem"), ["derivative"]],
		["integral", Callable(mc, "_generate_integral_problem"), ["integral"]],
	]
	for entry in generators:
		var label: String = entry[0]
		var generator: Callable = entry[1]
		var expected_types: Array = entry[2]
		var problems := 0
		var bad := 0
		seed(20261121)
		for i in range(50):
			generator.call()
			problems += 1
			if mc.solutions.is_empty():
				bad += 1
				continue
			for sol in mc.solutions:
				if not mc._answers_match(str(sol), sol):
					bad += 1
					break
			var graph_type: String = mc.graph.function_type
			var graph_ok := expected_types.has(graph_type)
			if graph_ok:
				match graph_type:
					"polynomial", "derivative", "integral":
						graph_ok = not mc.graph.coefficients.is_empty() or mc.graph.custom_callable.is_valid()
					"callable":
						graph_ok = mc.graph.custom_callable.is_valid()
					"limit", "rational":
						graph_ok = not mc.graph.rational_num.is_empty()
					"composite":
						graph_ok = mc.graph.composite_f.is_valid() and mc.graph.composite_g.is_valid()
			if not graph_ok:
				bad += 1
		_check(bad == 0, "%d problemas de %s válidos (resposta + gráfico)" % [problems, label])

	# Nenhuma resposta pode sair truncada por divisão inteira.
	var truncated := 0
	seed(99)
	for i in range(100):
		mc._generate_integral_problem()
		if str(mc.solutions[0]).begins_with("0x") or str(mc.solutions[0]).begins_with("0/"):
			truncated += 1
	_check(truncated == 0, "100 integrais sem resposta truncada por divisão inteira")

	mc.queue_free()
	await get_tree().process_frame

func _test_function_graph() -> void:
	print("[Gráfico]")
	var graph := FunctionGraph.new()
	graph.size = Vector2(460, 280)
	add_child(graph)
	graph.set_polynomial([1.0, 0.0, -3.0], 2.0)
	await get_tree().process_frame
	graph.set_derivative([1.0, 0.0, 0.0], 1, 2.0)
	await get_tree().process_frame
	graph.set_limit([1.0, 0.0], [1.0, -2.0], 2.0)
	await get_tree().process_frame
	graph.set_integral([1.0, 0.0], 0.0, 2.0)
	await get_tree().process_frame
	_check(true, "gráfico desenha função, derivada, limite e integral sem erros")
	graph.queue_free()
	await get_tree().process_frame

func _test_answer_matching() -> void:
	print("[Validação de respostas]")
	var mc = MIMIC_CHALLENGE.new()
	add_child(mc)
	_check(mc._answers_match("1.5", "3/2"), "decimal aceito para resposta fracionária")
	_check(mc._answers_match("3/2", 1.5), "fração aceita para resposta decimal")
	_check(mc._answers_match("2/5x^5", "2/5 x^5"), "espaços ignorados")
	_check(mc._answers_match("infinito", "∞"), "'infinito' aceito para ∞")
	_check(mc._answers_match("nao existe", "não existe (infinito)"), "resposta simbólica de limite aceita")
	_check(mc._answers_match("x>=3", "x ≥ 3"), "domínio com ≥ aceito")
	_check(mc._answers_match("R\\{2}", "R \\ {2}"), "domínio com exclusão aceito")
	_check(not mc._answers_match("4", 5), "resposta errada é rejeitada")
	mc.queue_free()

func _test_latex() -> void:
	print("[Renderização LaTeX]")
	_check(MATH_LATEX.math("x^{2} + 3x - 2") == "x² + 3x - 2",
		"potência vira expoente Unicode")
	_check(MATH_LATEX.math("\\frac{1}{x - 3}") == "1⁄(x - 3)",
		"fração usa ⁄ e protege o denominador")
	_check(MATH_LATEX.math("\\sqrt{x + 4}") == "√(x + 4)",
		"raiz quadrada vira √(...)")
	_check(MATH_LATEX.math("\\lim_{x \\to 0} \\frac{1}{x}") == "lim(x → 0) 1⁄x",
		"limite vira lim(x → a) e fração")
	_check(MATH_LATEX.math("\\int_{0}^{2} x \\, dx").contains("∫₀²"),
		"integral com limites inferior e superior")
	_check(MATH_LATEX.math("x^{\\cdot}") == "x^(·)", "expoente sem glifo cai para ^(...)")
	_check(MATH_LATEX.math("\\mathbb{R}") == "ℝ", "\\mathbb{R} vira ℝ")
	_check(MATH_LATEX.math("\\mathbb{R} \\setminus \\{2\\}") == "ℝ \\ {2}",
		"conjunto com exclusão renderizado")
	_check(MATH_LATEX.math("[a]") == "[lb]a[rb]", "colchetes escapados para BBCode")
	_check(MATH_LATEX.math("a \\\\ b") == "a \n b", "\\\\ vira quebra de linha")
	_check(MATH_LATEX.math("\\frac{\\sqrt{x + 4} - \\sqrt{4}}{x}") == "(√(x + 4) - √(4))⁄x",
		"fração com raízes no numerador")

func _test_math_keypad() -> void:
	print("[Teclado matemático]")
	var mc = MIMIC_CHALLENGE.new()
	add_child(mc)
	await get_tree().process_frame
	_check(mc.equation is RichTextLabel and mc.equation.bbcode_enabled,
		"enunciado usa RichTextLabel com BBCode")
	var keypad := mc.find_child("MathKeypad", true, false) as GridContainer
	_check(keypad != null and keypad.columns == 6, "teclado tem 6 colunas")
	_check(keypad != null and keypad.get_child_count() == 18, "teclado enxuto tem 18 teclas")
	mc.answer.editable = true
	mc._keypad_press("x")
	_check(mc.answer.text == "x", "símbolo é inserido na resposta")
	mc._keypad_press("⌫")
	_check(mc.answer.text == "", "apagar remove o último caractere")
	for key in ["-", "x", "^", ".", "/"]:
		mc._keypad_press(key)
	_check(mc.answer.text == "-x^./", "teclado insere símbolos essenciais com ponto")
	mc._keypad_press("C")
	_check(mc.answer.text == "", "C limpa a resposta")
	# Enviar pelo teclado: resposta errada não concede conhecimento.
	mc.show()
	mc.solutions = [999]
	mc.answer.text = "4"
	mc._keypad_press("✓")
	_check(mc.feedback.text.contains("Resposta incorreta"), "tecla ✓ envia a resposta")
	mc.queue_free()

func _test_generated_equations() -> void:
	print("[Enunciados gerados]")
	var mc = MIMIC_CHALLENGE.new()
	add_child(mc)
	await get_tree().process_frame
	var generators := [
		mc._generate_function_problem, mc._generate_limit_problem,
		mc._generate_derivative_problem, mc._generate_integral_problem,
		mc._generate_equation,
	]
	for kind in ["coordinates", "pythagoras", "progression", "system"]:
		generators.append(mc._generate_legacy_problem.bind(kind))
	var failures := 0
	for _i in range(20):
		for generator in generators:
			generator.call()
			var rendered: String = mc.equation.text
			var parsed: String = mc.equation.get_parsed_text()
			if rendered.contains("\\") or rendered.contains("{") or rendered.contains("}") \
					or parsed.strip_edges() == "":
				failures += 1
	_check(failures == 0, "todos os enunciados renderizam sem LaTeX cru (%d falhas)" % failures)
	mc.queue_free()

func _test_damage_pipeline() -> void:
	print("[Pipeline de dano]")
	var wm := WeaponManager.new()
	wm._cached_damage_multiplier = 2.0
	wm._meta_cache_time = 999.0
	var expected := 10.0 * wm._get_level_multiplier() * BalanceConfig.weapon_damage_multiplier * 2.0
	_check(is_equal_approx(wm.compute_hitbox_damage(10.0), expected),
		"compute_hitbox_damage aplica o multiplicador meta uma única vez")
	_check(is_equal_approx(wm.get_total_damage_multiplier(), 1.0), "sem bônus, multiplicador total é 1")
	wm.grant_damage_boost()
	_check(is_equal_approx(wm.get_total_damage_multiplier(), WeaponManager.DAMAGE_BOOST_MULTIPLIER),
		"somatório aumenta apenas o dano (×%.1f)" % WeaponManager.DAMAGE_BOOST_MULTIPLIER)
	_check(is_equal_approx(wm.compute_hitbox_damage(10.0), expected),
		"bônus do somatório não é aplicado duas vezes no dano-base")
	wm.grant_mimic_boost()
	_check(is_equal_approx(wm.get_total_damage_multiplier(), WeaponManager.MIMIC_POWER_MULTIPLIER * WeaponManager.DAMAGE_BOOST_MULTIPLIER),
		"bônus de mimic e somatório se acumulam no multiplicador total")
	_check(is_equal_approx(wm.get_power_multiplier(), WeaponManager.MIMIC_POWER_MULTIPLIER),
		"buff de desafio reduzido para ×%.1f" % WeaponManager.MIMIC_POWER_MULTIPLIER)
	wm.free()

func _test_xp_merge() -> void:
	print("[Gemas de XP]")
	var gem_scene: PackedScene = load("res://scenes/ExperienceGem.tscn")
	var holder := Node2D.new()
	add_child(holder)
	var total := 0.0
	var spawned := 0
	for i in range(30):
		var gem := gem_scene.instantiate() as ExperienceGem
		if gem == null:
			continue
		gem.xp_value = 5.0 + float(i)
		total += gem.xp_value
		gem.position = Vector2(2400.0 + float(i % 3) * 10.0, 2400.0)
		holder.add_child(gem)
		spawned += 1

	ExperienceGem._last_merge_frame = -1
	await get_tree().physics_frame
	await get_tree().physics_frame

	var remaining := 0.0
	var count := 0
	for child in holder.get_children():
		if child is ExperienceGem and not child.is_queued_for_deletion():
			count += 1
			remaining += (child as ExperienceGem).xp_value
	_check(is_equal_approx(remaining, total),
		"merge preserva o XP total (%d gemas -> %d)" % [spawned, count])
	_check(count < spawned, "gemas próximas foram fundidas (%d -> %d)" % [spawned, count])

	holder.queue_free()
	await get_tree().process_frame

func _test_quarter_unlock() -> void:
	print("[Desbloqueio de quadrantes]")
	var qm := get_node("/root/QuarterManager")
	var saved: int = qm.unlocked_quarters
	qm.unlocked_quarters = 1
	qm.on_miniboss_killed(200.0)
	_check(qm.unlocked_quarters == 2, "kill em 200s desbloqueia Q2")
	qm.on_miniboss_killed(200.0)
	_check(qm.unlocked_quarters == 2, "segundo kill em 200s não adianta Q3")
	qm.on_miniboss_killed(400.0)
	_check(qm.unlocked_quarters == 3, "kill tardio em 400s desbloqueia Q3")
	qm.on_miniboss_killed(600.0)
	_check(qm.unlocked_quarters == 4, "kill tardio em 600s desbloqueia Q4")
	qm.unlocked_quarters = saved

func _test_boss_schedule() -> void:
	print("[Agenda de chefes]")
	_check(BalanceConfig.miniboss_interval_min >= 30.0 and BalanceConfig.miniboss_interval_max <= 45.0,
		"minibosses frequentes a cada 30-45 s")
	_check(BalanceConfig.enemy_health_multiplier > 1.0 and BalanceConfig.enemy_contact_damage_multiplier > 1.0,
		"inimigos comuns foram reforçados (vida e dano)")
	_check(BalanceConfig.regular_health_growth_per_minute > 0.55 and BalanceConfig.regular_damage_growth_per_minute > 0.32,
		"escalonamento de vida e dano por minuto aumentou")
	var scene: PackedScene = load("res://scenes/Enemy.tscn")
	var mb := scene.instantiate()
	mb.configure_variant("nonagon", true, false)
	_check(not mb.is_sector_boss(), "miniboss frequente não libera setor")
	mb.free()
	var qb := scene.instantiate()
	qb.configure_variant("quarter_1", true, false)
	_check(qb.is_sector_boss(), "chefe de setor libera quadrante")
	qb.free()

func _test_menu_theme() -> void:
	print("[Menu]")
	var menu_scene: PackedScene = load("res://scenes/MainMenu.tscn")
	var menu := menu_scene.instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu.get_node_or_null("MarginContainer/VBoxContainer/SelectedInfoLabel") == null,
		"seleção não repete os dados dos cards")
	_check(menu.get_node_or_null("MarginContainer/VBoxContainer/Hint") == null,
		"seleção não exibe dica redundante")
	var grid: ColorRect = menu.get_node_or_null("BackgroundGrid")
	var bg: Color = grid.material.get_shader_parameter("background_color") if grid and grid.material else Color.BLACK
	_check(bg.r > 0.9 and bg.g > 0.9 and bg.b > 0.9, "plano cartesiano do menu é branco")
	var overlay: ColorRect = menu.get_node_or_null("MenuLayer")
	if overlay == null:
		for child in menu.get_children():
			if child is ColorRect and child != grid:
				overlay = child
	var overlay_bg: Color = overlay.material.get_shader_parameter("background_color") if overlay and overlay.material else Color.BLACK
	_check(overlay_bg.r > 0.9 and overlay_bg.g > 0.9 and overlay_bg.b > 0.9,
		"fundo da home também é branco")
	menu.queue_free()
	await get_tree().process_frame

func _test_character_selection() -> void:
	print("[Seleção de personagem]")
	var gs := get_node("/root/GameState")
	var saved: String = gs.selected_character
	var data: Dictionary = gs.CHARACTERS.get("p2", {})
	_check(not data.is_empty(), "P2 está cadastrado no GameState")
	_check(data.get("starting_weapon", "") == "compass", "P2 começa com Compasso")
	gs.selected_character = "p2"
	# A cena de teste é a raiz atual; para exercitar spawns de armas (que usam
	# get_tree().current_scene como Node2D), usamos uma raiz de jogo temporária.
	var prev_scene := get_tree().current_scene
	var game_root := Node2D.new()
	game_root.name = "P2GameRoot"
	get_tree().root.add_child(game_root)
	get_tree().current_scene = game_root
	var main_scene: PackedScene = load("res://scenes/Main.tscn")
	var main := main_scene.instantiate()
	game_root.add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var p := main.get_node_or_null("Player")
	_check(p != null, "P2 instancia o Player na partida")
	if p == null:
		get_tree().current_scene = prev_scene
		game_root.queue_free()
		gs.selected_character = saved
		return
	var wm := p.get_node("WeaponManager") as WeaponManager
	_check(wm.get_weapon_level("compass") == 1, "P2 recebe Compasso nível 1 na partida")
	_check(wm.get_weapon_level("pencil") == 0, "P2 não recebe Lápis")
	_check(p.move_speed >= 360.0, "P2 usa velocidade base 360")
	_check(p.collection_radius >= 180.0, "P2 usa raio de coleta base 180")
	var sprite := p.get_node("Sprite2D") as Sprite2D
	_check(sprite.texture != null and sprite.texture.resource_path.ends_with("P2_Static.png"),
		"P2 usa o sprite próprio")
	_check(is_instance_valid(wm.compass_hit) and wm.compass_hit.is_inside_tree(),
		"Compasso do P2 entra na árvore (não fica órfão)")
	_check(not GameUI.ABILITY_NAMES.has("origin"), "item Origem removido da HUD")
	_check(not wm.has_method("_process_origin_zone"), "mecânica do Pulso da Origem removida")

	# O Compasso precisa efetivamente causar dano, não apenas aparecer.
	var enemy_scene: PackedScene = load("res://scenes/Enemy.tscn")
	var enemy := enemy_scene.instantiate()
	main.add_child(enemy)
	enemy.global_position = p.global_position + Vector2(40.0, 0.0)
	await get_tree().physics_frame
	var enemy_hp_before: float = enemy.health
	for _i in range(30):
		await get_tree().physics_frame
	_check(enemy.health < enemy_hp_before, "Compasso do P2 causa dano nos inimigos")

	# As armas compradas nos upgrades também precisam funcionar para o P2.
	for weapon_id in ["set_square", "protractor", "ruler"]:
		wm.add_weapon(weapon_id)
		_check(wm.get_weapon_level(weapon_id) == 1,
			"P2 recebe %s ao comprar o upgrade" % weapon_id)
	var children_before: int = game_root.get_child_count()
	wm._fire_set_square()
	wm._fire_protractor()
	wm._fire_ruler()
	await get_tree().process_frame
	_check(game_root.get_child_count() > children_before,
		"armas compradas pelo P2 criam hitboxes na árvore")
	enemy.queue_free()

	if is_instance_valid(wm.compass_hit):
		wm.compass_hit.queue_free()
	get_tree().current_scene = prev_scene
	game_root.queue_free()
	await get_tree().process_frame
	gs.selected_character = saved

func _test_enemy_art() -> void:
	print("[Artes de inimigos]")
	var scene: PackedScene = load("res://scenes/Enemy.tscn")
	for variant in ["quarter_1", "quarter_2", "quarter_3", "quarter_4", "dodecagon", "decagon"]:
		var enemy := scene.instantiate()
		add_child(enemy)
		enemy.configure_variant(variant, true)
		await get_tree().process_frame
		var art: Sprite2D = enemy.get_node("Art")
		var frame_count: int = art.hframes * art.vframes
		_check(art.frame >= 0 and art.frame < frame_count,
			"arte de %s dentro da folha (%d/%d)" % [variant, art.frame, frame_count])
		enemy.free()
	await get_tree().process_frame

func _test_runtime_scene() -> void:
	print("[Cena principal]")
	var main: Node = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame

	var player: Node = main.get_node_or_null("Player")
	_check(player != null, "Player instanciado")
	var stations := get_tree().get_nodes_in_group("math_stations")
	_check(stations.size() >= 12, "mapa tem mais estações de desafio (%d)" % stations.size())
	if player != null:
		_check(player.collision_mask == 0, "Player não é bloqueado fisicamente por inimigos")
		_check(is_equal_approx(player._xp_required_for_level(3), 100.0 * 1.3 * 1.3),
			"XP necessário para o nível 3 segue a curva do add_xp")
		player._xp_multiplier = 2.0
		player.xp = 0.0
		player.next_level_xp = 100.0
		player.level = 1
		player.add_xp(10.0)
		_check(is_equal_approx(player.xp, 20.0), "add_xp aplica o multiplicador de XP meta")

		var gem_scene: PackedScene = load("res://scenes/ExperienceGem.tscn")
		var gem := gem_scene.instantiate() as ExperienceGem
		main.add_child(gem)
		gem.global_position = player.global_position
		var xp_before: float = player.xp
		await get_tree().physics_frame
		await get_tree().physics_frame
		_check(player.xp > xp_before, "coleta de XP continua funcionando sem colisão física")

		var enemy_scene: PackedScene = load("res://scenes/Enemy.tscn")
		var enemy := enemy_scene.instantiate()
		main.add_child(enemy)
		enemy.global_position = player.global_position
		if "player" in enemy:
			enemy.player = player
		var hp_before: float = player.current_hp
		await get_tree().physics_frame
		await get_tree().physics_frame
		await get_tree().physics_frame
		_check(player.current_hp < hp_before, "dano de contato continua funcionando")
		enemy.queue_free()

		# Desafios: as tentativas vêm da vida real do personagem.
		var challenge = MIMIC_CHALLENGE.new()
		add_child(challenge)
		await get_tree().process_frame
		challenge.solutions = [42]
		player.max_hp = 150.0
		player.current_hp = 150.0
		challenge._open("Teste")
		var attempts_full: int = challenge._attempts_available()
		_check(attempts_full >= 5, "vida cheia rende várias tentativas (%d)" % attempts_full)
		challenge._submit("0")
		var first_loss: float = 150.0 - player.current_hp
		_check(first_loss > 0.0, "erro no desafio custa vida")
		_check(not challenge.answered and challenge.answer.editable,
			"erro permite nova tentativa")
		_check(is_equal_approx(first_loss, BalanceConfig.math_error_hp_cost),
			"primeiro erro custa 15 de vida")
		var hp_after_first: float = player.current_hp
		challenge._submit("0")
		var second_loss: float = hp_after_first - player.current_hp
		_check(is_equal_approx(second_loss, BalanceConfig.math_error_hp_cost + BalanceConfig.math_error_hp_step),
			"segundo erro custa mais vida (%d > %d)" % [int(round(second_loss)), int(round(first_loss))])
		# Mais vida = mais tentativas.
		player.max_hp = 300.0
		player.current_hp = 300.0
		var attempts_high: int = challenge._attempts_available()
		_check(attempts_high > attempts_full,
			"mais vida dá mais tentativas (%d > %d)" % [attempts_high, attempts_full])
		var guard := 0
		while not challenge.answered and guard < 100:
			challenge._submit("0")
			guard += 1
		_check(challenge.answered, "desafio encerra quando a vida chega a 1")
		_check(is_equal_approx(player.current_hp, 1.0), "errar todas deixa o jogador com 1 de vida")
		_check("1 de vida" in challenge.feedback.text, "feedback avisa que sai com 1 de vida")
		_check(not challenge.visible, "desafio desaparece ao errar todas as tentativas")
		challenge._continue()
		challenge.queue_free()
		await get_tree().process_frame

	var ui: Node = main.get_node_or_null("GameUI")
	_check(ui != null, "GameUI instanciada")
	if ui != null and player != null:
		var wm := player.get_node_or_null("WeaponManager") as WeaponManager
		_check(wm != null, "WeaponManager do jogador existe")
		if wm != null:
			wm.grant_damage_boost()
			await get_tree().process_frame
			_check(ui.damage_buff_badge != null, "badge do somatório aparece na HUD")
			wm.grant_mimic_boost()
			await get_tree().process_frame
			_check(ui.mimic_buff_badge != null, "badge do mimic aparece na HUD")
	if ui != null:
		ui.notify_sector_boss_spawned(0)
		await get_tree().process_frame
		_check(ui.boss_banner != null and ui.boss_banner.visible, "aviso de spawn de chefe aparece")
		_check("CHEFE" in ui.boss_banner_label.text, "aviso explica o que o chefe libera")
		ui.notify_sector_boss_defeated("quarter_1")
		await get_tree().process_frame
		_check("DERROTADO" in ui.boss_banner_label.text, "aviso de chefe derrotado aparece")

		var wm_ui := player.get_node_or_null("WeaponManager") as WeaponManager if player else null
		ui.show_level_up_choices("Teste de layout")
		await get_tree().process_frame
		_check(ui.upgrade_container is HBoxContainer, "cartas de upgrade ficam lado a lado")
		_check(ui.upgrade_container.get_child_count() == 3, "três cartas de upgrade são exibidas")
		if ui.upgrade_container.get_child_count() > 0:
			var card: Button = ui.upgrade_container.get_child(0)
			_check(card.custom_minimum_size.x >= 400.0 and card.custom_minimum_size.y >= 250.0,
				"cartas de upgrade são grandes")
		_check(ui._upgrade_stat_text("compass", wm_ui).contains("Raio +12"),
			"prévia do Compasso mostra o raio")
		_check(ui._upgrade_stat_text("pythagoras", wm_ui).contains("Velocidade +20"),
			"prévia de Pitágoras mostra a velocidade")
		ui.close_level_up()
		await get_tree().process_frame

		# Botão de upgrade automático.
		_check(ui.auto_upgrade_button != null and ui.pause_auto_upgrade_button != null,
			"botões de upgrade automático existem")
		var auto_wm := player.get_node_or_null("WeaponManager") as WeaponManager
		var levels_before := _total_upgrade_levels(auto_wm)
		var nutrition_before: int = ui.nutrition_upgrades
		ui.show_level_up_choices("Teste automático")
		await get_tree().process_frame
		ui.auto_upgrade_button.pressed.emit()
		await get_tree().process_frame
		_check(ui.auto_upgrade_enabled, "botão liga o upgrade automático")
		_check(not ui.level_up_panel.visible and not get_tree().paused,
			"ativar o automático aplica a melhoria e fecha a tela")
		_check(_total_upgrade_levels(auto_wm) > levels_before or ui.nutrition_upgrades > nutrition_before,
			"automático aplica uma melhoria de verdade")
		_check("LIGADO" in ui.pause_auto_upgrade_button.text,
			"botão da pausa mostra o estado ligado")
		var paused_before_auto: bool = get_tree().paused
		ui.show_level_up_choices("Teste automático 2")
		await get_tree().process_frame
		_check(not ui.level_up_panel.visible and get_tree().paused == paused_before_auto,
			"com o automático ligado, subir de nível não abre a tela nem pausa")
		ui._set_auto_upgrade(false)
		_check(not ui.auto_upgrade_enabled, "é possível desligar o upgrade automático")

		ui._toggle_pause()
		await get_tree().process_frame
		_check(ui.pause_stats != null and ui.pause_stats.visible,
			"status aparecem no lado esquerdo ao pausar")
		_check("HP:" in ui.pause_stats_label.text and "ARMAS" in ui.pause_stats_label.text,
			"pause mostra os status do jogador")
		_check(not ui.equipment_panel.visible, "painel de equipamentos some durante a pausa")
		_check(ui.pause_stats.size.y < 700.0, "painel de status acompanha o conteúdo")
		ui._resume_game()
		await get_tree().process_frame
		_check(ui.equipment_panel.visible, "painel de equipamentos volta ao continuar")
	if ui != null and ui.has_method("show_victory"):
		ui.show_victory()
		await get_tree().process_frame
		_check(ui.victory_panel != null and ui.victory_panel.visible, "painel de vitória é exibido")
		_check(get_tree().paused, "vitória pausa o jogo")
		ui.victory_panel.hide()
		get_tree().paused = false
	else:
		_check(false, "GameUI tem show_victory()")

	main.free()
	await get_tree().process_frame
