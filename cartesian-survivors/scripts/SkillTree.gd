class_name SkillTree extends Control

# --- Upgrade Node Positions on Cartesian Grid ---
# Layout vertical: o nó raiz fica no topo e cada ramo desce uma linha por
# etapa de progressão, da esquerda para a direita dentro da mesma linha.
const NODE_POSITIONS := {
	# Linha 0 — raízes
	"max_hp":        Vector2i(0, 0),
	"area_radius":   Vector2i(-2, 0),

	# Linha 1 — primeiro nível dos ramos
	"damage":        Vector2i(-2, 1),
	"speed":         Vector2i(-1, 1),
	"magnet":        Vector2i(0, 1),
	"cooldown":      Vector2i(1, 1),
	"integral":      Vector2i(2, 1),

	# Linha 2
	"symmetry":           Vector2i(-2, 2),
	"projectile_pierce":  Vector2i(-1, 2),
	"vector":             Vector2i(0, 2),
	"derivative":         Vector2i(1, 2),
	"prime":              Vector2i(2, 2),

	# Linha 3
	"fractal":       Vector2i(-2, 3),
	"matrix":        Vector2i(0, 3),
	"limit":         Vector2i(1, 3),
	"luck":          Vector2i(2, 3),

	# Linha 4 — fim da árvore
	"starting_level": Vector2i(1, 4),
}

# Edges: from -> [to]
const EDGES := {
	"damage":     ["symmetry", "projectile_pierce"],
	"speed":      ["vector"],
	"cooldown":   ["derivative"],
	"integral":   ["prime", "limit"],
	"derivative": ["limit"],
	"symmetry":   ["fractal"],
	"vector":     ["matrix"],
	"prime":      ["luck"],
	"limit":      ["starting_level"],
}

const GRID_COLUMN_SPACING := 180.0
const GRID_ROW_SPACING := 170.0
const NODE_RADIUS := 28.0
const EDGE_WIDTH := 3.0

@onready var shop_panel: Control = $SkillTreePanel
@onready var graph_container: Control = $SkillTreePanel/GraphContainer
@onready var info_panel: VBoxContainer = $SkillTreePanel/InfoPanel
@onready var title_label: Label = $SkillTreePanel/TitleLabel
@onready var knowledge_label: Label = $SkillTreePanel/TopBar/KnowledgeLabel
@onready var close_button: Button = $SkillTreePanel/TopBar/CloseButton

var meta_shop: MetaShop
var node_instances: Dictionary = {}
var edge_lines: Dictionary = {}
var hovered_node: String = ""
var _graph_built: bool = false
var _grid_mid := Vector2.ZERO
var _grid_mid_ready := false

