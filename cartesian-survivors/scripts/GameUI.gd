class_name GameUI extends Control

@onready var hp_bar: ProgressBar = $CanvasLayer/MarginContainer/TopBar/HBoxContainer/HPBar
@onready var hp_label: Label = $CanvasLayer/MarginContainer/TopBar/HBoxContainer/HPBar/Label
@onready var xp_bar: ProgressBar = $CanvasLayer/MarginContainer/TopBar/XPBar
@onready var level_label: Label = $CanvasLayer/MarginContainer/TopBar/LevelLabel
@onready var time_label: Label = $CanvasLayer/MarginContainer/TopBar/TimeLabel
@onready var quarter_label: Label = $CanvasLayer/MarginContainer/TopBar/QuarterIndicator
@onready var kill_label: Label = $CanvasLayer/MarginContainer/TopBar/KillLabel
@onready var minimap: Control = $CanvasLayer/Minimap

@onready var equipment_panel: PanelContainer = $CanvasLayer/EquipmentPanel
@onready var weapons_row: HBoxContainer = $CanvasLayer/EquipmentPanel/Margin/VBox/WeaponsRow
@onready var passives_row: HBoxContainer = $CanvasLayer/EquipmentPanel/Margin/VBox/PassivesRow
@onready var weapons_label: Label = $CanvasLayer/EquipmentPanel/Margin/VBox/WeaponsLabel
@onready var passives_label: Label = $CanvasLayer/EquipmentPanel/Margin/VBox/PassivesLabel

@onready var level_up_panel: Control = $CanvasLayer/LevelUpPanel
@onready var upgrade_title: Label = $CanvasLayer/LevelUpPanel/CenterContainer/ContentBox/Title
@onready var upgrade_container: HBoxContainer = $CanvasLayer/LevelUpPanel/CenterContainer/ContentBox/UpgradeContainer
@onready var auto_upgrade_button: Button = $CanvasLayer/LevelUpPanel/CenterContainer/ContentBox/AutoUpgradeButton

@onready var pause_panel: Control = $CanvasLayer/PausePanel
@onready var pause_title: Label = $CanvasLayer/PausePanel/PauseCenter/PauseBox/PauseTitle
@onready var resume_button: Button = $CanvasLayer/PausePanel/PauseCenter/PauseBox/ResumeButton
@onready var pause_auto_upgrade_button: Button = $CanvasLayer/PausePanel/PauseCenter/PauseBox/PauseAutoUpgradeButton
@onready var pause_restart_button: Button = $CanvasLayer/PausePanel/PauseCenter/PauseBox/PauseRestartButton
@onready var pause_menu_button: Button = $CanvasLayer/PausePanel/PauseCenter/PauseBox/PauseMenuButton
@onready var game_over_panel: Control = $CanvasLayer/GameOverPanel
@onready var game_over_title: Label = $CanvasLayer/GameOverPanel/CenterContainer/GameOverBox/GameOverTitle
@onready var stats_label: Label = $CanvasLayer/GameOverPanel/CenterContainer/GameOverBox/StatsLabel
@onready var coord_stats_label: Label = $CanvasLayer/GameOverPanel/CenterContainer/GameOverBox/CoordStatsLabel
@onready var restart_button: Button = $CanvasLayer/GameOverPanel/CenterContainer/GameOverBox/ButtonContainer/RestartButton
@onready var menu_button: Button = $CanvasLayer/GameOverPanel/CenterContainer/GameOverBox/ButtonContainer/MenuButton

var player: CharacterBody2D
var survival_time: float = 0.0
var kill_count: int = 0
var last_coord: Vector2i = Vector2i.ZERO
var trajectory_mode: bool = false
var mimic_challenge: Control
var mimic_buff_badge: Label
var damage_buff_badge: Label
var victory_panel: Control
const MIMIC_CHALLENGE = preload("res://scripts/MimicChallenge.gd")
var trajectory_points: PackedVector2Array = PackedVector2Array()
var trajectory_overlay: ColorRect
var trajectory_hint: Label
var trajectory_save_button: Button
var trajectory_clear_button: Button
var pause_trajectory_button: Button
var boss_banner: PanelContainer
var boss_banner_label: Label
var boss_banner_tween: Tween
var pause_stats: PanelContainer
var pause_stats_label: Label

const ABILITY_ATLAS = preload("res://assets/Arts/habilidades.png")
const MIMIC_ICON = preload("res://assets/Arts/bau-mimic.png")
const WEAPON_IDS := ["pencil", "compass", "set_square", "protractor", "ruler"]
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
}
var ability_icons: Dictionary = {}
var nutrition_upgrades: int = 0
## Quando ligado, cada nível/baú/desafio escolhe uma melhoria automaticamente.
var auto_upgrade_enabled: bool = false

