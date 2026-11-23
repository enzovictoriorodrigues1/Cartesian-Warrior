class_name GameUI extends Control

@onready var hp_bar: ProgressBar = $CanvasLayer/MarginContainer/TopBar/HBoxContainer/HPBar
@onready var hp_label: Label = $CanvasLayer/MarginContainer/TopBar/HBoxContainer/HPBar/Label
@onready var xp_bar: ProgressBar = $CanvasLayer/MarginContainer/TopBar/XPBar
@onready var level_label: Label = $CanvasLayer/MarginContainer/TopBar/LevelLabel
@onready var time_label: Label = $CanvasLayer/MarginContainer/TopBar/TimeLabel
@onready var quarter_label: Label = $CanvasLayer/MarginContainer/TopBar/QuarterIndicator
@onready var objective_title: Label = $CanvasLayer/ObjectivePanel/Margin/VBox/Title
@onready var objective_text: Label = $CanvasLayer/ObjectivePanel/Margin/VBox/Text
@onready var kill_label: Label = $CanvasLayer/MarginContainer/TopBar/KillLabel
@onready var minimap: Control = $CanvasLayer/Minimap

@onready var weapons_row: HBoxContainer = $CanvasLayer/EquipmentPanel/Margin/VBox/WeaponsRow
@onready var passives_row: HBoxContainer = $CanvasLayer/EquipmentPanel/Margin/VBox/PassivesRow

@onready var level_up_panel: Control = $CanvasLayer/LevelUpPanel
@onready var upgrade_title: Label = $CanvasLayer/LevelUpPanel/CenterContainer/ContentBox/Title
@onready var upgrade_container: VBoxContainer = $CanvasLayer/LevelUpPanel/CenterContainer/ContentBox/UpgradeContainer

@onready var pause_panel: Control = $CanvasLayer/PausePanel
@onready var resume_button: Button = $CanvasLayer/PausePanel/PauseCenter/PauseBox/ResumeButton
@onready var pause_restart_button: Button = $CanvasLayer/PausePanel/PauseCenter/PauseBox/PauseRestartButton
@onready var pause_menu_button: Button = $CanvasLayer/PausePanel/PauseCenter/PauseBox/PauseMenuButton
@onready var game_over_panel: Control = $CanvasLayer/GameOverPanel
@onready var stats_label: Label = $CanvasLayer/GameOverPanel/CenterContainer/GameOverBox/StatsLabel
@onready var coord_stats_label: Label = $CanvasLayer/GameOverPanel/CenterContainer/GameOverBox/CoordStatsLabel
@onready var restart_button: Button = $CanvasLayer/GameOverPanel/CenterContainer/GameOverBox/ButtonContainer/RestartButton
@onready var menu_button: Button = $CanvasLayer/GameOverPanel/CenterContainer/GameOverBox/ButtonContainer/MenuButton
@onready var victory_panel: Control = $CanvasLayer/VictoryPanel
@onready var victory_stats_label: Label = $CanvasLayer/VictoryPanel/CenterContainer/VictoryBox/StatsLabel
@onready var victory_continue_button: Button = $CanvasLayer/VictoryPanel/CenterContainer/VictoryBox/ButtonContainer/ContinueButton
@onready var victory_menu_button: Button = $CanvasLayer/VictoryPanel/CenterContainer/VictoryBox/ButtonContainer/MenuButton

var player: CharacterBody2D
var survival_time: float = 0.0
var kill_count: int = 0
var last_coord: Vector2i = Vector2i.ZERO
var trajectory_mode: bool = false
var mimic_challenge: Control
var mimic_buff_badge: Label
const MIMIC_CHALLENGE = preload("res://scripts/MimicChallenge.gd")
var trajectory_points: PackedVector2Array = PackedVector2Array()
var trajectory_overlay: ColorRect
var trajectory_hint: Label
var trajectory_save_button: Button

