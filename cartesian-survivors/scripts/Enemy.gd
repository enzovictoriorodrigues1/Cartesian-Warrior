extends CharacterBody2D

@export var move_speed: float = 80.0
@export var health: float = 20.0
@export var contact_damage: float = 12.0
@export var variant: String = "square"
@export var is_miniboss: bool = false
@export var is_boss: bool = false
@export var gem_scene: PackedScene = preload("res://scenes/ExperienceGem.tscn")
@export var boss_token_scene: PackedScene = preload("res://scenes/BossToken.tscn")
@export var math_pickup_scene: PackedScene = preload("res://scenes/MathPickup.tscn")

var player: CharacterBody2D
var is_dead: bool = false
var miniboss_attack_cooldown: float = 2.0
var miniboss_telegraph: float = 0.0
var miniboss_dash_time: float = 0.0
var miniboss_dash_direction: Vector2 = Vector2.ZERO
var warning_line: Line2D
var max_health: float
var art_frame_offset: int
var animation_time := 0.0
var phase_two := false
@onready var art: Sprite2D = $Art

@onready var contact_area: Area2D = $ContactArea

const VARIANT_STATS := {
	"square": {"name": "Quadrado", "speed": 84.0, "health": 44.0, "damage": 19.0, "radius": 23.0},
	"triangle": {"name": "Triângulo Vetor", "speed": 134.0, "health": 39.0, "damage": 24.0, "radius": 23.0},
	"diamond": {"name": "Losango Interceptor", "speed": 114.0, "health": 66.0, "damage": 29.0, "radius": 26.0},
	"pentagon": {"name": "Pentágono Pulso", "speed": 72.0, "health": 96.0, "damage": 33.0, "radius": 29.0},
	"hexagon": {"name": "Hexágono Cerco", "speed": 66.0, "health": 142.0, "damage": 38.0, "radius": 32.0},
	"heptagon": {"name": "Heptágono Estilhaço", "speed": 95.0, "health": 180.0, "damage": 42.0, "radius": 34.0},
	"octagon": {"name": "Octógono Bastião", "speed": 52.0, "health": 260.0, "damage": 50.0, "radius": 37.0}
}

const MINIBOSS_STATS := {
	"nonagon": {"name": "Nonágono Vetor", "speed": 86.0, "health": 260.0, "damage": 34.0, "radius": 62.0},
	"hendecagon": {"name": "Hendecágono Cerco", "speed": 62.0, "health": 340.0, "damage": 40.0, "radius": 72.0}
}

# Quarter Bosses (Stat Checks at 3, 6, 9, 12 min) — bigger, stronger minibosses
const QUARTER_BOSS_STATS := {
	"quarter_1": {"name": "Guardião do Quadrante I", "speed": 72.0, "health": 1750.0, "damage": 58.0, "radius": 85.0},
	"quarter_2": {"name": "Guardião do Quadrante II", "speed": 67.0, "health": 2550.0, "damage": 70.0, "radius": 95.0},
	"quarter_3": {"name": "Guardião do Quadrante III", "speed": 62.0, "health": 3700.0, "damage": 82.0, "radius": 105.0},
	"quarter_4": {"name": "Guardião do Quadrante IV", "speed": 57.0, "health": 5200.0, "damage": 98.0, "radius": 115.0}
}

const BOSS_STATS := {
	"dodecagon": {"name": "Guardião Dodecágono", "speed": 98.0, "health": 2100.0, "damage": 62.0, "radius": 85.0},
	"decagon": {"name": "Titã Decágono", "speed": 78.0, "health": 2850.0, "damage": 72.0, "radius": 94.0}
}
const ART_ROWS := {
	"square": 0, "triangle": 1, "diamond": 2, "pentagon": 3, "hexagon": 4,
	"heptagon": 5, "octagon": 6, "nonagon": 7, "hendecagon": 8,
	"dodecagon": 9, "decagon": 10,
	# A folha de sprites tem 11 linhas (0-10): guardiões reutilizam as artes
	# dos chefes finais, alternando entre elas.
	"quarter_1": 9, "quarter_2": 10, "quarter_3": 9, "quarter_4": 10
}