func get_survival_time() -> float:
	return survival_time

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
	theme = Icons.ui_theme
	_load_ability_icons()
	_apply_icon_labels()
	quarter_label.hide()
	if pause_panel:
		pause_panel.hide()
	if resume_button:
		resume_button.pressed.connect(_resume_game)
	if auto_upgrade_button:
		auto_upgrade_button.pressed.connect(func(): _set_auto_upgrade(not auto_upgrade_enabled))
		var auto_style := StyleBoxFlat.new()
		auto_style.bg_color = Color("#152238")
		auto_style.border_color = Color("#6bc56a")
		auto_style.set_border_width_all(2)
		auto_style.set_corner_radius_all(10)
		auto_upgrade_button.add_theme_stylebox_override("normal", auto_style)
		var auto_hover := auto_style.duplicate()
		auto_hover.bg_color = Color("#1e3a2c")
		auto_upgrade_button.add_theme_stylebox_override("hover", auto_hover)
		var auto_pressed := auto_style.duplicate()
		auto_pressed.bg_color = Color("#122a1f")
		auto_upgrade_button.add_theme_stylebox_override("pressed", auto_pressed)
	if pause_auto_upgrade_button:
		pause_auto_upgrade_button.pressed.connect(func(): _set_auto_upgrade(not auto_upgrade_enabled))
		var pause_box := pause_auto_upgrade_button.get_parent()
		if pause_box:
			pause_trajectory_button = Button.new()
			pause_trajectory_button.text = Icons.with("pencil", "Editar trajetória do Lápis")
			pause_trajectory_button.custom_minimum_size = pause_auto_upgrade_button.custom_minimum_size
			pause_trajectory_button.visible = false
			pause_trajectory_button.pressed.connect(func():
				if pause_panel:
					pause_panel.hide()
				_open_trajectory_editor()
			)
			pause_box.add_child(pause_trajectory_button)
			pause_box.move_child(pause_trajectory_button, pause_auto_upgrade_button.get_index() + 1)
	if pause_restart_button:
		pause_restart_button.pressed.connect(_on_restart_pressed)
	if pause_menu_button:
		pause_menu_button.pressed.connect(_on_menu_pressed)
	if level_up_panel:
		level_up_panel.hide()
	if game_over_panel:
		game_over_panel.hide()
	_create_trajectory_ui()
	_create_boss_banner()
	_show_first_time_quarter_tutorial()
	_create_pause_stats()
	mimic_challenge = MIMIC_CHALLENGE.new()
	$CanvasLayer.add_child(mimic_challenge)
	if restart_button:
		restart_button.pressed.connect(_on_restart_pressed)
	if menu_button:
		menu_button.pressed.connect(_on_menu_pressed)
	call_deferred("_setup_player")

func _apply_icon_labels() -> void:
	hp_label.text = Icons.with("heart", "100 / 100 HP")
	level_label.text = Icons.with("graduation-cap", "Nível: 1")
	time_label.text = Icons.with("timer", "Tempo: 00:00")
	kill_label.text = Icons.with("skull", "Eliminações: 0")
	quarter_label.text = Icons.with("compass", quarter_label.text)
	weapons_label.text = Icons.with("swords", "ARMAS ATIVAS:")
	passives_label.text = Icons.with("layers", "UPGRADES PASSIVOS:")
	upgrade_title.text = Icons.around("sparkles", "EVOLUÇÃO CARTESIANA")
	pause_title.text = Icons.around("pause", "JOGO PAUSADO")
	resume_button.text = Icons.with("play", "Continuar (Esc)")
	pause_restart_button.text = Icons.with("refresh-cw", "Reiniciar partida")
	pause_menu_button.text = Icons.with("home", "Menu principal")
	_refresh_auto_upgrade_buttons()
	game_over_title.text = Icons.around("skull", "FIM DE JOGO")
	restart_button.text = Icons.with("refresh-cw", "JOGAR NOVAMENTE")
	menu_button.text = Icons.with("home", "MENU PRINCIPAL")

func _create_trajectory_ui() -> void:
	trajectory_overlay = ColorRect.new()
	trajectory_overlay.name = "TrajectoryOverlay"
	trajectory_overlay.color = Color(0.03, 0.03, 0.05, 0.94)
	trajectory_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trajectory_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	trajectory_overlay.visible = false
	trajectory_overlay.draw.connect(_draw_trajectory_overlay)
	$CanvasLayer.add_child(trajectory_overlay)
	trajectory_hint = Label.new()
	trajectory_hint.text = Icons.with("pencil", "DESENHE A TRAJETÓRIA DO LÁPIS — arraste para desenhar")
	trajectory_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trajectory_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	trajectory_hint.offset_top = 24.0
	trajectory_hint.offset_bottom = 64.0
	trajectory_overlay.add_child(trajectory_hint)
	trajectory_save_button = Button.new()
	trajectory_save_button.text = Icons.with("save", "Salvar trajetória")
	trajectory_save_button.custom_minimum_size = Vector2(220.0, 48.0)
	trajectory_save_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	trajectory_save_button.offset_left = -244.0
	trajectory_save_button.offset_top = -72.0
	trajectory_save_button.offset_right = -24.0
	trajectory_save_button.offset_bottom = -24.0
	trajectory_save_button.pressed.connect(_save_trajectory)
	trajectory_overlay.add_child(trajectory_save_button)
	trajectory_clear_button = Button.new()
	trajectory_clear_button.text = Icons.with("rotate-ccw", "Usar tiro reto")
	trajectory_clear_button.custom_minimum_size = Vector2(200.0, 48.0)
	trajectory_clear_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	trajectory_clear_button.offset_left = -460.0
	trajectory_clear_button.offset_top = -72.0
	trajectory_clear_button.offset_right = -260.0
	trajectory_clear_button.offset_bottom = -24.0
	trajectory_clear_button.pressed.connect(_clear_trajectory)
	trajectory_overlay.add_child(trajectory_clear_button)