const ABILITY_ATLAS = preload("res://assets/Arts/habilidades.png")
const MIMIC_ICON = preload("res://assets/Arts/bau-mimic.png")
const ABILITY_NAMES := {
	"pencil": "Lápis",
	"compass": "Compasso",
	"set_square": "Esquadro",
	"protractor": "Transferidor",
	"ruler": "Régua",
	"pi_constant": "Constante Pi",
	"euler_e": "Número de Euler",
	"pythagoras": "Pitágoras",
	"nutrition": "Caderno Novo",
	"origin": "Pulso da Origem",
}
var ability_icons: Dictionary = {}
var nutrition_upgrades: int = 0

func _load_ability_icons() -> void:
	var index := 0
	for id in ABILITY_NAMES:
		var icon := AtlasTexture.new()
		icon.atlas = ABILITY_ATLAS
		icon.region = Rect2(index * 8, 0, 8, 8)
		icon.filter_clip = true
		ability_icons[id] = icon
		index += 1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_ability_icons()
	if pause_panel:
		pause_panel.hide()
	if resume_button:
		resume_button.pressed.connect(_resume_game)
	if pause_restart_button:
		pause_restart_button.pressed.connect(_on_restart_pressed)
	if pause_menu_button:
		pause_menu_button.pressed.connect(_on_menu_pressed)
	if level_up_panel:
		level_up_panel.hide()
	if game_over_panel:
		game_over_panel.hide()
	if victory_panel:
		victory_panel.hide()
	if victory_continue_button:
		victory_continue_button.pressed.connect(continue_after_victory)
	if victory_menu_button:
		victory_menu_button.pressed.connect(_on_menu_pressed)
	if not QuarterManager.game_completed.is_connected(show_victory):
		QuarterManager.game_completed.connect(show_victory)
	_create_trajectory_ui()
	mimic_challenge = MIMIC_CHALLENGE.new()
	$CanvasLayer.add_child(mimic_challenge)
	if restart_button:
		restart_button.pressed.connect(_on_restart_pressed)
	if menu_button:
		menu_button.pressed.connect(_on_menu_pressed)
	call_deferred("_setup_player")

func _create_trajectory_ui() -> void:
	trajectory_overlay = ColorRect.new()
	trajectory_overlay.name = "TrajectoryOverlay"
	trajectory_overlay.color = Color(0.03, 0.03, 0.05, 0.94)
	trajectory_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trajectory_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	trajectory_overlay.visible = false
	$CanvasLayer.add_child(trajectory_overlay)
	trajectory_hint = Label.new()
	trajectory_hint.text = "DESENHE A TRAJETÓRIA DO LÁPIS — arraste para desenhar"
	trajectory_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trajectory_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	trajectory_hint.offset_top = 24.0
	trajectory_hint.offset_bottom = 64.0
	trajectory_overlay.add_child(trajectory_hint)
	trajectory_save_button = Button.new()
	trajectory_save_button.text = "Salvar trajetória"
	trajectory_save_button.custom_minimum_size = Vector2(220.0, 48.0)
	trajectory_save_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	trajectory_save_button.position = Vector2(-240.0, -72.0)
	trajectory_save_button.pressed.connect(_save_trajectory)
	trajectory_overlay.add_child(trajectory_save_button)

func _draw() -> void:
	if trajectory_mode and trajectory_points.size() > 1:
		for i in range(1, trajectory_points.size()):
			draw_line(trajectory_points[i - 1], trajectory_points[i], Color(0.25, 0.85, 1.0), 5.0, true)

func _input(event: InputEvent) -> void:
	if not trajectory_mode or trajectory_overlay == null or not trajectory_overlay.visible:
		return
	if trajectory_save_button and trajectory_save_button.get_global_rect().has_point(get_global_mouse_position()):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			trajectory_points.clear()
			trajectory_points.append(event.position)
		else:
			if trajectory_points.size() > 1:
				trajectory_points.append(event.position)
			queue_redraw()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if trajectory_points.is_empty() or trajectory_points[trajectory_points.size() - 1].distance_to(event.position) >= 8.0:
			trajectory_points.append(event.position)
			queue_redraw()
		get_viewport().set_input_as_handled()

func _open_trajectory_editor() -> void:
	if trajectory_overlay == null:
		return
	trajectory_mode = true
	trajectory_points.clear()
	queue_redraw()
	trajectory_overlay.show()
	get_tree().paused = true