const BOSS_HP_BAR_WIDTH := 142.0
const MINIBOSS_HP_BAR_WIDTH := 98.0
const QUARTER_BOSS_HP_BAR_WIDTH := 120.0
const HP_BAR_HEIGHT := 9.0
const HP_BAR_PADDING := 2.0
const HP_BAR_BG_COLOR := Color("#27243a")
const HP_BAR_NORMAL_COLOR := Color("#ffcb59")
const HP_BAR_PHASE2_COLOR := Color("#ea4e58")

func configure_variant(new_variant: String, miniboss: bool = false, boss: bool = false) -> void:
	variant = new_variant
	is_miniboss = miniboss
	is_boss = boss
	if is_node_ready():
		_apply_variant_look_and_stats()

func _ready() -> void:
	add_to_group("enemies")
	if is_boss:
		add_to_group("bosses")
	elif is_miniboss:
		add_to_group("minibosses")
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	_apply_variant_look_and_stats()
	if is_miniboss or is_boss:
		warning_line = Line2D.new()
		warning_line.width = 8.0 if is_boss else 5.0
		warning_line.default_color = Color(1.0, 0.45, 0.2, 0.85)
		warning_line.visible = false
		add_child(warning_line)

func _apply_variant_look_and_stats() -> void:
	var data: Dictionary = VARIANT_STATS.get(variant, VARIANT_STATS["square"])
	if is_boss:
		data = BOSS_STATS.get(variant, BOSS_STATS["dodecagon"])
	elif is_miniboss:
		if variant.begins_with("quarter_"):
			data = QUARTER_BOSS_STATS.get(variant, QUARTER_BOSS_STATS["quarter_1"])
		else:
			data = MINIBOSS_STATS.get(variant, MINIBOSS_STATS["nonagon"])
	move_speed = float(data["speed"]) * BalanceConfig.enemy_speed_multiplier
	health = float(data["health"])
	contact_damage = float(data["damage"]) * BalanceConfig.enemy_contact_damage_multiplier
	if is_miniboss and not variant.begins_with("quarter_"):
		health *= BalanceConfig.miniboss_health_multiplier
	elif is_boss:
		health *= BalanceConfig.boss_health_multiplier
	else:
		health *= BalanceConfig.enemy_health_multiplier

	# Apply meta upgrade: Fractal boss HP reduction
	if (is_miniboss or is_boss):
		var shop := MetaShop.acquire()
		var fractal_reduction: float = shop.get_boss_hp_reduction()
		if fractal_reduction > 0.0:
			health *= (1.0 - fractal_reduction)
	var ui := get_tree().get_first_node_in_group("ui")
	var time_mins: float = 0.0
	if ui and ui.has_method("get_survival_time"):
		time_mins = ui.get_survival_time() / 60.0
	if not is_miniboss and not is_boss:
		health *= 1.0 + time_mins * BalanceConfig.regular_health_growth_per_minute + pow(maxf(0.0, time_mins - 3.0), 1.45) * 0.38
		contact_damage *= 1.0 + time_mins * BalanceConfig.regular_damage_growth_per_minute
		move_speed *= minf(1.72, 1.0 + time_mins * 0.034)
	elif is_miniboss and not variant.begins_with("quarter_"):
		health *= 1.0 + time_mins * 0.55
		contact_damage *= 1.0 + time_mins * 0.25
		move_speed *= minf(1.50, 1.0 + time_mins * 0.021)
	if has_node("/root/GameState") and get_node("/root/GameState").demo_mode:
		health *= 0.45
		contact_damage *= 0.45
		move_speed *= 0.80
	max_health = health
	var radius := float(data["radius"])
	var collider := $CollisionShape2D.shape as CircleShape2D
	collider.radius = radius * 0.86 if is_miniboss or is_boss else radius
	art.scale = Vector2.ONE * radius / 11.5
	var frame_count: int = art.hframes * art.vframes
	art_frame_offset = clampi(int(ART_ROWS.get(variant, 0)) * art.hframes, 0, maxi(frame_count - 2, 0))
	art.frame = art_frame_offset
	if is_miniboss or is_boss:
		var title := get_node_or_null("TitleLabel") as Label
		if title == null:
			title = Label.new()
			title.name = "TitleLabel"
			add_child(title)
		var prefix: String
		if is_boss:
			prefix = "Chefe   "
		elif variant.begins_with("quarter_"):
			prefix = "Guardião   "
		else:
			prefix = "Minichefe   "
		title.text = prefix + data.get("name", variant.capitalize())
		title.position = Vector2(-radius * 1.55, -radius * 1.55 - 40.0)
		title.size.x = radius * 3.1
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_color_override("font_outline_color", Color("#27243a"))
		title.add_theme_constant_override("outline_size", 6)
		title.add_theme_font_size_override("font_size", 23 if is_boss else 18)