## Banner no topo da tela para avisos de chefe (útil para jogadores novos).
func _create_boss_banner() -> void:
	boss_banner = PanelContainer.new()
	boss_banner.name = "BossBanner"
	boss_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	boss_banner.offset_left = 320.0
	boss_banner.offset_right = -320.0
	boss_banner.offset_top = 88.0
	boss_banner.offset_bottom = 166.0
	boss_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	boss_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_banner.z_index = 50
	boss_banner.visible = false

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.12, 0.96)
	style.border_color = Color("#ff8a4c")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	boss_banner.add_theme_stylebox_override("panel", style)

	boss_banner_label = Label.new()
	boss_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	boss_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	boss_banner_label.add_theme_font_size_override("font_size", 17)
	boss_banner_label.add_theme_color_override("font_color", Color("#f7f8fc"))
	boss_banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_banner.add_child(boss_banner_label)
	$CanvasLayer.add_child(boss_banner)

func show_boss_banner(icon_name: String, title: String, hint: String, accent: Color) -> void:
	if boss_banner == null:
		return
	boss_banner_label.text = "%s %s\n%s" % [Icons.glyph(icon_name), title, hint]
	var style := boss_banner.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.border_color = accent
	boss_banner.add_theme_stylebox_override("panel", style)
	boss_banner.show()
	boss_banner.modulate.a = 0.0
	if boss_banner_tween and boss_banner_tween.is_valid():
		boss_banner_tween.kill()
	boss_banner_tween = create_tween()
	boss_banner_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	boss_banner_tween.tween_property(boss_banner, "modulate:a", 1.0, 0.25)
	boss_banner_tween.tween_interval(4.5)
	boss_banner_tween.tween_property(boss_banner, "modulate:a", 0.0, 0.6)
	boss_banner_tween.tween_callback(boss_banner.hide)

func notify_sector_boss_spawned(quarter_index: int) -> void:
	show_boss_banner("triangle-alert", "CHEFE DO SETOR %d APARECEU!" % (quarter_index + 1),
		"Derrote-o para liberar o próximo quadrante. Ele deixa baú e token de XP.",
		Color("#ff8a4c"))

func notify_sector_boss_defeated(_variant: String = "") -> void:
	var q_idx := mini(QuarterManager.unlocked_quarters - 1, QuarterManager.QUARTERS.size() - 1)
	var xp_pct := int(round((QuarterManager.get_xp_multiplier(q_idx) - 1.0) * 100.0))
	show_boss_banner("shield-check", "CHEFE DERROTADO — Q%d LIBERADO!" % (q_idx + 1),
		"Lá dentro: +%d%% XP, +%d Conhecimento e um baú de boas-vindas!" % [xp_pct, q_idx + 1],
		Color("#6bc56a"))

func notify_final_boss_spawned() -> void:
	show_boss_banner("skull", "CHEFE FINAL APARECEU!",
		"Derrote-o para vencer a partida. Use tudo o que aprendeu até aqui.",
		Color("#ff4e58"))

func _show_first_time_quarter_tutorial() -> void:
	if has_node("/root/GameState"):
		if GameState.quarter_tutorial_shown:
			return
		GameState.quarter_tutorial_shown = true
	show_boss_banner("compass", "PLANO CARTESIANO — QUADRANTES",
		"Você começa no Q1 (Funções). Derrote os chefes de setor a cada 4 min para liberar Q2 (4m), Q3 (8m) e Q4 (12m).",
		Color("#58b6ff"))

## Painel de status exibido no lado esquerdo quando o jogo é pausado (Esc).
func _create_pause_stats() -> void:
	if pause_panel == null:
		return
	pause_stats = PanelContainer.new()
	pause_stats.name = "PauseStats"
	pause_stats.set_anchors_preset(Control.PRESET_TOP_LEFT)
	pause_stats.offset_left = 40.0
	pause_stats.offset_top = 190.0
	pause_stats.offset_right = 470.0
	pause_stats.offset_bottom = 190.0
	pause_stats.custom_minimum_size = Vector2(430, 0)
	pause_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.12, 0.93)
	style.border_color = Color("#3d5c7d")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 18.0
	style.content_margin_bottom = 18.0
	pause_stats.add_theme_stylebox_override("panel", style)
	pause_panel.add_child(pause_stats)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	pause_stats.add_child(vbox)

	var title := Label.new()
	title.text = Icons.with("user", "SEUS STATUS")
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#f4d77a"))
	vbox.add_child(title)
	vbox.add_child(HSeparator.new())

	pause_stats_label = Label.new()
	pause_stats_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	pause_stats_label.custom_minimum_size = Vector2(390, 0)
	pause_stats_label.add_theme_font_size_override("font_size", 15)
	pause_stats_label.add_theme_color_override("font_color", Color("#d7e0ee"))
	pause_stats_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(pause_stats_label)