func _save_trajectory() -> void:
	if trajectory_points.size() < 2 or player == null:
		return
	var wm := player.get_node_or_null("WeaponManager") as WeaponManager
	if wm == null:
		return
	var center := get_viewport_rect().size * 0.5
	wm.pencil_trajectory.clear()
	for point in trajectory_points:
		wm.pencil_trajectory.append((point - center) * 2.0)
	trajectory_mode = false
	trajectory_overlay.hide()
	queue_redraw()
	get_tree().paused = false

func _setup_player() -> void:
	player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if player:
		if player.has_signal("hp_changed"):
			player.hp_changed.connect(_on_hp_changed)
		if player.has_signal("xp_changed"):
			player.xp_changed.connect(_on_xp_changed)
		if player.has_signal("leveled_up"):
			player.leveled_up.connect(_on_leveled_up)
		if player.has_signal("player_died"):
			player.player_died.connect(_on_player_died)
	update_equipment_display()

func _unhandled_input(event: InputEvent) -> void:
	if trajectory_mode or mimic_challenge.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if game_over_panel and game_over_panel.visible:
			return
		if victory_panel and victory_panel.visible:
			return
		if level_up_panel and level_up_panel.visible:
			return
		_toggle_pause()
		get_viewport().set_input_as_handled()

func _toggle_pause() -> void:
	var pause_now := not get_tree().paused
	get_tree().paused = pause_now
	if pause_panel:
		pause_panel.visible = pause_now

func _resume_game() -> void:
	if pause_panel:
		pause_panel.hide()
	get_tree().paused = false

func _process(delta: float) -> void:
	if quarter_label and player:
		quarter_label.text = QuarterManager.get_hud_text(player.global_position)
	if objective_title:
		objective_title.text = QuarterManager.get_objective_title()
	if objective_text:
		objective_text.text = QuarterManager.get_objective_text()
	if is_instance_valid(mimic_buff_badge) and player:
		var manager := player.get_node_or_null("WeaponManager") as WeaponManager
		if manager:
			mimic_buff_badge.text = "×10 %ds" % ceili(manager.mimic_boost_remaining)
	if not get_tree().paused:
		survival_time += delta
		var mins: int = int(survival_time / 60.0)
		var secs: int = int(fmod(survival_time, 60.0))
		if time_label:
			time_label.text = "Tempo: %02d:%02d" % [mins, secs]
			
		if player:
			var pos: Vector2 = player.global_position
			# Mantém a última coordenada para as estatísticas de fim de jogo; não há rótulo na HUD.
			last_coord = Vector2i(roundi(pos.x / 32.0), roundi(-pos.y / 32.0))

func _on_hp_changed(current: float, max_val: float) -> void:
	if hp_bar:
		hp_bar.max_value = max_val
		hp_bar.value = current
	if hp_label:
		hp_label.text = "%d / %d HP" % [int(current), int(max_val)]

func _on_xp_changed(current: float, max_val: float) -> void:
	if xp_bar:
		xp_bar.max_value = max_val
		xp_bar.value = current

func _on_leveled_up(new_level: int) -> void:
	if level_label:
		level_label.text = "Nível: %d" % new_level
	show_level_up_choices()

func update_equipment_display() -> void:
	if not weapons_row or not passives_row:
		return
		
	for child in weapons_row.get_children():
		child.queue_free()
	for child in passives_row.get_children():
		child.queue_free()
		
	var wm: WeaponManager = null
	if player:
		wm = player.get_node_or_null("WeaponManager") as WeaponManager
		
	var active_w = wm.active_weapons if wm else {"pencil": 1}
	var active_p = wm.active_passives if wm else {}
	
	for w_id in active_w.keys():
		_create_ability_badge(weapons_row, w_id, active_w[w_id], Color("#2699e5"))

	mimic_buff_badge = null
	if wm and wm.mimic_boost_remaining > 0.0:
		mimic_buff_badge = _create_slot_badge(passives_row, MIMIC_ICON, "×10 %ds" % ceili(wm.mimic_boost_remaining), Color("#ffcb59"), "Bônus do mimic")
	_create_slot_badge(passives_row, ability_icons["origin"], "Origem", Color("#6bc56a"), "Fique na origem para carregar um pulso que cura e causa dano.")
	for p_id in active_p.keys():
		_create_ability_badge(passives_row, p_id, active_p[p_id], Color("#d9b226"))
	if nutrition_upgrades > 0:
		_create_ability_badge(passives_row, "nutrition", nutrition_upgrades, Color("#d9b226"))