const UPGRADE_INFO := {
	"max_hp": {
		"title": "Vida Máxima",
		"desc": "Aumenta sua vida máxima em 5% por nível.",
		"math": "HP_final = HP_base × (1 + 0.05 × nível)",
		"icon_idx": 0,
		"category": "core"
	},
	"damage": {
		"title": "Dano Global",
		"desc": "Aumenta o dano de todas as armas em 5% por nível.",
		"math": "Dano_final = Dano_base × (1 + 0.05 × nível)",
		"icon_idx": 1,
		"category": "core"
	},
	"speed": {
		"title": "Velocidade",
		"desc": "Aumenta a velocidade de movimento em 2,5% por nível.",
		"math": "Vel_final = Vel_base × (1 + 0.025 × nível)",
		"icon_idx": 2,
		"category": "core"
	},
	"magnet": {
		"title": "Raio de Coleta",
		"desc": "Aumenta o alcance de coleta de XP em 14 unidades por nível.",
		"math": "Raio_final = Raio_base + 14 × nível",
		"icon_idx": 3,
		"category": "core"
	},
	"cooldown": {
		"title": "Redução de Recarga",
		"desc": "Reduz o tempo de recarga das armas em 3% por nível (mínimo 50%).",
		"math": "Recarga_final = max(0.5, 1 - 0.03 × nível)",
		"icon_idx": 4,
		"category": "core"
	},
	"derivative": {
		"title": "Derivada",
		"desc": "Reduz ainda mais a recarga das armas em 2% por nível. Requer: Redução de Recarga.",
		"math": "Recarga × max(0.5, 1 - 0.02 × nível)",
		"icon_idx": 5,
		"category": "calculus"
	},
	"integral": {
		"title": "Integral",
		"desc": "Aumenta o ganho de XP em 2,5% por nível. Acumula área sob a curva do tempo.",
		"math": "XP_final = XP_base × (1 + 0.025 × nível)",
		"icon_idx": 6,
		"category": "calculus"
	},
	"limit": {
		"title": "Limite",
		"desc": "Limita a taxa de spawn de inimigos em 3% por nível. Requer: Derivada + Integral.",
		"math": "Spawn_rate × max(0.5, 1 - 0.03 × nível)",
		"icon_idx": 7,
		"category": "calculus"
	},
	"symmetry": {
		"title": "Simetria",
		"desc": "Projéteis ricocheteiam +1 vez por nível. Requer: Dano Global.",
		"math": "Ricocheteios = nível",
		"icon_idx": 8,
		"category": "geometry"
	},
	"fractal": {
		"title": "Fractal",
		"desc": "Reduz HP de chefes/minichefes em 2% por nível. Requer: Simetria.",
		"math": "HP_chefe × (1 - 0.02 × nível)",
		"icon_idx": 9,
		"category": "geometry"
	},
	"vector": {
		"title": "Vetor",
		"desc": "Aumenta a velocidade em +0,6% por nível. Requer: Velocidade.",
		"math": "Vel × (1 + 0.006 × nível)",
		"icon_idx": 10,
		"category": "algebra"
	},
	"matrix": {
		"title": "Matriz",
		"desc": "Projéteis extras a cada 4 níveis de arma. Requer: Vetor.",
		"math": "Projéteis_extra = floor(nível_arma / 4) × nível",
		"icon_idx": 11,
		"category": "algebra"
	},
	"prime": {
		"title": "Primo",
		"desc": "Aumenta chance de drop de itens matemáticos em 0,1% por nível (máx. 1%). Requer: Integral.",
		"math": "Chance_drop += 0.1% × nível",
		"icon_idx": 12,
		"category": "number_theory"
	},
	"projectile_pierce": {
		"title": "Perfuração",
		"desc": "Projéteis atravessam +1 inimigo a cada 3 níveis. Requer: Dano Global.",
		"math": "Perfuração_extra = floor(nível / 3)",
		"icon_idx": 13,
		"category": "utility"
	},
	"area_radius": {
		"title": "Raio de Área",
		"desc": "Aumenta o raio de efeito de área (Compasso, Transferidor, Esquadro) em 3% por nível.",
		"math": "Raio_área × (1 + 0.03 × nível)",
		"icon_idx": 14,
		"category": "utility"
	},
	"luck": {
		"title": "Sorte",
		"desc": "Aumenta chance de itens matemáticos em 0,1% (máx. 1%) e qualidade de mimics em 0,6% por nível. Requer: Primo.",
		"math": "Drop_math += 0.1% × nível; Qualidade_mimic += 0.6% × nível",
		"icon_idx": 15,
		"category": "number_theory"
	},
	"starting_level": {
		"title": "Início Avançado",
		"desc": "Começa a partida no nível 2/3/4. Requer: Limite.",
		"math": "Nível_inicial = 1 + nível",
		"icon_idx": 16,
		"category": "qol"
	},
}

## Referências matemáticas exibidas no painel de informações.
const MATH_REFS := {
	"max_hp": "Fibonacci — a sequência cresce somando os dois termos anteriores.",
	"damage": "Newton e Leibniz — o cálculo nasceu para medir variações.",
	"speed": "Galileu — v = Δs/Δt: a velocidade é a derivada do espaço.",
	"magnet": "Gauss — o fluxo de um campo através de uma superfície.",
	"cooldown": "Leibniz — a notação dy/dx para taxas instantâneas.",
	"derivative": "Newton — a derivada mede a taxa de variação instantânea.",
	"integral": "Riemann — a integral soma infinitos retângulos sob a curva.",
	"limit": "Cauchy e Weierstrass — o limite formaliza o “tender a”.",
	"symmetry": "Noether — simetrias estão ligadas a leis de conservação.",
	"fractal": "Mandelbrot — “nuvens não são esferas”: a geometria fractal.",
	"vector": "Pitágoras — |v|² = x² + y².",
	"matrix": "Cayley — matrizes organizam transformações lineares.",
	"prime": "Euclides — existem infinitos números primos.",
	"projectile_pierce": "Descartes — cada ponto do plano é um par ordenado.",
	"area_radius": "Arquimedes — a área do círculo é πr².",
	"luck": "Pascal e Fermat — nasce o cálculo de probabilidades.",
	"starting_level": "Euler — e^{iπ} + 1 = 0, a identidade mais elegante.",
}