func _refresh_pause_stats() -> void:
	if pause_trajectory_button and is_instance_valid(player):
		var wm_t := player.get_node_or_null("WeaponManager") as WeaponManager
		pause_trajectory_button.visible = wm_t != null and wm_t.get_weapon_level("pencil") >= WeaponManager.EVOLVED_LEVEL
	if pause_stats_label == null or not is_instance_valid(player):
		return
	var wm := player.get_node_or_null("WeaponManager") as WeaponManager
	var gs := get_node_or_null("/root/GameState")
	var char_name := "Euler (P1)"
	if gs:
		var data: Dictionary = gs.CHARACTERS.get(gs.selected_character, {})
		char_name = data.get("name", char_name)
	var speed: float = player.move_speed * BalanceConfig.player_move_speed_multiplier
	if wm:
		speed += wm.get_movement_bonus()
	var mins := int(survival_time / 60.0)
	var secs := int(fmod(survival_time, 60.0))
	var coord := Vector2i(roundi(player.global_position.x / 32.0), roundi(-player.global_position.y / 32.0))
	var lines: Array[String] = []
	lines.append("Personagem: %s" % char_name)
	lines.append("HP: %d / %d" % [int(player.current_hp), int(player.max_hp)])
	lines.append("Velocidade: %d" % int(speed))
	lines.append("Coleta: %d" % int(player.collection_radius))
	lines.append("Nível: %d  •  XP: %d / %d" % [player.level, int(player.xp), int(player.next_level_xp)])
	lines.append("Tempo: %02d:%02d  •  Kills: %d" % [mins, secs, kill_count])
	lines.append("Posição: (%d, %d)" % [coord.x, coord.y])
	lines.append("")
	lines.append("ARMAS")
	if wm and not wm.active_weapons.is_empty():
		for id in wm.active_weapons.keys():
			lines.append("  %s — Nv.%d" % [ABILITY_NAMES.get(id, id), int(wm.active_weapons[id])])
	else:
		lines.append("  Nenhuma")
	lines.append("")
	lines.append("PASSIVAS")
	if wm and not wm.active_passives.is_empty():
		for id in wm.active_passives.keys():
			lines.append("  %s — Nv.%d" % [ABILITY_NAMES.get(id, id), int(wm.active_passives[id])])
	else:
		lines.append("  Nenhuma")
	lines.append("")
	lines.append("Dano: ×%.2f" % (wm.get_total_damage_multiplier() if wm else 1.0))
	if wm and wm.mimic_boost_remaining > 0.0:
		lines.append("Mimic: ×%.1f por %ds" % [WeaponManager.MIMIC_POWER_MULTIPLIER, ceili(wm.mimic_boost_remaining)])
	if wm and wm.damage_boost_remaining > 0.0:
		lines.append("Somatório: +%d%% por %ds" % [int(round((WeaponManager.DAMAGE_BOOST_MULTIPLIER - 1.0) * 100.0)), ceili(wm.damage_boost_remaining)])
	var text := ""
	for line in lines:
		text += line + "\n"
	pause_stats_label.text = text
	# O painel acompanha a altura do conteúdo em vez de esticar até o rodapé.
	pause_stats.size = Vector2(430.0, 0.0)

func _draw_trajectory_overlay() -> void:
	if trajectory_mode and trajectory_points.size() > 1:
		for i in range(1, trajectory_points.size()):
			trajectory_overlay.draw_line(trajectory_points[i - 1], trajectory_points[i], Color(0.25, 0.85, 1.0), 5.0, true)

func _input(event: InputEvent) -> void:
	if not trajectory_mode or trajectory_overlay == null or not trajectory_overlay.visible:
		return
	if trajectory_save_button and trajectory_save_button.get_global_rect().has_point(trajectory_overlay.get_global_mouse_position()):
		return
	if trajectory_clear_button and trajectory_clear_button.get_global_rect().has_point(trajectory_overlay.get_global_mouse_position()):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			trajectory_points.clear()
			trajectory_points.append(event.position)
		else:
			if trajectory_points.size() > 1:
				trajectory_points.append(event.position)
			trajectory_overlay.queue_redraw()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if trajectory_points.is_empty() or trajectory_points[trajectory_points.size() - 1].distance_to(event.position) >= 8.0:
			trajectory_points.append(event.position)
			trajectory_overlay.queue_redraw()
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

func _clear_trajectory() -> void:
	if player:
		var wm := player.get_node_or_null("WeaponManager") as WeaponManager
		if wm:
			wm.pencil_trajectory.clear()
	trajectory_points.clear()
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
		# Sincroniza a HUD: o Player emite hp_changed/xp_changed no _ready,
		# antes desta conexão existir (P2 com bônus meta ficava em 100/100).
		_on_hp_changed(player.current_hp, player.max_hp)
		_on_xp_changed(player.xp, player.next_level_xp)
		if level_label:
			level_label.text = Icons.with("graduation-cap", "Nível: %d" % player.level)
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
	if equipment_panel:
		equipment_panel.visible = not pause_now
	if pause_now:
		_refresh_pause_stats()

func _resume_game() -> void:
	if pause_panel:
		pause_panel.hide()
	if equipment_panel:
		equipment_panel.show()
	get_tree().paused = false

