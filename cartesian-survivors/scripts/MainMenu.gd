extends Control

@onready var p1_button: Button = $MarginContainer/VBoxContainer/CharContainer/P1Card/VBox/SelectBtn
@onready var p2_button: Button = $MarginContainer/VBoxContainer/CharContainer/P2Card/VBox/SelectBtn
@onready var p1_card: PanelContainer = $MarginContainer/VBoxContainer/CharContainer/P1Card
@onready var p2_card: PanelContainer = $MarginContainer/VBoxContainer/CharContainer/P2Card
@onready var p1_desc: Label = $MarginContainer/VBoxContainer/CharContainer/P1Card/VBox/Desc
@onready var p2_desc: Label = $MarginContainer/VBoxContainer/CharContainer/P2Card/VBox/Desc
@onready var title_label: Label = $MarginContainer/VBoxContainer/Title
@onready var start_button: Button = $MarginContainer/VBoxContainer/ButtonBox/StartButton
@onready var back_button: Button = $MarginContainer/VBoxContainer/ButtonBox/BackButton
@onready var selection_view: VBoxContainer = $MarginContainer/VBoxContainer

var current_selection: String = "p1"
var menu_layer: ColorRect
var content_box: VBoxContainer
var screen_title: Label
var menu_grid_material: ShaderMaterial
var cached_font: Font
var _skill_tree: SkillTree
var _base_card_styles: Dictionary = {}

func _ready() -> void:
	theme = Icons.ui_theme
	cached_font = Icons.ui_font
	_base_card_styles["p1"] = p1_card.get_theme_stylebox("panel").duplicate()
	p1_desc.text = "Equilibrado e fácil de aprender.\nDispara grafite em linha reta."
	p1_button.pressed.connect(func(): _select_character("p1"))
	if p2_card:
		p2_card.visible = false
	start_button.pressed.connect(_on_start_pressed)
	back_button.pressed.connect(_show_home)
	current_selection = "p1"
	if has_node("/root/GameState"):
		get_node("/root/GameState").selected_character = "p1"
	_update_card_styles()
	selection_view.hide()
	_build_menu_layer()
	_show_home()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		_toggle_fullscreen()

func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
func _build_menu_layer() -> void:
	menu_layer = ColorRect.new()
	menu_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.color = Color(1, 1, 1, 1)
	menu_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_grid_material = ShaderMaterial.new()
	menu_grid_material.shader = load("res://shaders/cartesian_grid.gdshader")
	menu_grid_material.set_shader_parameter("grid_size", 32.0)
	menu_grid_material.set_shader_parameter("background_color", Color(0.97, 0.97, 0.99, 1))
	menu_grid_material.set_shader_parameter("grid_line_color", Color(0.85, 0.85, 0.9, 1))
	menu_grid_material.set_shader_parameter("axis_color", Color(0.15, 0.15, 0.15, 1))
	menu_layer.material = menu_grid_material
	add_child(menu_layer)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(center)
	content_box = VBoxContainer.new()
	content_box.custom_minimum_size.x = 540
	content_box.add_theme_constant_override("separation", 18)
	center.add_child(content_box)
	screen_title = Label.new()
	screen_title.text = Icons.with("compass", "CARTESIAN SURVIVORS")
	screen_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	screen_title.add_theme_font_size_override("font_size", 54)
	screen_title.add_theme_color_override("font_color", Color(0.12, 0.13, 0.18, 1))
	screen_title.add_theme_font_override("font", cached_font)
	# Use theme editor to assign JetBrains Mono font
	content_box.add_child(screen_title)

