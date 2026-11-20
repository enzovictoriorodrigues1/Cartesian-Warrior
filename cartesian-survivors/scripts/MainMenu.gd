extends Control

@onready var p1_button: Button = $MarginContainer/VBoxContainer/CharContainer/P1Card/VBox/P1SelectBtn
@onready var p2_button: Button = $MarginContainer/VBoxContainer/CharContainer/P2Card/VBox/P2SelectBtn
@onready var p1_card: PanelContainer = $MarginContainer/VBoxContainer/CharContainer/P1Card
@onready var p2_card: PanelContainer = $MarginContainer/VBoxContainer/CharContainer/P2Card
@onready var start_button: Button = $MarginContainer/VBoxContainer/ButtonBox/StartButton
@onready var selected_info_label: Label = $MarginContainer/VBoxContainer/SelectedInfoLabel
@onready var selection_view: VBoxContainer = $MarginContainer/VBoxContainer

var current_selection: String = "p1"
var menu_layer: ColorRect
var content_box: VBoxContainer
var screen_title: Label
var menu_grid_material: ShaderMaterial

func _ready() -> void:
	p1_button.pressed.connect(func(): _select_character("p1"))
	p2_button.pressed.connect(func(): _select_character("p2"))
	start_button.pressed.connect(_on_start_pressed)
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
	menu_grid_material.set_shader_parameter("background_color", Color(1, 1, 1, 1))
	menu_grid_material.set_shader_parameter("grid_line_color", Color(0.8, 0.8, 0.8, 1))
	menu_grid_material.set_shader_parameter("axis_color", Color(0.2, 0.2, 0.2, 1))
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
	screen_title.text = "cartesian warriors"
	screen_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	screen_title.add_theme_font_size_override("font_size", 54)
	screen_title.add_theme_color_override("font_color", Color(0, 0, 0, 1))
	var font := load("res://assets/Fonts/JetBrainsMono-Regular.ttf")
	screen_title.add_theme_font_override("font", font)
	# Use theme editor to assign JetBrains Mono font
	content_box.add_child(screen_title)

func _show_home() -> void:
	selection_view.hide()
	menu_layer.show()
	$MarginContainer/VBoxContainer/Title.text = "📐 CARTESIAN SURVIVORS 📐"
	$MarginContainer/VBoxContainer/Title.remove_theme_font_size_override("font_size")
	$MarginContainer/VBoxContainer/Subtitle.show()
	start_button.text = "⚔️ INICIAR PARTIDA ⚔️"
	_clear_content_after_title()
	_add_subtitle("Sobreviva ao caos do plano cartesiano.")
	_add_menu_button("▶ Jogar", _show_character_select, Color(0.12, 0.62, 0.45))
	_add_menu_button("🧠 Upgrades", _show_upgrades, Color(0.19, 0.37, 0.67))
	_add_menu_button("Opções", _show_options, Color(0.34, 0.36, 0.48))
	_add_menu_button("Sair", _exit_game, Color(0.62, 0.22, 0.25))

func _show_character_select() -> void:
	menu_layer.hide()
	selection_view.show()
	$MarginContainer/VBoxContainer/Title.text = "Escolha seu matemático"
	$MarginContainer/VBoxContainer/Title.add_theme_font_size_override("font_size", 38)
	$MarginContainer/VBoxContainer/Subtitle.hide()
	start_button.text = "JOGAR"
	if not selection_view.has_node("BackButton"):
		var back := Button.new()
		back.name = "BackButton"
		back.text = "← Voltar ao menu  ·  (x, y)"
		back.custom_minimum_size = Vector2(220, 44)
		back.pressed.connect(_show_home)
		selection_view.add_child(back)

func _show_options() -> void:
	_show_panel("Opções")
	_add_subtitle("Pressione F11 para alternar entre tela cheia e modo janela.")
	_add_menu_button("← Voltar  ·  (x, y)", _show_home, Color(0.34, 0.36, 0.48))

func _show_upgrades() -> void:
	_show_panel("Upgrades")
	_add_subtitle("Use Conhecimento para melhorar suas próximas partidas.")
	_render_upgrade_shop()
	_add_menu_button("← Voltar", _show_home, Color(0.34, 0.36, 0.48))