const DEFAULT_MATH_QUOTE := "“A matemática é o alfabeto com que Deus escreveu o universo.” — Galileu Galilei"

func _ready() -> void:
	meta_shop = MetaShop.acquire()
	theme = Icons.ui_theme

	# A árvore pausa o jogo ao abrir; sem PROCESS_MODE_ALWAYS os próprios
	# botões (inclusive o de fechar) ficariam congelados junto com a cena.
	process_mode = Node.PROCESS_MODE_ALWAYS

	title_label.text = Icons.around("brain-circuit", "ÁRVORE DE HABILIDADES CARTESIANA")
	close_button.text = Icons.with("x", "Fechar")
	close_button.pressed.connect(close_tree)
	graph_container.resized.connect(_on_graph_resized)
	_update_knowledge_display()
	hide()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			close_tree()
			get_viewport().set_input_as_handled()
		KEY_F9:
			meta_shop.infinite_knowledge = not meta_shop.infinite_knowledge
			_update_knowledge_display()
			_update_all_nodes()
			if hovered_node:
				_show_info_panel(hovered_node)
			get_viewport().set_input_as_handled()

## O grafo só pode ser construído depois que o layout definiu o tamanho do
## container. Construir no _ready deixava todos os nós empilhados no canto
## superior esquerdo (size ainda era 0x0).
func _on_graph_resized() -> void:
	if _graph_built:
		_apply_positions()

func _apply_positions() -> void:
	for key in node_instances:
		var btn: Button = node_instances[key]
		btn.position = _grid_to_local(NODE_POSITIONS[key]) - Vector2(NODE_RADIUS, NODE_RADIUS)
	for edge_key in edge_lines:
		var parts := String(edge_key).split("->")
		if parts.size() != 2:
			continue
		var line: Line2D = edge_lines[edge_key]
		line.points = PackedVector2Array([
			_grid_to_local(NODE_POSITIONS[parts[0]]),
			_grid_to_local(NODE_POSITIONS[parts[1]]),
		])

func _build_graph() -> void:
	if _graph_built:
		return
	# Draw edges first (behind nodes)
	for from_key in EDGES:
		for to_key in EDGES[from_key]:
			_draw_edge(from_key, to_key)

	# Create node buttons
	for key in NODE_POSITIONS:
		_create_node_button(key)

	_graph_built = true
	_apply_positions()

func _draw_edge(from_key: String, to_key: String) -> void:
	var from_pos := _grid_to_local(NODE_POSITIONS[from_key])
	var to_pos := _grid_to_local(NODE_POSITIONS[to_key])

	var line := Line2D.new()
	line.width = EDGE_WIDTH
	line.default_color = Color(0.4, 0.45, 0.55, 0.6)
	line.points = PackedVector2Array([from_pos, to_pos])
	line.z_index = -1
	graph_container.add_child(line)
	edge_lines["%s->%s" % [from_key, to_key]] = line

func _create_node_button(key: String) -> void:
	var _info: Dictionary = UPGRADE_INFO[key]
	var pos: Vector2 = _grid_to_local(NODE_POSITIONS[key])

	var btn: Button = Button.new()
	btn.name = "Node_%s" % key
	btn.custom_minimum_size = Vector2(NODE_RADIUS * 2, NODE_RADIUS * 2)
	btn.position = pos - Vector2(NODE_RADIUS, NODE_RADIUS)
	btn.focus_mode = Control.FOCUS_NONE
	btn.tooltip_text = ""
	btn.z_index = 1

	var lvl: int = meta_shop.upgrades.get(key, 0)
	var max_lvl: int = meta_shop.get_max_level(key)
	var unlocked: bool = meta_shop.is_unlocked(key)
	var can_buy: bool = meta_shop.can_buy_upgrade(key)

	_update_node_visual(btn, key, lvl, max_lvl, unlocked, can_buy)

	btn.mouse_entered.connect(func(): _on_node_hover(key))
	btn.mouse_exited.connect(func(): _on_node_unhover())
	btn.pressed.connect(func(): _on_node_pressed(key))

	graph_container.add_child(btn)
	node_instances[key] = btn