func _draw() -> void:
	if not (is_miniboss or is_boss) or max_health <= 0.0:
		return
	var width := BOSS_HP_BAR_WIDTH
	if is_boss:
		width = BOSS_HP_BAR_WIDTH
	elif variant.begins_with("quarter_"):
		width = QUARTER_BOSS_HP_BAR_WIDTH
	else:
		width = MINIBOSS_HP_BAR_WIDTH
	var box := Rect2(-width * 0.5, -art.scale.y * 17.0 - 10.0, width, HP_BAR_HEIGHT)
	draw_rect(box, HP_BAR_BG_COLOR)
	box = box.grow(-HP_BAR_PADDING)
	box.size.x *= clampf(health / max_health, 0.0, 1.0)
	draw_rect(box, HP_BAR_PHASE2_COLOR if phase_two else HP_BAR_NORMAL_COLOR)

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as CharacterBody2D
		if not is_instance_valid(player):
			return
	var direction := (player.global_position - global_position).normalized()
	if is_miniboss or is_boss:
		_process_elite_attack(delta, direction)
	else:
		velocity = direction * move_speed
	animation_time += delta
	var frame_count: int = art.hframes * art.vframes
	art.frame = clampi(art_frame_offset + (int(animation_time * (9.0 if phase_two else 5.0)) % 2), 0, maxi(frame_count - 1, 0))
	move_and_slide()
	if contact_area.overlaps_body(player) and player.has_method("take_damage"):
		player.take_damage(contact_damage * delta)

func _process_elite_attack(delta: float, target_direction: Vector2) -> void:
	if miniboss_dash_time > 0.0:
		miniboss_dash_time -= delta
		velocity = miniboss_dash_direction * _dash_speed()
		if miniboss_dash_time <= 0.0:
			miniboss_attack_cooldown = 0.8 if phase_two else 1.6
			warning_line.hide()
			art.modulate = Color("#ff9a9f") if phase_two else Color.WHITE
		return
	if miniboss_telegraph > 0.0:
		miniboss_telegraph -= delta
		velocity = Vector2.ZERO
		if miniboss_telegraph <= 0.0:
			miniboss_dash_time = _dash_duration()
		return
	miniboss_attack_cooldown -= delta
	if miniboss_attack_cooldown <= 0.0 and target_direction != Vector2.ZERO:
		miniboss_dash_direction = target_direction
		miniboss_telegraph = 0.65 if phase_two else 0.9
		warning_line.points = PackedVector2Array([Vector2.ZERO, Vector2(_dash_speed() * _dash_duration(), 0.0)])
		warning_line.rotation = target_direction.angle()
		warning_line.show()
		art.modulate = Color("#ffc077")
	else:
		velocity = target_direction * move_speed * 0.65

func _dash_speed() -> float:
	if phase_two:
		return 570.0 * BalanceConfig.elite_dash_speed_multiplier
	return (455.0 if is_boss else 360.0) * BalanceConfig.elite_dash_speed_multiplier

func _dash_duration() -> float:
	return 0.62 if is_boss else 0.45

func take_damage(amount: float) -> void:
	if is_dead:
		return
	health -= amount
	if is_boss and not phase_two and health <= max_health * 0.5:
		phase_two = true
		art.modulate = Color("#ff9a9f")
	queue_redraw()
	if health <= 0.0:
		is_dead = true
		remove_from_group("enemies")
		call_deferred("_die_deferred")