func _render_upgrade_shop() -> void:
	var shop := MetaShop.new()
	shop.load_data()
	var balance := Label.new()
	balance.name = "KnowledgeBalance"
	balance.text = "🧠 Conhecimento: %d" % shop.knowledge
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	balance.add_theme_font_size_override("font_size", 25)
	balance.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3))
	content_box.add_child(balance)
	var names := {"max_hp":"Vida máxima +8%", "damage":"Dano +8%", "speed":"Velocidade +4%", "magnet":"Raio de coleta +24", "cooldown":"Recarga −5%"}
	var descriptions := {"max_hp":"Aumenta sua vida máxima em 8% por nível.", "damage":"Aumenta o dano de todas as armas em 8% por nível.", "speed":"Aumenta a velocidade de movimento em 4% por nível.", "magnet":"Aumenta o alcance de coleta de experiência em 24 unidades por nível.", "cooldown":"Reduz o tempo de recarga das armas em 5% por nível."}
	for key in shop.upgrades.keys():
		var upgrade_key: String = key
		var level := int(shop.upgrades[upgrade_key])
		var cost := shop.get_upgrade_cost(upgrade_key)
		var text := "%s  ·  nível %d/%d  ·  🧠 %d" % [names[upgrade_key], level, shop.MAX_UPGRADE_LEVEL, cost]
		if level >= shop.MAX_UPGRADE_LEVEL:
			text = "%s  ·  MÁXIMO" % [names[upgrade_key]]
		var button := _add_menu_button(text, _purchase_upgrade.bind(upgrade_key), Color(0.19, 0.37, 0.67))
		button.custom_minimum_size.y = 60
		button.add_theme_font_size_override("font_size", 20)
		button.tooltip_text = descriptions[upgrade_key]
		button.disabled = not shop.can_buy_upgrade(upgrade_key)
	shop.free()

func _purchase_upgrade(key: String) -> void:
	var shop := MetaShop.new()
	shop.load_data()
	var bought := shop.buy_upgrade(key, shop.get_upgrade_cost(key))
	shop.free()
	if bought:
		_show_upgrades()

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
	label.add_theme_color_override("font_color", Color(0.65, 0.73, 0.84))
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
	var font := load("res://assets/Fonts/JetBrainsMono-Regular.ttf")
	button.add_theme_font_override("font", font)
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
	var active_border := Color(0.2, 0.8, 0.4, 1.0)
	var inactive_border := Color(0.25, 0.25, 0.3, 0.6)
	_set_card_border(p1_card, active_border if current_selection == "p1" else inactive_border)
	_set_card_border(p2_card, active_border if current_selection == "p2" else inactive_border)
	if current_selection == "p1":
		p1_button.text = "✓ SELECIONADO"
		p2_button.text = "SELECIONAR"
		selected_info_label.text = "Personagem Selecionado: Euler (P1) | Arma: Lápis HD | HP: 100 | Vel: 320"
	else:
		p1_button.text = "SELECIONAR"
		p2_button.text = "✓ SELECIONADO"
		selected_info_label.text = "Personagem Selecionado: Descartes (P2) | Arma: Compasso | HP: 85 | Vel: 360"

func _set_card_border(card: PanelContainer, color: Color) -> void:
	var style := card.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.border_color = color
	style.border_width_left = 3 if color.a > 0.8 else 1
	style.border_width_top = 3 if color.a > 0.8 else 1
	style.border_width_right = 3 if color.a > 0.8 else 1
	style.border_width_bottom = 3 if color.a > 0.8 else 1
	style.bg_color = Color(0.1, 0.8, 0.2, 0.2) if color.a > 0.8 else Color(0.1, 0.1, 0.1, 0.1)
	card.add_theme_stylebox_override("panel", style)

func _on_start_pressed() -> void:
	if has_node("/root/GameState"):
		get_node("/root/GameState").selected_character = current_selection
	get_tree().change_scene_to_file("res://scenes/Main.tscn")