func _process(delta: float) -> void:
	if quarter_label and player:
		var qm = get_node_or_null("/root/QuarterManager")
		if qm:
			quarter_label.text = Icons.with("compass", qm.get_hud_text(player.global_position))
	if player and (is_instance_valid(mimic_buff_badge) or is_instance_valid(damage_buff_badge)):
		var manager := player.get_node_or_null("WeaponManager") as WeaponManager
		if manager:
			if is_instance_valid(mimic_buff_badge):
				mimic_buff_badge.text = Icons.with("flask-conical", "×%.1f %ds" % [WeaponManager.MIMIC_POWER_MULTIPLIER, ceili(manager.mimic_boost_remaining)])
			if is_instance_valid(damage_buff_badge):
				damage_buff_badge.text = Icons.with("sigma", "%ds" % ceili(manager.damage_boost_remaining))
	if not get_tree().paused:
		survival_time += delta
		var mins: int = int(survival_time / 60.0)
		var secs: int = int(fmod(survival_time, 60.0))
		if time_label:
			time_label.text = Icons.with("timer", "Tempo: %02d:%02d" % [mins, secs])

		if player:
			var pos: Vector2 = player.global_position
			# Mantém a última coordenada para as estatísticas de fim de jogo; não há rótulo na HUD.
			last_coord = Vector2i(roundi(pos.x / 32.0), roundi(-pos.y / 32.0))

func _on_hp_changed(current: float, max_val: float) -> void:
	if hp_bar:
		hp_bar.max_value = max_val
		hp_bar.value = current
	if hp_label:
		hp_label.text = Icons.with("heart", "%d / %d HP" % [int(current), int(max_val)])

func _on_xp_changed(current: float, max_val: float) -> void:
	if xp_bar:
		xp_bar.max_value = max_val
		xp_bar.value = current

func _on_leveled_up(new_level: int) -> void:
	if level_label:
		level_label.text = Icons.with("graduation-cap", "Nível: %d" % new_level)
	show_level_up_choices()

func update_equipment_display() -> void:
	if not weapons_row or not passives_row:
		return

	for child in weapons_row.get_children():
		child.free()
	for child in passives_row.get_children():
		child.free()

	var wm: WeaponManager = null
	if player:
		wm = player.get_node_or_null("WeaponManager") as WeaponManager

	var active_w = wm.active_weapons if wm else {"pencil": 1}
	var active_p = wm.active_passives if wm else {}

	for w_id in active_w.keys():
		_create_ability_badge(weapons_row, w_id, active_w[w_id], Color("#2699e5"))

	mimic_buff_badge = null
	damage_buff_badge = null
	if wm and wm.mimic_boost_remaining > 0.0:
		mimic_buff_badge = _create_slot_badge(passives_row, MIMIC_ICON, "×%.1f %ds" % [WeaponManager.MIMIC_POWER_MULTIPLIER, ceili(wm.mimic_boost_remaining)], Color("#ffcb59"), "Bônus do mimic: poder ×%.1f por %d segundos." % [WeaponManager.MIMIC_POWER_MULTIPLIER, int(WeaponManager.MIMIC_BOOST_DURATION)])
	if wm and wm.damage_boost_remaining > 0.0:
		damage_buff_badge = _create_slot_badge(passives_row, null, "Σ %ds" % ceili(wm.damage_boost_remaining), Color("#ff8a4c"), "Somatório: +%d%% de dano por %d segundos." % [int(round((WeaponManager.DAMAGE_BOOST_MULTIPLIER - 1.0) * 100.0)), int(WeaponManager.DAMAGE_BOOST_DURATION)])
	for p_id in active_p.keys():
		_create_ability_badge(passives_row, p_id, active_p[p_id], Color("#d9b226"))
	if nutrition_upgrades > 0:
		_create_ability_badge(passives_row, "nutrition", nutrition_upgrades, Color("#d9b226"))

func _create_ability_badge(parent: HBoxContainer, id: String, level: int, tint: Color) -> void:
	_create_slot_badge(parent, ability_icons.get(id), "Nv.%d" % level, tint, ABILITY_NAMES.get(id, id))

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

	if icon:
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

func grant_station_skill_point(quarter_index: int = 0) -> void:
	var q_tier := maxi(1, quarter_index + 1)
	var bonus_xp := 75.0 * float(q_tier)
	var bonus_heal := 15.0 * float(maxi(0, quarter_index))
	if is_instance_valid(player):
		if player.has_method("add_xp"):
			player.add_xp(bonus_xp)
		if bonus_heal > 0.0 and player.has_method("heal"):
			player.heal(bonus_heal)
	show_level_up_choices("Desafio Q%d resolvido! (+%d XP) Escolha uma habilidade" % [q_tier, int(bonus_xp)])