func _show_home() -> void:
	selection_view.hide()
	menu_layer.show()
	_clear_content_after_title()
	screen_title.text = Icons.with("compass", "CARTESIAN SURVIVORS")
	_add_subtitle("Sobreviva ao caos do plano cartesiano.\n%s" % Icons.with("book-open", "“Penso, logo existo.” — René Descartes"))
	_add_menu_button(Icons.with("play", "Jogar"), func():
		_show_difficulty_select()
	, Color(0.12, 0.62, 0.45))
	_add_menu_button(Icons.with("graduation-cap", "Modo Demonstração"), _show_demo_selector, Color(0.50, 0.30, 0.68))
	_add_menu_button(Icons.with("brain", "Upgrades"), _show_upgrades, Color(0.19, 0.37, 0.67))
	_add_menu_button(Icons.with("settings", "Opções"), _show_options, Color(0.34, 0.36, 0.48))
	_add_menu_button(Icons.with("log-out", "Sair"), _exit_game, Color(0.62, 0.22, 0.25))

func _show_difficulty_select() -> void:
	_show_panel("Escolha a dificuldade")
	_add_subtitle("Pocket: 5 exercícios guiados por módulo. Normal: desafio completo.")
	_add_menu_button("Pocket — aprender jogando", func():
		var gs := get_node_or_null("/root/GameState")
		if gs:
			gs.pocket_mode = true
			gs.demo_mode = true
			gs.reset_demo_queues({0: [4, 5, 6, 7, 8], 1: [0, 1, 2, 3, 0], 2: [0, 1, 2, 3, 4], 3: [0, 1, 2, 3, 4]})
		_show_character_select()
	, Color(0.14, 0.55, 0.48))
	_add_menu_button("Normal — desafio completo", func():
		var gs := get_node_or_null("/root/GameState")
		if gs:
			gs.pocket_mode = false
			gs.demo_mode = false
		_show_character_select()
	, Color(0.20, 0.37, 0.65))
	_add_menu_button("Voltar", _show_home, Color(0.34, 0.36, 0.48))

func _show_character_select() -> void:
	menu_layer.hide()
	selection_view.show()
	title_label.text = Icons.with("users", "Escolha seu matemático")
	title_label.add_theme_font_size_override("font_size", 38)
	start_button.text = Icons.with("play", "JOGAR")
	back_button.text = Icons.with("arrow-left", "Voltar ao menu")

func _show_options() -> void:
	_show_panel(Icons.with("settings", "Opções"))
	_add_subtitle("Pressione F11 para alternar entre tela cheia e modo janela.")
	_add_menu_button(Icons.with("arrow-left", "Voltar  ·  (x, y)"), _show_home, Color(0.34, 0.36, 0.48))

func _show_upgrades() -> void:
	# Reaproveita a instância: criar uma nova a cada clique empilhava
	# Controls full-screen invisíveis sobre o menu.
	if not is_instance_valid(_skill_tree):
		var skill_tree_scene: PackedScene = load("res://scenes/SkillTree.tscn")
		_skill_tree = skill_tree_scene.instantiate() as SkillTree
		add_child(_skill_tree)
	_skill_tree.open_tree()

func _show_panel(title: String) -> void:
	selection_view.hide()
	menu_layer.show()
	_clear_content_after_title()
	screen_title.text = title

func _clear_content_after_title() -> void:
	for child in content_box.get_children():
		if child != screen_title:
			content_box.remove_child(child)
			child.queue_free()

func _add_subtitle(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.32, 0.35, 0.42))
	label.add_theme_font_override("font", cached_font)
	content_box.add_child(label)

func _add_menu_button(text: String, callback: Callable, color: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(600, 70)
	button.add_theme_font_size_override("font_size", 26)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color.r * 0.72, color.g * 0.72, color.b * 0.72, 1.0)
	style.set_corner_radius_all(8)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate()
	hover.bg_color = color.lightened(0.16)
	button.add_theme_stylebox_override("hover", hover)
	var disabled_style := style.duplicate()
	disabled_style.bg_color = Color(0.25, 0.27, 0.34, 1.0)
	button.add_theme_stylebox_override("disabled", disabled_style)
	button.pressed.connect(callback)
	button.add_theme_font_override("font", cached_font)
	button.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	button.add_theme_color_override("font_disabled_color", Color(0.92, 0.94, 1.0, 1))
	button.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))

	content_box.add_child(button)
	return button

func _exit_game() -> void:
	get_tree().quit()