func _grid_to_local(grid_pos: Vector2i) -> Vector2:
	var center := graph_container.size * 0.5
	var mid := _grid_center()
	return center + Vector2(
		(grid_pos.x - mid.x) * GRID_COLUMN_SPACING,
		(grid_pos.y - mid.y) * GRID_ROW_SPACING)

## Centro real do conjunto de nós, para centralizar o layout vertical no
## container (as coordenadas de grade não são simétricas em torno de zero).
func _grid_center() -> Vector2:
	if _grid_mid_ready:
		return _grid_mid
	var min_x := 9999
	var max_x := -9999
	var min_y := 9999
	var max_y := -9999
	for key in NODE_POSITIONS:
		var p: Vector2i = NODE_POSITIONS[key]
		min_x = mini(min_x, p.x)
		max_x = maxi(max_x, p.x)
		min_y = mini(min_y, p.y)
		max_y = maxi(max_y, p.y)
	_grid_mid = Vector2((min_x + max_x) * 0.5, (min_y + max_y) * 0.5)
	_grid_mid_ready = true
	return _grid_mid

func _update_node_visual(btn: Button, key: String, lvl: int, max_lvl: int, unlocked: bool, can_buy: bool) -> void:
	var info: Dictionary = UPGRADE_INFO[key]
	var category_colors: Dictionary = {
		"core": Color(0.2, 0.6, 0.4),
		"calculus": Color(0.6, 0.3, 0.7),
		"geometry": Color(0.8, 0.5, 0.2),
		"algebra": Color(0.3, 0.5, 0.8),
		"number_theory": Color(0.7, 0.2, 0.6),
		"utility": Color(0.5, 0.7, 0.3),
		"qol": Color(0.4, 0.4, 0.6),
	}
	var cat_color: Color = category_colors.get(info.category, Color(0.4, 0.4, 0.5))

	var style := StyleBoxFlat.new()
	style.corner_radius_top_left = NODE_RADIUS
	style.corner_radius_top_right = NODE_RADIUS
	style.corner_radius_bottom_right = NODE_RADIUS
	style.corner_radius_bottom_left = NODE_RADIUS
	# StyleBoxFlat corner_radius properties are float in Godot 4, NODE_RADIUS is already float

	if not unlocked:
		style.bg_color = Color(0.15, 0.15, 0.18, 0.9)
		style.border_color = Color(0.3, 0.3, 0.35, 0.8)
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		btn.disabled = true
	elif lvl >= max_lvl:
		style.bg_color = cat_color.lightened(0.15)
		style.border_color = Color(1, 0.85, 0.3, 1)
		style.border_width_left = 3
		style.border_width_top = 3
		style.border_width_right = 3
		style.border_width_bottom = 3
		btn.disabled = true
	elif can_buy:
		style.bg_color = cat_color
		style.border_color = Color(0.2, 1, 0.4, 1)
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		btn.disabled = false
	else:
		style.bg_color = cat_color.darkened(0.3)
		style.border_color = Color(0.5, 0.55, 0.6, 0.8)
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		btn.disabled = true

	btn.add_theme_stylebox_override("normal", style)

	# Icon + level text
	for child in btn.get_children():
		child.queue_free()

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.add_child(vbox)

	var icon_label := Label.new()
	icon_label.text = _get_icon_char(info.icon_idx)
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_label.add_theme_font_size_override("font_size", 22)
	icon_label.add_theme_color_override("font_color", Color(1, 1, 1))
	vbox.add_child(icon_label)

	var lvl_label := Label.new()
	lvl_label.text = "%d/%d" % [lvl, max_lvl]
	lvl_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lvl_label.add_theme_font_size_override("font_size", 11)
	lvl_label.add_theme_color_override("font_color", Color(0.9, 0.9, 1))
	vbox.add_child(lvl_label)

	if lvl >= max_lvl:
		var max_label := Label.new()
		max_label.text = "MAX"
		max_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		max_label.add_theme_font_size_override("font_size", 9)
		max_label.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
		vbox.add_child(max_label)