func show_level_up_choices(title: String = "Evolução cartesiana! Escolha uma melhoria") -> void:
	var manager := player.get_node_or_null("WeaponManager") as WeaponManager if player else null
	# Modo automático: escolhe e aplica na hora, sem pausar o jogo.
	if auto_upgrade_enabled:
		var auto_id := _auto_pick_upgrade(manager)
		if auto_id != "":
			_apply_upgrade(auto_id)
			show_boss_banner("zap", "UPGRADE AUTOMÁTICO",
				"%s aprimorado." % ABILITY_NAMES.get(auto_id, auto_id),
				Color("#6bc56a"))
		return
	get_tree().paused = true
	upgrade_title.text = Icons.with("sparkles", title)
	upgrade_title.add_theme_font_size_override("font_size", 30)
	upgrade_title.add_theme_color_override("font_color", Color("#f4d77a"))
	if level_up_panel:
		level_up_panel.show()

	if upgrade_container:
		for child in upgrade_container.get_children():
			child.queue_free()

		var pool := _upgrade_pool(manager)
		pool.shuffle()
		var selected = pool.slice(0, 3)

		for opt in selected:
			var opt_id: String = opt.id
			var option_icon: String = {
				"pencil": "pencil",
				"compass": "compass",
				"set_square": "ruler",
				"protractor": "orbit",
				"ruler": "ruler",
				"pi_constant": "pi",
				"euler_e": "chart-line",
				"pythagoras": "triangle",
				"nutrition": "heart-pulse",
			}.get(opt_id, "sparkles")

			var card := Button.new()
			card.custom_minimum_size = Vector2(500, 340)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.focus_mode = Control.FOCUS_NONE
			card.add_theme_color_override("font_color", Color("#f4f6fb"))
			var card_style := StyleBoxFlat.new()
			card_style.bg_color = Color("#18263b")
			card_style.border_color = Color("#4d7192")
			card_style.set_border_width_all(2)
			card_style.set_corner_radius_all(12)
			card.add_theme_stylebox_override("normal", card_style)
			var hover_style := card_style.duplicate()
			hover_style.bg_color = Color("#263c58")
			hover_style.border_color = Color("#f4d77a")
			card.add_theme_stylebox_override("hover", hover_style)
			var pressed_style := hover_style.duplicate()
			pressed_style.bg_color = Color("#1d3049")
			card.add_theme_stylebox_override("pressed", pressed_style)

			var content := VBoxContainer.new()
			content.anchor_right = 1.0
			content.anchor_bottom = 1.0
			content.offset_left = 20.0
			content.offset_top = 16.0
			content.offset_right = -20.0
			content.offset_bottom = -16.0
			content.add_theme_constant_override("separation", 8)
			content.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(content)

			# Moldura do sprite pixel-art da habilidade (lápis, número de Euler etc.).
			var icon_frame := PanelContainer.new()
			icon_frame.custom_minimum_size = Vector2(76, 76)
			icon_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var icon_style := StyleBoxFlat.new()
			icon_style.bg_color = Color("#0d1626")
			icon_style.border_color = Color("#3d5c7d")
			icon_style.set_border_width_all(1)
			icon_style.set_corner_radius_all(8)
			icon_frame.add_theme_stylebox_override("panel", icon_style)
			content.add_child(icon_frame)

			var icon_view := TextureRect.new()
			icon_view.texture = ability_icons.get(opt_id)
			icon_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon_view.custom_minimum_size = Vector2(64, 64)
			icon_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_frame.add_child(icon_view)

			var title_label := Label.new()
			title_label.text = Icons.with(option_icon, opt.title)
			title_label.add_theme_font_size_override("font_size", 19)
			title_label.add_theme_color_override("font_color", Color("#f4f6fb"))
			title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			content.add_child(title_label)

			var desc_label := Label.new()
			desc_label.text = opt.desc
			desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			desc_label.add_theme_font_size_override("font_size", 14)
			desc_label.add_theme_color_override("font_color", Color("#a9b8cc"))
			desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			content.add_child(desc_label)

			var stat_label := Label.new()
			stat_label.text = _upgrade_stat_text(opt_id, manager)
			stat_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			stat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			stat_label.add_theme_font_size_override("font_size", 14)
			stat_label.add_theme_color_override("font_color", Color("#8fe6a8"))
			stat_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			content.add_child(stat_label)

			var spacer := Control.new()
			spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
			spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			content.add_child(spacer)

			var level_text := ""
			if manager:
				if opt_id in WEAPON_IDS:
					var current_w: int = manager.get_weapon_level(opt_id)
					level_text = "Nv. %d → %d" % [current_w, mini(current_w + 1, WeaponManager.EVOLVED_LEVEL)]
				elif opt_id != "nutrition":
					var current_p: int = manager.get_passive_level(opt_id)
					level_text = "Nv. %d → %d" % [current_p, mini(current_p + 1, WeaponManager.MAX_PASSIVE_LEVEL)]
			if opt_id == "nutrition":
				level_text = "HP +30"
			if level_text != "":
				var lvl_tag := Label.new()
				lvl_tag.text = level_text
				lvl_tag.add_theme_font_size_override("font_size", 13)
				lvl_tag.add_theme_color_override("font_color", Color("#f4d77a"))
				lvl_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				lvl_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
				content.add_child(lvl_tag)

			card.pressed.connect(func():
				var was_maxed: bool = false
				if opt_id == "pencil" and player:
					var before_manager := player.get_node_or_null("WeaponManager") as WeaponManager
					was_maxed = before_manager != null and before_manager.get_weapon_level("pencil") >= WeaponManager.EVOLVED_LEVEL
				_apply_upgrade(opt_id)
				var reached_max: bool = false
				if opt_id == "pencil" and not was_maxed and player:
					var after_manager := player.get_node_or_null("WeaponManager") as WeaponManager
					reached_max = after_manager != null and after_manager.get_weapon_level("pencil") >= WeaponManager.EVOLVED_LEVEL
				close_level_up()
				if reached_max:
					_open_trajectory_editor()
			)
			upgrade_container.add_child(card)