func is_sector_boss() -> bool:
	return is_miniboss and variant.begins_with("quarter_")

func _die_deferred() -> void:
	var drop_parent := get_parent()
	var death_position := global_position
	var sector_boss := is_sector_boss()
	if gem_scene and drop_parent:
		var gem_count: int
		if is_boss:
			gem_count = BalanceConfig.boss_xp_gems
		elif variant.begins_with("quarter_"):
			gem_count = BalanceConfig.quarter_boss_xp_gems
		elif is_miniboss:
			gem_count = BalanceConfig.miniboss_xp_gems
		else:
			gem_count = BalanceConfig.common_xp_gems
		var death_q := QuarterManager.get_quarter_index_at(death_position)
		var q_xp_mult := QuarterManager.get_xp_multiplier(death_q)
		for i in range(gem_count):
			var gem := gem_scene.instantiate() as Node2D
			if gem:
				if "xp_value" in gem:
					gem.xp_value *= q_xp_mult
				drop_parent.add_child(gem)
				var offset := Vector2.ZERO if gem_count == 1 else Vector2.from_angle(TAU * float(i) / float(gem_count)) * 26.0
				gem.global_position = death_position + offset
	var ui := get_tree().get_first_node_in_group("ui")
	var survival_time: float = 0.0
	if ui and ui.has_method("get_survival_time"):
		survival_time = ui.get_survival_time()
	var late_pickup_scale := clampf(1.0 - (survival_time / 900.0) * 0.70, 0.30, 1.0)
	var pickup_chance: float = (BalanceConfig.math_pickup_drop_chance + MetaShop.acquire().get_math_pickup_chance_bonus()) * QuarterManager.get_drop_multiplier(QuarterManager.get_quarter_index_at(death_position)) * late_pickup_scale
	if math_pickup_scene and drop_parent and not bool(get_meta("suppress_math_pickup_drop", false)) and randf() < pickup_chance:
		var pickup := math_pickup_scene.instantiate() as Area2D
		if pickup:
			var effects: Array[String] = ["heal", "xp", "damage"]
			pickup.effect = effects[randi_range(0, effects.size() - 1)]
			drop_parent.add_child(pickup)
			pickup.global_position = death_position + Vector2(18.0, 0.0)
	if (is_boss or sector_boss) and boss_token_scene and drop_parent:
		var token := boss_token_scene.instantiate() as Node2D
		if token:
			drop_parent.add_child(token)
			token.global_position = death_position
	if ui and ui.has_method("add_kill"):
		ui.add_kill()

	if is_boss:
		# Chefe final derrotado: vitória.
		if ui and ui.has_method("show_victory"):
			ui.show_victory()
	elif sector_boss:
		# Apenas chefes de setor liberam quadrante e dão baú.
		var demo_state := get_node_or_null("/root/GameState")
		if demo_state and demo_state.demo_mode and demo_state.demo_pending_next_quarter >= 0:
			var next_q: int = demo_state.demo_pending_next_quarter
			demo_state.demo_pending_next_quarter = -1
			while QuarterManager.unlocked_quarters <= next_q:
				QuarterManager.unlock_next_quarter()
			var demo_player := get_tree().get_first_node_in_group("player") as Node2D
			if demo_player:
				var sx := 1.0 if next_q == 0 or next_q == 3 else -1.0
				var sy := -1.0 if next_q == 0 or next_q == 1 else 1.0
				demo_player.global_position = Vector2(sx * 360.0, sy * 360.0)
		else:
			QuarterManager.on_miniboss_killed(survival_time)
		if ui and ui.has_method("notify_sector_boss_defeated"):
			ui.notify_sector_boss_defeated(variant)
		var chest_manager := get_tree().get_first_node_in_group("map_chest_manager")
		if chest_manager and chest_manager.has_method("spawn_miniboss_chest"):
			chest_manager.spawn_miniboss_chest(death_position)
	elif is_miniboss:
		QuarterManager.grant_chest_token()
		var chest_manager := get_tree().get_first_node_in_group("map_chest_manager")
		if chest_manager and chest_manager.has_method("spawn_miniboss_chest"):
			chest_manager.spawn_miniboss_chest(death_position)
	queue_free()