const ICON_NAMES: Array[String] = [
	"heart", "swords", "zap", "magnet", "timer",      # 0..4: core
	"chart-line", "sigma", "gauge",                   # 5..7: calculus
	"repeat", "chart-spline",                         # 8..9: geometry
	"arrow-up-right", "grid-2x2",                     # 10..11: algebra
	"hash", "crosshair",                              # 12: prime, 13: projectile_pierce
	"target", "clover",                               # 14: area_radius, 15: luck
	"rocket",                                         # 16: starting_level
]

func _get_icon_char(idx: int) -> String:
	return Icons.glyph(ICON_NAMES[idx]) if idx >= 0 and idx < ICON_NAMES.size() else Icons.glyph("circle-help")

func _get_icon_name(key: String) -> String:
	var info: Dictionary = UPGRADE_INFO.get(key, {})
	var idx: int = info.get("icon_idx", -1)
	return ICON_NAMES[idx] if idx >= 0 and idx < ICON_NAMES.size() else "circle-help"

func _on_node_hover(key: String) -> void:
	hovered_node = key
	_show_info_panel(key)

func _on_node_unhover() -> void:
	hovered_node = ""
	_show_default_info()

func _on_node_pressed(key: String) -> void:
	if not meta_shop.can_buy_upgrade(key):
		return
	var bought := meta_shop.buy_upgrade(key)
	if bought:
		_update_all_nodes()
		_update_knowledge_display()
		_show_info_panel(key)
		# Visual feedback
		var btn: Button = node_instances.get(key)
		if btn:
			var tween := create_tween()
			tween.tween_property(btn, "scale", Vector2(1.2, 1.2), 0.08).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			tween.tween_property(btn, "scale", Vector2(1, 1), 0.15).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _update_all_nodes() -> void:
	for key in node_instances:
		var btn: Button = node_instances[key]
		var lvl: int = meta_shop.upgrades.get(key, 0)
		var max_lvl: int = meta_shop.get_max_level(key)
		var unlocked: bool = meta_shop.is_unlocked(key)
		var can_buy: bool = meta_shop.can_buy_upgrade(key)
		_update_node_visual(btn, key, lvl, max_lvl, unlocked, can_buy)

	# Update edge colors
	for edge_key in edge_lines:
		var parts := String(edge_key).split("->")
		if parts.size() != 2:
			continue
		var from_key: String = parts[0]
		var to_key: String = parts[1]
		var line: Line2D = edge_lines[edge_key]
		var from_lvl: int = meta_shop.upgrades.get(from_key, 0)
		var to_unlocked: bool = meta_shop.is_unlocked(to_key)
		var to_lvl: int = meta_shop.upgrades.get(to_key, 0)
		var to_max: int = meta_shop.get_max_level(to_key)

		if from_lvl > 0 and to_unlocked:
			if to_lvl >= to_max:
				line.default_color = Color(1, 0.85, 0.3, 0.8)
			else:
				line.default_color = Color(0.3, 0.8, 0.4, 0.8)
		elif from_lvl > 0:
			line.default_color = Color(0.6, 0.6, 0.7, 0.5)
		else:
			line.default_color = Color(0.4, 0.45, 0.55, 0.4)