## Lista de melhorias ainda disponíveis para o jogador.
func _upgrade_pool(manager: WeaponManager) -> Array:
	var pool := [
		{"id": "pencil", "title": "Lápis (Traço Reto de Grafite)", "desc": "Dispara grafite em linha reta. Níveis maiores aumentam dano e perfuração."},
		{"id": "compass", "title": "Compasso (Circunferência 360°)", "desc": "Ponta e agulha metálicas orbitam em raio circular fatiando em volta."},
		{"id": "set_square", "title": "Esquadro (Ângulos de 90°)", "desc": "Derruba esquadros giratórios sobre grupos de inimigos."},
		{"id": "protractor", "title": "Transferidor (Leque de 18°)", "desc": "Dispara mini transferidores em leque a cada 18°, até completar meio círculo (180°) no nível máximo."},
		{"id": "ruler", "title": "Régua (Linha Métrica Esmagadora)", "desc": "Varre a tela a partir do lado com mais inimigos."},
		{"id": "pi_constant", "title": "Constante Pi (Passiva)", "desc": "Expande o raio do Compasso e a área do Transferidor."},
		{"id": "euler_e", "title": "Número de Euler (Passiva)", "desc": "Aumenta a velocidade de rotação e reduz tempo de recarga das ferramentas."},
		{"id": "pythagoras", "title": "Pitágoras (Passiva)", "desc": "Aumenta a velocidade de locomoção cartesiana do herói."},
		{"id": "nutrition", "title": "Caderno Novo (+30 HP Max & Cura)", "desc": "Restaura todas as folhas de vida e aumenta o HP máximo."}
	]
	if manager:
		pool = pool.filter(func(option):
			if option.id in WEAPON_IDS:
				return manager.get_weapon_level(option.id) < WeaponManager.EVOLVED_LEVEL
			return manager.get_passive_level(option.id) < WeaponManager.MAX_PASSIVE_LEVEL
		)
	return pool

## Escolha do modo automático. Evita o Lápis no nível de evolução, porque a
## evolução dele exige desenhar a trajetória manualmente.
func _auto_pick_upgrade(manager: WeaponManager) -> String:
	var pool := _upgrade_pool(manager)
	pool = pool.filter(func(option):
		if option.id == "pencil" and manager:
			return manager.get_weapon_level("pencil") + 1 < WeaponManager.EVOLVED_LEVEL
		return true
	)
	if pool.is_empty():
		return ""
	# Com a vida baixa, prioriza o Caderno Novo (cura total + HP máximo).
	if player and player.current_hp < player.max_hp * 0.5:
		for option in pool:
			if option.id == "nutrition":
				return "nutrition"
	pool.shuffle()
	return String(pool[0].id)

func _set_auto_upgrade(enabled: bool) -> void:
	auto_upgrade_enabled = enabled
	_refresh_auto_upgrade_buttons()
	if not enabled:
		return
	# Se a tela de escolha estiver aberta, resolve na hora.
	if level_up_panel and level_up_panel.visible:
		var manager := player.get_node_or_null("WeaponManager") as WeaponManager if player else null
		var auto_id := _auto_pick_upgrade(manager)
		if auto_id != "":
			_apply_upgrade(auto_id)
			show_boss_banner("zap", "UPGRADE AUTOMÁTICO",
				"%s aprimorado." % ABILITY_NAMES.get(auto_id, auto_id),
				Color("#6bc56a"))
		close_level_up()

func _refresh_auto_upgrade_buttons() -> void:
	if auto_upgrade_button:
		auto_upgrade_button.text = Icons.with("zap",
			"Upgrade automático: LIGADO" if auto_upgrade_enabled else "Ativar upgrade automático")
	if pause_auto_upgrade_button:
		pause_auto_upgrade_button.text = Icons.with("zap",
			"Upgrade automático: LIGADO" if auto_upgrade_enabled else "Upgrade automático: desligado")