func _select_character(char_id: String) -> void:
	current_selection = char_id
	if has_node("/root/GameState"):
		get_node("/root/GameState").selected_character = char_id
	_update_card_styles()

func _update_card_styles() -> void:
	var active_border := Color(1.0, 0.85, 0.35, 1.0)
	_set_card_border(p1_card, "p1", active_border)
	p1_button.text = Icons.with("check", "SELECIONADO")

func _set_card_border(card: PanelContainer, char_id: String, color: Color) -> void:
	var base: StyleBoxFlat = _base_card_styles.get(char_id, card.get_theme_stylebox("panel"))
	var style := base.duplicate() as StyleBoxFlat
	style.border_color = color
	var width := 3 if color.a > 0.8 else 1
	style.border_width_left = width
	style.border_width_top = width
	style.border_width_right = width
	style.border_width_bottom = width
	card.add_theme_stylebox_override("panel", style)

func _on_start_pressed() -> void:
	if has_node("/root/GameState") and not get_node("/root/GameState").how_to_play_shown:
		_show_how_to_play_modal()
		return
	_start_run()

func _start_run() -> void:
	QuarterManager.reset()
	if has_node("/root/GameState"):
		var gs := get_node("/root/GameState")
		gs.selected_character = current_selection
		# Garante que as compras feitas na Skill Tree valham nesta partida.
		gs.reload_meta()
	get_tree().change_scene_to_file("res://scenes/Main.tscn")

func _show_how_to_play_modal() -> void:
	var overlay := ColorRect.new()
	overlay.name = "HowToPlayModal"
	overlay.color = Color(0.05, 0.06, 0.10, 0.88)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 100
	add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 440)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#1e2030")
	style.border_color = Color("#ffcb59")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var heading := Label.new()
	heading.text = Icons.with("book-open", "COMO JOGAR — CARTESIAN SURVIVORS")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", Color("#ffcb59"))
	vbox.add_child(heading)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 18)
	body.add_theme_color_override("font_color", Color("#e6edf7"))
	body.text = (
		"• Movimento: WASD ou Setas (os ataques são automáticos).\n" +
		"• Interagir: Pressione E perto de estações matemáticas ou baús.\n" +
		"• Quadrantes: Você começa no Q1 (Funções). Derrote os chefes de setor em 4 min, 8 min e 12 min para liberar Q2 (Limites), Q3 (Derivadas) e Q4 (Integrais).\n" +
		"• Desafios & Recompensas: Os inimigos ficam muito mais fortes com o tempo — resolva exercícios para ganhar Conhecimento, XP extra, cura e bônus de poder.\n" +
		"• Outros: Esc pausa a partida | Roda do mouse dá zoom | F11 tela cheia."
	)
	vbox.add_child(body)

	var start_btn := Button.new()
	start_btn.text = Icons.with("play", "Começar Partida")
	start_btn.custom_minimum_size = Vector2(240, 48)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.add_theme_font_size_override("font_size", 20)
	start_btn.pressed.connect(func():
		if has_node("/root/GameState"):
			get_node("/root/GameState").how_to_play_shown = true
		overlay.queue_free()
		_start_run()
	)
	vbox.add_child(start_btn)
	start_btn.grab_focus()