func _show_info_panel(key: String) -> void:
	var info: Dictionary = UPGRADE_INFO[key]
	var lvl: int = meta_shop.upgrades.get(key, 0)
	var max_lvl: int = meta_shop.get_max_level(key)
	var cost: int = meta_shop.get_upgrade_cost(key)
	var can_buy: bool = meta_shop.can_buy_upgrade(key)
	var unlocked: bool = meta_shop.is_unlocked(key)

	for child in info_panel.get_children():
		child.queue_free()

	var title := Label.new()
	title.text = Icons.with(_get_icon_name(key), info.title)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
	info_panel.add_child(title)

	var desc := Label.new()
	desc.text = info.desc
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc.add_theme_font_size_override("font_size", 16)
	desc.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	info_panel.add_child(desc)

	# Math flavor
	var math_label := Label.new()
	math_label.text = Icons.with("square-function", "f(n) = %s" % info.math)
	math_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	math_label.add_theme_font_size_override("font_size", 14)
	math_label.add_theme_color_override("font_color", Color(0.6, 0.85, 1))
	info_panel.add_child(math_label)

	# Referência matemática do conceito.
	var ref_text: String = MATH_REFS.get(key, "")
	if ref_text != "":
		var ref_label := Label.new()
		ref_label.text = Icons.with("book-open", ref_text)
		ref_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ref_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ref_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ref_label.add_theme_font_size_override("font_size", 12)
		ref_label.add_theme_color_override("font_color", Color(0.72, 0.78, 0.9))
		info_panel.add_child(ref_label)

	# Current level
	var lvl_label := Label.new()
	lvl_label.text = Icons.with("graduation-cap", "Nível: %d / %d" % [lvl, max_lvl])
	lvl_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lvl_label.add_theme_font_size_override("font_size", 15)
	lvl_label.add_theme_color_override("font_color", Color(0.8, 1, 0.8))
	info_panel.add_child(lvl_label)

	if lvl >= max_lvl:
		var max_label := Label.new()
		max_label.text = Icons.around("crown", "MÁXIMO ATINGIDO")
		max_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		max_label.add_theme_font_size_override("font_size", 15)
		max_label.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
		info_panel.add_child(max_label)
	elif not unlocked:
		var lock_label := Label.new()
		lock_label.text = Icons.with("lock", "Bloqueado — complete os pré-requisitos")
		lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_label.add_theme_font_size_override("font_size", 14)
		lock_label.add_theme_color_override("font_color", Color(0.8, 0.4, 0.4))
		info_panel.add_child(lock_label)

		var prereqs := meta_shop.get_prereqs(key)
		if not prereqs.is_empty():
			var prereq_label := Label.new()
			prereq_label.text = "Requer: %s" % [", ".join(prereqs.map(func(p): return UPGRADE_INFO[p].title))]
			prereq_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			prereq_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			prereq_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			prereq_label.add_theme_font_size_override("font_size", 13)
			prereq_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
			info_panel.add_child(prereq_label)
	elif can_buy:
		var cost_label := Label.new()
		cost_label.text = Icons.with("brain", "Custo: %d Conhecimento" % cost)
		cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost_label.add_theme_font_size_override("font_size", 16)
		cost_label.add_theme_color_override("font_color", Color(1, 0.82, 0.3))
		info_panel.add_child(cost_label)

		var next_lvl: int = lvl + 1
		var preview := _get_preview_text(key, next_lvl)
		if preview:
			var preview_label := Label.new()
			preview_label.text = Icons.with("arrow-right", preview)
			preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			preview_label.add_theme_font_size_override("font_size", 14)
			preview_label.add_theme_color_override("font_color", Color(0.4, 1, 0.5))
			info_panel.add_child(preview_label)
	else:
		var cost_label := Label.new()
		cost_label.text = Icons.with("brain", "Custo: %d Conhecimento" % cost)
		cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost_label.add_theme_font_size_override("font_size", 16)
		cost_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
		info_panel.add_child(cost_label)

	# Synergies
	var synergies := meta_shop.get_synergy_bonuses()
	if not synergies.is_empty():
		var sep := HSeparator.new()
		info_panel.add_child(sep)
		var syn_title := Label.new()
		syn_title.text = Icons.with("sparkles", "Sinergias Ativas")
		syn_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		syn_title.add_theme_font_size_override("font_size", 16)
		syn_title.add_theme_color_override("font_color", Color(1, 0.7, 0.3))
		info_panel.add_child(syn_title)
		for syn in synergies:
			var syn_label := Label.new()
			syn_label.text = _get_synergy_desc(syn)
			syn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			syn_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			syn_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			syn_label.add_theme_font_size_override("font_size", 13)
			syn_label.add_theme_color_override("font_color", Color(0.9, 0.9, 1))
			info_panel.add_child(syn_label)

