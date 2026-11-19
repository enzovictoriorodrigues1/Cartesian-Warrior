extends Control

@onready var p1_button: Button = $MarginContainer/VBoxContainer/CharContainer/P1Card/VBox/P1SelectBtn
@onready var p2_button: Button = $MarginContainer/VBoxContainer/CharContainer/P2Card/VBox/P2SelectBtn
@onready var p1_card: PanelContainer = $MarginContainer/VBoxContainer/CharContainer/P1Card
@onready var p2_card: PanelContainer = $MarginContainer/VBoxContainer/CharContainer/P2Card
@onready var start_button: Button = $MarginContainer/VBoxContainer/ButtonBox/StartButton
@onready var fullscreen_button: Button = $MarginContainer/VBoxContainer/ButtonBox/FullscreenBtn
@onready var selected_info_label: Label = $MarginContainer/VBoxContainer/SelectedInfoLabel

var current_selection: String = "p1"

func _ready() -> void:
	if p1_button:
		p1_button.pressed.connect(func(): _select_character("p1"))
	if p2_button:
		p2_button.pressed.connect(func(): _select_character("p2"))
	if start_button:
		start_button.pressed.connect(_on_start_pressed)
	if fullscreen_button:
		fullscreen_button.pressed.connect(_toggle_fullscreen)
		_update_fullscreen_button_text()
	_update_card_styles()

func _input(event: InputEvent) -> void:
	# Suporte ao atalho universal F11 ou Alt+Enter para tela cheia
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		_toggle_fullscreen()

func _toggle_fullscreen() -> void:
	var mode = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_update_fullscreen_button_text()

func _update_fullscreen_button_text() -> void:
	if not fullscreen_button: return
	var mode = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		fullscreen_button.text = "🪟 MODO JANELA (F11)"
	else:
		fullscreen_button.text = "🖥️ TELA CHEIA (F11)"

func _select_character(char_id: String) -> void:
	current_selection = char_id
	if has_node("/root/GameState"):
		get_node("/root/GameState").selected_character = char_id
	_update_card_styles()

func _update_card_styles() -> void:
	var active_border = Color(0.2, 0.8, 0.4, 1.0)
	var inactive_border = Color(0.25, 0.25, 0.3, 0.6)
	
	_set_card_border(p1_card, active_border if current_selection == "p1" else inactive_border)
	_set_card_border(p2_card, active_border if current_selection == "p2" else inactive_border)
	
	if current_selection == "p1":
		if p1_button: p1_button.text = "✓ SELECIONADO"
		if p2_button: p2_button.text = "SELECIONAR"
		if selected_info_label:
			selected_info_label.text = "Personagem Selecionado: Euler (P1) | Arma: Lápis HD | HP: 100 | Vel: 320"
	else:
		if p1_button: p1_button.text = "SELECIONAR"
		if p2_button: p2_button.text = "✓ SELECIONADO"
		if selected_info_label:
			selected_info_label.text = "Personagem Selecionado: Descartes (P2) | Arma: Compasso | HP: 85 | Vel: 360"

func _set_card_border(card: PanelContainer, color: Color) -> void:
	if not card: return
	var style = card.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.border_color = color
	style.border_width_left = 3 if color.a > 0.8 else 1
	style.border_width_top = 3 if color.a > 0.8 else 1
	style.border_width_right = 3 if color.a > 0.8 else 1
	style.border_width_bottom = 3 if color.a > 0.8 else 1
	card.add_theme_stylebox_override("panel", style)

func _on_start_pressed() -> void:
	if has_node("/root/GameState"):
		get_node("/root/GameState").selected_character = current_selection
	get_tree().change_scene_to_file("res://scenes/Main.tscn")