func _create_ability_badge(parent: HBoxContainer, id: String, level: int, tint: Color) -> void:
	var detail := "Nv.%d" % level
	if id == "pi_constant":
		detail = "Nv.%d · +%dR" % [level, level * WeaponManager.PI_RADIUS_PER_LEVEL]
	_create_slot_badge(parent, ability_icons.get(id), detail, tint, ABILITY_NAMES.get(id, id))

func _create_slot_badge(parent: HBoxContainer, icon: Texture2D, detail: String, border_color: Color, hint: String) -> Label:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(48, 48)
	panel.tooltip_text = hint
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.12, 0.15, 0.95)
	style.border_color = border_color
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_right = 4
	style.corner_radius_bottom_left = 4
	panel.add_theme_stylebox_override("panel", style)
	
	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	
	var icon_view := TextureRect.new()
	icon_view.texture = icon
	icon_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_view.custom_minimum_size = Vector2(24, 24)
	icon_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(icon_view)

	var lvl_label = Label.new()
	lvl_label.text = detail
	lvl_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lvl_label.add_theme_font_size_override("font_size", 10)
	lvl_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9, 1.0))
	vbox.add_child(lvl_label)
	
	panel.add_child(vbox)
	parent.add_child(panel)
	return lvl_label

func grant_skill_point() -> void:
	show_level_up_choices("Baú aberto! Escolha uma habilidade")

func grant_station_skill_point(quarter_index: int) -> void:
	QuarterManager.mark_equation_solved(quarter_index)
	show_level_up_choices("Desafio resolvido! Escolha uma habilidade")

func show_level_up_choices(title: String = "Evolução cartesiana! Escolha uma melhoria") -> void:
	get_tree().paused = true
	upgrade_title.text = title
	upgrade_title.add_theme_font_size_override("font_size", 30)
	upgrade_title.add_theme_color_override("font_color", Color("#f4d77a"))
	if level_up_panel:
		level_up_panel.show()
	
	if upgrade_container:
		for child in upgrade_container.get_children():
			child.queue_free()
			
		var pool = [
			{"id": "pencil", "title": "Lápis (Traço Reto de Grafite)", "desc": "Dispara grafite em linha reta. Níveis maiores aumentam dano e perfuração."},
			{"id": "compass", "title": "Compasso (Circunferência 360°)", "desc": "Ponta e agulha metálicas orbitam em raio circular fatiando em volta."},
			{"id": "set_square", "title": "Esquadro (Ângulos de 90°)", "desc": "Derruba esquadros giratórios sobre grupos de inimigos."},
			{"id": "protractor", "title": "Transferidor (Varredura Orbital)", "desc": "Gira ao seu redor e causa dano contínuo aos inimigos que atravessa."},
			{"id": "ruler", "title": "Régua (Linha Métrica Esmagadora)", "desc": "Varre a tela a partir do lado com mais inimigos."},
			{"id": "pi_constant", "title": "Constante Pi (Passiva)", "desc": "Expande o raio do Compasso e a área do Transferidor."},
			{"id": "euler_e", "title": "Número de Euler (Passiva)", "desc": "Aumenta a velocidade de rotação e reduz tempo de recarga das ferramentas."},
			{"id": "pythagoras", "title": "Pitágoras (Passiva)", "desc": "Aumenta a velocidade de locomoção cartesiana do herói."},
			{"id": "nutrition", "title": "Caderno Novo (+30 HP Max & Cura)", "desc": "Restaura todas as folhas de vida e aumenta o HP máximo."}
		]
		
		var manager := player.get_node_or_null("WeaponManager") as WeaponManager if player else null
		if manager:
			pool = pool.filter(func(option):
				if option.id == "pi_constant" and not manager.can_offer_pi_constant():
					return false
				return manager.get_weapon_level(option.id) < WeaponManager.EVOLVED_LEVEL and manager.get_passive_level(option.id) < 5
			)
		pool.shuffle()
		var selected = pool.slice(0, 3)
		
		for opt in selected:
			var btn = Button.new()
			btn.text = opt.title + "\n" + opt.desc
			btn.custom_minimum_size = Vector2(620, 96)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.add_theme_constant_override("h_separation", 18)
			btn.add_theme_font_size_override("font_size", 16)
			btn.add_theme_color_override("font_color", Color("#f4f6fb"))
			btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
			var card_style := StyleBoxFlat.new()
			card_style.bg_color = Color("#18263b")
			card_style.border_color = Color("#4d7192")
			card_style.set_border_width_all(2)
			card_style.set_corner_radius_all(10)
			card_style.content_margin_left = 20
			card_style.content_margin_right = 20
			card_style.content_margin_top = 12
			card_style.content_margin_bottom = 12
			btn.add_theme_stylebox_override("normal", card_style)
			var hover_style := card_style.duplicate()
			hover_style.bg_color = Color("#263c58")
			hover_style.border_color = Color("#f4d77a")
			btn.add_theme_stylebox_override("hover", hover_style)
			var opt_id: String = opt.id
			btn.icon = ability_icons.get(opt_id)
			btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 32)
			btn.pressed.connect(func():
				var was_maxed: bool = false
				if opt_id == "pencil" and player:
					var before_manager := player.get_node_or_null("WeaponManager") as WeaponManager
					was_maxed = before_manager != null and before_manager.get_weapon_level("pencil") >= 8
				_apply_upgrade(opt_id)
				var reached_max: bool = false
				if opt_id == "pencil" and not was_maxed and player:
					var after_manager := player.get_node_or_null("WeaponManager") as WeaponManager
					reached_max = after_manager != null and after_manager.get_weapon_level("pencil") >= 8
				close_level_up()
				if reached_max:
					_open_trajectory_editor()
			)
			upgrade_container.add_child(btn)