## Prévia do que o próximo nível daquele item melhora, exibida no card.
func _upgrade_stat_text(opt_id: String, manager: WeaponManager) -> String:
	var level := 0
	if manager:
		if opt_id in WEAPON_IDS:
			level = manager.get_weapon_level(opt_id)
		elif opt_id != "nutrition":
			level = manager.get_passive_level(opt_id)
	var next := level + 1
	var parts: Array[String] = []
	match opt_id:
		"pencil":
			parts.append("Dano +%d" % int(BalanceConfig.pencil_damage_per_level))
			parts.append("Velocidade +10%")
			if next == 4 or next == 7:
				parts.append("Recarga -0,1s")
			if next == 4 or next == 6 or next == 8 or next == 10:
				parts.append("+1 projétil")
			if next % 3 == 0:
				parts.append("Perfuração +1")
			if next >= WeaponManager.EVOLVED_LEVEL:
				parts.append("Evolução: desenhe a trajetória")
		"compass":
			parts.append("Dano +%d" % int(BalanceConfig.compass_damage_per_level))
			parts.append("Raio +12")
			if next == 3 or next == 7:
				parts.append("Giro +0,5")
			if next == 4 or next == 8:
				parts.append("+1 ponto orbital")
			if next >= WeaponManager.EVOLVED_LEVEL:
				parts.append("4 pontos orbitais")
		"set_square":
			parts.append("Dano +%d" % int(BalanceConfig.set_square_damage_per_level))
			if next == 3 or next == 5 or next == 7 or next == 9:
				parts.append("+1 esquadro")
			if next == 4:
				parts.append("Recarga -0,3s")
			elif next == 8:
				parts.append("Recarga -0,4s")
		"protractor":
			parts.append("Dano +%d" % int(BalanceConfig.protractor_damage_per_level))
			var prev_steps := roundi(lerpf(1.0, 5.0, float(maxi(0, next - 2)) / float(WeaponManager.EVOLVED_LEVEL - 1)))
			var next_steps := roundi(lerpf(1.0, 5.0, float(next - 1) / float(WeaponManager.EVOLVED_LEVEL - 1)))
			if next_steps > prev_steps:
				parts.append("+%d projéteis (±18°)" % ((next_steps - prev_steps) * 2))
			if next == 5:
				parts.append("Recarga -0,5s")
			elif next == 9:
				parts.append("Recarga -0,3s")
		"ruler":
			parts.append("Dano +%d" % int(BalanceConfig.ruler_damage_per_level))
			if next == 3:
				parts.append("Recarga -0,4s")
			elif next == 7:
				parts.append("Recarga -0,9s")
			if next == 9:
				parts.append("Varre os dois lados")
		"pi_constant":
			parts.append("Raio +20 (Compasso/Transferidor)")
		"euler_e":
			parts.append("Recarga -0,08s (Lápis)")
			parts.append("Giro +0,35")
			parts.append("Ferramentas -0,25s")
		"pythagoras":
			parts.append("Velocidade +20")
		"nutrition":
			parts.append("HP máx. +30")
			parts.append("Cura total")
	if parts.is_empty():
		return ""
	return "  •  ".join(parts)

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
		kill_label.text = Icons.with("skull", "Eliminações: %d" % kill_count)

func _on_player_died() -> void:
	get_tree().paused = true
	if game_over_panel:
		game_over_panel.show()

	var mins: int = int(survival_time / 60.0)
	var secs: int = int(fmod(survival_time, 60.0))
	if stats_label:
		var lvl = player.level if player else 1
		stats_label.text = "%s Tempo: %02d:%02d  |  %s Inimigos: %d  |  %s Nível: %d" % [
			Icons.glyph("timer"), mins, secs,
			Icons.glyph("skull"), kill_count,
			Icons.glyph("graduation-cap"), lvl]
	if coord_stats_label:
		coord_stats_label.text = Icons.with("map-pin", "Última Coordenada Cartesiana: (%d, %d)" % [last_coord.x, last_coord.y])

## Chamado pelo Enemy quando o chefe final morre.
func show_victory() -> void:
	if is_instance_valid(victory_panel) and victory_panel.visible:
		return
	get_tree().paused = true
	if not is_instance_valid(victory_panel):
		victory_panel = _create_victory_panel()
	var mins: int = int(survival_time / 60.0)
	var secs: int = int(fmod(survival_time, 60.0))
	var stats := victory_panel.get_node_or_null("Center/VBox/Stats") as Label
	if stats:
		var lvl: int = player.level if player else 1
		stats.text = "%s Tempo: %02d:%02d  |  %s Inimigos: %d  |  %s Nível: %d" % [
			Icons.glyph("timer"), mins, secs,
			Icons.glyph("skull"), kill_count,
			Icons.glyph("graduation-cap"), lvl]
	victory_panel.show()

func _create_victory_panel() -> Control:
	var panel := ColorRect.new()
	panel.name = "VictoryPanel"
	panel.color = Color(0.04, 0.05, 0.09, 0.93)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.z_index = 200
	$CanvasLayer.add_child(panel)

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)

	var box := VBoxContainer.new()
	box.name = "VBox"
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	var title := Label.new()
	title.text = Icons.around("trophy", "PLANO CONQUISTADO!")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color("#f4d77a"))
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = Icons.with("check", "Você derrotou o chefe final.")
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 22)
	box.add_child(subtitle)

	var stats := Label.new()
	stats.name = "Stats"
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 20)
	box.add_child(stats)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	box.add_child(buttons)

	var again := Button.new()
	again.text = Icons.with("refresh-cw", "Jogar de novo")
	again.custom_minimum_size = Vector2(220, 52)
	again.pressed.connect(_on_restart_pressed)
	buttons.add_child(again)

	var menu := Button.new()
	menu.text = Icons.with("home", "Menu")
	menu.custom_minimum_size = Vector2(220, 52)
	menu.pressed.connect(_on_menu_pressed)
	buttons.add_child(menu)
	return panel

func _on_restart_pressed() -> void:
	get_tree().paused = false
	QuarterManager.reset()
	get_tree().reload_current_scene()

func _on_menu_pressed() -> void:
	get_tree().paused = false
	QuarterManager.reset()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