func _get_preview_text(key: String, next_lvl: int) -> String:
	match key:
		"max_hp": return "Vida ×%.2f" % (1.0 + next_lvl * BalanceConfig.meta_max_hp_bonus_per_level)
		"damage": return "Dano ×%.2f" % (1.0 + next_lvl * BalanceConfig.meta_damage_bonus_per_level)
		"speed": return "Vel ×%.2f" % (1.0 + next_lvl * BalanceConfig.meta_speed_bonus_per_level)
		"magnet": return "Raio +%d" % (next_lvl * BalanceConfig.meta_magnet_bonus_per_level)
		"cooldown": return "Recarga ×%.2f" % maxf(0.5, 1.0 - next_lvl * BalanceConfig.meta_cooldown_reduction_per_level)
		"derivative": return "Recarga extra ×%.2f" % maxf(0.5, 1.0 - next_lvl * BalanceConfig.meta_derivative_cooldown_per_level)
		"integral": return "XP ×%.2f" % (1.0 + next_lvl * BalanceConfig.meta_integral_xp_per_level)
		"limit": return "Spawn ×%.2f" % maxf(0.5, 1.0 - next_lvl * BalanceConfig.meta_limit_spawn_reduction_per_level)
		"symmetry": return "Ricocheteios = %d" % next_lvl
		"fractal": return "HP Chefe ×%.2f" % (1.0 - next_lvl * BalanceConfig.meta_fractal_boss_hp_reduction_per_level)
		"vector": return "Vel +%.1f%%" % (next_lvl * BalanceConfig.meta_vector_speed_bonus_per_level)
		"matrix": return "Nível %d (projéteis extras a cada %d nv.)" % [next_lvl, BalanceConfig.meta_matrix_projectile_per_levels]
		"prime": return "Drop math +%.1f%%" % (next_lvl * BalanceConfig.meta_prime_pickup_chance_per_level * 100)
		"projectile_pierce": return "Perfuração +%d" % ceil(float(next_lvl) / BalanceConfig.meta_projectile_pierce_per_levels)
		"area_radius": return "Raio área ×%.2f" % (1.0 + next_lvl * BalanceConfig.meta_area_radius_per_level)
		"luck": return "Drop +%.1f%%, Mimic +%.0f%%" % [next_lvl * BalanceConfig.meta_luck_pickup_chance_per_level * 100, next_lvl * BalanceConfig.meta_luck_mimic_quality_per_level * 100]
		"starting_level": return "Início no nível %d" % (1 + next_lvl)
	return ""

func _get_synergy_desc(key: String) -> String:
	match key:
		"calculus_mastery": return "Mestre do Cálculo: Gemas de XP atraem de 2× distância"
		"geometry_mastery": return "Mestre da Geometria: Ricocheteios causam 50% mais dano"
		"algebra_mastery": return "Mestre da Álgebra: Projéteis extras não contam para o limite de 3 níveis"
	return ""

## Painel inicial com instruções e uma referência matemática.
func _show_default_info() -> void:
	for child in info_panel.get_children():
		child.queue_free()

	var title := Label.new()
	title.text = Icons.with("brain-circuit", "Árvore de Habilidades")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
	info_panel.add_child(title)

	var desc := Label.new()
	desc.text = "Passe o mouse sobre um nó para ver o efeito, o custo e os pré-requisitos. Clique para comprar."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	info_panel.add_child(desc)

	var math_label := Label.new()
	math_label.text = Icons.with("square-function", "∫ f'(x) dx = f(x) + C")
	math_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	math_label.add_theme_font_size_override("font_size", 15)
	math_label.add_theme_color_override("font_color", Color(0.6, 0.85, 1))
	info_panel.add_child(math_label)

	var quote := Label.new()
	quote.text = Icons.with("book-open", DEFAULT_MATH_QUOTE)
	quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quote.add_theme_font_size_override("font_size", 12)
	quote.add_theme_color_override("font_color", Color(0.72, 0.78, 0.9))
	info_panel.add_child(quote)

func _update_knowledge_display() -> void:
	if meta_shop and meta_shop.infinite_knowledge:
		knowledge_label.text = "%s Conhecimento: %s" % [Icons.glyph("brain"), Icons.glyph("infinity")]
	else:
		knowledge_label.text = Icons.with("brain", "Conhecimento: %d" % meta_shop.knowledge)

func open_tree() -> void:
	if meta_shop == null:
		meta_shop = MetaShop.acquire()
	meta_shop.load_data()
	super.show()
	get_tree().paused = true
	if not _graph_built:
		# Espera o layout calcular o tamanho real do container.
		await get_tree().process_frame
		_build_graph()
	_update_all_nodes()
	_update_knowledge_display()
	if hovered_node == "":
		_show_default_info()

func close_tree() -> void:
	super.hide()
	get_tree().paused = false