func _apply_upgrade(upgrade_id: String) -> void:
	var wm: WeaponManager = null
	if player:
		wm = player.get_node_or_null("WeaponManager") as WeaponManager
		
	match upgrade_id:
		"pencil", "compass", "set_square", "protractor", "ruler":
			if wm:
				wm.add_weapon(upgrade_id)
		"pi_constant", "euler_e", "pythagoras":
			if wm:
				wm.add_passive(upgrade_id)
		"nutrition":
			if player:
				nutrition_upgrades += 1
				player.max_hp += 30.0
				player.current_hp = player.max_hp
				player.hp_changed.emit(player.current_hp, player.max_hp)
				
	update_equipment_display()

func close_level_up() -> void:
	if level_up_panel:
		level_up_panel.hide()
	get_tree().paused = false

func add_kill() -> void:
	kill_count += 1
	if kill_label:
		kill_label.text = "Eliminações: %d" % kill_count

func _on_player_died() -> void:
	get_tree().paused = true
	if victory_panel:
		victory_panel.hide()
	if game_over_panel:
		game_over_panel.show()
		
	var mins: int = int(survival_time / 60.0)
	var secs: int = int(fmod(survival_time, 60.0))
	if stats_label:
		var lvl = player.level if player else 1
		stats_label.text = "Tempo Sobrevivido: %02d:%02d | Inimigos Eliminados: %d | Nível: %d" % [mins, secs, kill_count, lvl]
	if coord_stats_label:
		coord_stats_label.text = "Última Coordenada Cartesiana: (%d, %d)" % [last_coord.x, last_coord.y]

func show_victory() -> void:
	if game_over_panel and game_over_panel.visible:
		return
	get_tree().paused = true
	if victory_panel:
		victory_panel.show()
	if victory_stats_label:
		var mins: int = int(survival_time / 60.0)
		var secs: int = int(fmod(survival_time, 60.0))
		var lvl: int = player.level if player else 1
		victory_stats_label.text = "Tempo: %02d:%02d  •  Eliminações: %d  •  Nível: %d" % [mins, secs, kill_count, lvl]

func continue_after_victory() -> void:
	if victory_panel:
		victory_panel.hide()
	get_tree().paused = false

func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