func _show_demo_selector() -> void:
	var overlay := ColorRect.new()
	overlay.name = "DemoSelectorModal"
	overlay.color = Color(0.05, 0.06, 0.10, 0.90)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 100
	add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1060, 560)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#1e2030")
	style.border_color = Color("#b388ff")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 14)
	panel.add_child(root_vbox)

	var heading := Label.new()
	heading.text = Icons.with("graduation-cap", "MODO DEMONSTRAÇÃO — SELECIONE OS EXERCÍCIOS")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", Color("#d1b3ff"))
	root_vbox.add_child(heading)

	var sub := Label.new()
	sub.text = "Cinco totens fixos por quadrante. Resolva as cinco contas, derrote o chefe e avance. A partida é assistida; você escolhe as respostas."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color("#c8d3e6"))
	root_vbox.add_child(sub)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(cols)

	var modules := [
		{
			"q": 0, "title": "Q1 — Funções",
			"items": [
				[0, "Quadrática"], [1, "Domínio (1/x, √)"], [2, "Composição"],
				[3, "Imagem (Mínimo)"], [4, "Constante / Afim"], [5, "Modular |x|"],
				[6, "Exponencial"], [7, "Logarítmica"], [8, "Trigonométrica"],
			]
		},
		{
			"q": 1, "title": "Q2 — Limites",
			"items": [
				[0, "Ponto finito"], [1, "No infinito"], [2, "Forma 0/0"], [3, "Racional / Inexistência"],
			]
		},
		{
			"q": 2, "title": "Q3 — Derivadas",
			"items": [
				[0, "Potência"], [1, "Soma / Diferença"], [2, "Produto"],
				[3, "Cadeia"], [4, "Constante"], [5, "Quociente"],
			]
		},
		{
			"q": 3, "title": "Q4 — Integrais",
			"items": [
				[0, "Potência"], [1, "Soma"], [2, "Definida (TFC)"], [3, "Área"],
				[4, "Constante"], [5, "Exponencial"], [6, "Trigonométrica"], [7, "Substituição"],
			]
		},
	]

	var saved_cfg: Dictionary = {}
	if has_node("/root/GameState"):
		saved_cfg = get_node("/root/GameState").demo_selected_config
	var checkboxes: Dictionary = {}
	for mod in modules:
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 6)
		cols.add_child(box)

		var mod_lbl := Label.new()
		mod_lbl.text = mod["title"]
		mod_lbl.add_theme_font_size_override("font_size", 17)
		mod_lbl.add_theme_color_override("font_color", Color("#ffcb59"))
		box.add_child(mod_lbl)

		var q_idx: int = int(mod["q"])
		var has_saved := saved_cfg.has(q_idx)
		var saved_list: Array = saved_cfg.get(q_idx, [])
		checkboxes[q_idx] = []
		for item in mod["items"]:
			var cb := CheckBox.new()
			cb.text = item[1]
			var pid := int(item[0])
			cb.button_pressed = saved_list.has(pid) if has_saved else true
			cb.add_theme_font_size_override("font_size", 14)
			cb.set_meta("problem_id", pid)
			box.add_child(cb)
			checkboxes[q_idx].append(cb)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 20)
	root_vbox.add_child(btn_row)

	var collect_selected := func() -> Dictionary:
		var selected := {}
		for q_idx in checkboxes:
			var arr: Array[int] = []
			for cb in checkboxes[q_idx]:
				if cb.button_pressed:
					arr.append(int(cb.get_meta("problem_id")))
			selected[q_idx] = arr
		return selected

	var cancel_btn := Button.new()
	cancel_btn.text = Icons.with("arrow-left", "Voltar")
	cancel_btn.custom_minimum_size = Vector2(180, 44)
	cancel_btn.pressed.connect(func():
		if has_node("/root/GameState"):
			get_node("/root/GameState").demo_selected_config = collect_selected.call().duplicate(true)
		overlay.queue_free()
	)
	btn_row.add_child(cancel_btn)

	var go_btn := Button.new()
	go_btn.text = Icons.with("play", "Iniciar Demonstração")
	go_btn.custom_minimum_size = Vector2(260, 44)
	go_btn.pressed.connect(func():
		var selected: Dictionary = collect_selected.call()
		if has_node("/root/GameState"):
			get_node("/root/GameState").demo_selected_config = selected.duplicate(true)
		var any_selected := false
		for q_idx in selected:
			if not (selected[q_idx] as Array).is_empty():
				any_selected = true
				break
		if not any_selected:
			selected[0] = [0]
		if has_node("/root/GameState"):
			var gs := get_node("/root/GameState")
			gs.demo_mode = true
			gs.how_to_play_shown = true
			gs.reset_demo_queues(selected)
		overlay.queue_free()
		_start_run()
	)
	btn_row.add_child(go_btn)
