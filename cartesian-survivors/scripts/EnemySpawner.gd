extends Node2D

@export var player: CharacterBody2D
@export var enemy_scene: PackedScene
@export var spawn_radius: float = 900.0
# Ajuste estes valores em scripts/BalanceConfig.gd


var elapsed_time: float = 0.0
var spawn_timer: float = 0.0
var miniboss_index := 0
var boss_index := 0

# Quarter boss schedule (stat checks) - 4, 8, 12 minutes (Q2, Q3, Q4; Q1 starts unlocked)
var quarter_boss_schedule: Array[float] = [240.0, 480.0, 720.0]
var quarter_boss_spawned: Array[bool] = []

# Regular miniboss schedule - frequent elites every 30-45 seconds.
# They do NOT unlock sectors; only quarter bosses do.
var next_miniboss_time: float = 30.0

# Final boss at 15 min
var boss_time: float = 900.0  # 15 minutes (end of game)
var boss_spawned: bool = false

# Chefes ativos: cada tipo tem seu próprio portão, para um não atrasar o outro.
var active_miniboss: Node = null
var active_quarter_boss: Node = null
var active_boss: Node = null

func _ready() -> void:
	add_to_group("enemy_spawner")
	if has_node("/root/GameState") and get_node("/root/GameState").demo_mode:
		spawn_radius = 620.0
	quarter_boss_spawned.resize(quarter_boss_schedule.size())
	quarter_boss_spawned.fill(false)
	next_miniboss_time = _roll_miniboss_interval()
	boss_time = BalanceConfig.boss_interval
	if not is_instance_valid(player):
		player = get_node_or_null("../Player") as CharacterBody2D
	if not enemy_scene:
		enemy_scene = preload("res://scenes/Enemy.tscn")

func _process(delta: float) -> void:
	_manage_offscreen_enemies()

	if not is_instance_valid(player):
		player = get_node_or_null("../Player") as CharacterBody2D
		return
	elapsed_time += delta
	spawn_timer += delta

	var is_demo: bool = has_node("/root/GameState") and bool(get_node("/root/GameState").demo_mode)
	if not is_demo:
		# Check quarter boss schedule (stat checks at 4, 8, 12 min)
		for i in range(quarter_boss_schedule.size()):
			if not quarter_boss_spawned[i] and elapsed_time >= quarter_boss_schedule[i] and not is_instance_valid(active_quarter_boss):
				active_quarter_boss = _spawn_quarter_boss(i)
				quarter_boss_spawned[i] = true

		# Regular minibosses every 30-45 seconds (in addition to quarter bosses)
		if elapsed_time >= next_miniboss_time and not is_instance_valid(active_miniboss):
			active_miniboss = _spawn_miniboss()
			# Agenda a partir de agora: evita "estoque" de minibosses atrasados.
			next_miniboss_time = elapsed_time + _roll_miniboss_interval()

		# Check final boss schedule (15 min = end of game)
		if not boss_spawned and elapsed_time >= boss_time and not is_instance_valid(active_boss):
			active_boss = _spawn_boss()
			boss_spawned = true

	var interval := maxf(BalanceConfig.spawn_interval_min, BalanceConfig.spawn_interval_start - (elapsed_time / 60.0 * BalanceConfig.spawn_interval_reduction_per_minute))
	var shop := MetaShop.shared()
	if shop:
		interval *= shop.get_spawn_rate_multiplier()
	if is_demo:
		interval *= 0.65
	interval = maxf(0.15, interval)
	if spawn_timer >= interval:
		spawn_timer = 0.0
		spawn_spawn_wave()

func _random_variant() -> String:
	var roll := randf()
	if elapsed_time < 60.0:
		return "triangle" if roll < 0.30 else "square"
	if elapsed_time < 150.0:
		if roll < 0.18: return "triangle"
		if roll < 0.38: return "diamond"
		if roll < 0.52: return "pentagon"
		return "square"
	if elapsed_time < 300.0:
		if roll < 0.16: return "triangle"
		if roll < 0.34: return "diamond"
		if roll < 0.52: return "pentagon"
		if roll < 0.76: return "hexagon"
		return "heptagon"
	if roll < 0.12: return "triangle"
	if roll < 0.26: return "diamond"
	if roll < 0.42: return "pentagon"
	if roll < 0.62: return "hexagon"
	if roll < 0.82: return "heptagon"
	return "octagon"

func _spawn_position(distance: float = -1.0) -> Vector2:
	var half := BalanceConfig.world_half_size - Vector2(48.0, 48.0)
	var fallback := Vector2(clampf(player.global_position.x, -half.x, half.x), clampf(player.global_position.y, -half.y, half.y))
	for _attempt in range(12):
		var angle := randf() * TAU
		var radius := randf_range(spawn_radius * 0.8, spawn_radius) if distance < 0.0 else distance
		var pos := player.global_position + Vector2(cos(angle), sin(angle)) * radius
		pos.x = clampf(pos.x, -half.x, half.x)
		pos.y = clampf(pos.y, -half.y, half.y)
		if QuarterManager.is_quarter_unlocked(QuarterManager.get_quarter_index_at(pos)):
			return pos
	return fallback

func _roll_miniboss_interval() -> float:
	return randf_range(BalanceConfig.miniboss_interval_min, BalanceConfig.miniboss_interval_max)

func _spawn_miniboss() -> Node:
	var variant := "nonagon" if miniboss_index % 2 == 0 else "hendecagon"
	miniboss_index += 1
	return _spawn_enemy(variant, true)

func _spawn_boss() -> Node:
	var variant := "dodecagon" if boss_index % 2 == 0 else "decagon"
	boss_index += 1
	var enemy := _spawn_enemy(variant, false, true)
	var ui := get_tree().get_first_node_in_group("ui")
	if ui and ui.has_method("notify_final_boss_spawned"):
		ui.notify_final_boss_spawned()
	return enemy

func spawn_demo_sector_boss(quarter_index: int) -> void:
	_spawn_quarter_boss(quarter_index)

func spawn_pocket_final_boss() -> void:
	if not is_instance_valid(active_boss):
		active_boss = _spawn_boss()

func _spawn_quarter_boss(quarter_index: int) -> Node:
	var variant := "quarter_%d" % (quarter_index + 1)
	var enemy := _spawn_enemy(variant, true)  # Quarter bosses are minibosses (is_miniboss = true)
	var ui := get_tree().get_first_node_in_group("ui")
	if ui and ui.has_method("notify_sector_boss_spawned"):
		ui.notify_sector_boss_spawned(quarter_index)
	return enemy

func _spawn_enemy(variant: String, miniboss: bool = false, boss: bool = false) -> Node:
	if not enemy_scene or not is_instance_valid(player):
		return null
	var enemy := enemy_scene.instantiate() as CharacterBody2D
	if not enemy:
		return null
	if enemy.has_method("configure_variant"):
		enemy.configure_variant(variant, miniboss, boss)
	if "player" in enemy:
		enemy.player = player
	enemy.position = get_parent().to_local(_spawn_position(spawn_radius if miniboss or boss else -1.0))
	get_parent().add_child(enemy)
	return enemy

func spawn_spawn_wave() -> void:
	if not enemy_scene or not is_instance_valid(player): return
	var is_demo: bool = has_node("/root/GameState") and get_node("/root/GameState").demo_mode
	var active_count := get_tree().get_nodes_in_group("enemies").size()
	var available := (65 if is_demo else BalanceConfig.max_active_enemies) - active_count
	if available <= 0: return
	var count := mini(available, clampi((3 if is_demo else 1) + int(elapsed_time / BalanceConfig.spawn_wave_growth_seconds), 1, (8 if is_demo else BalanceConfig.spawn_wave_max_count)))
	for i in range(count):
		_spawn_enemy(_random_variant())

func _manage_offscreen_enemies() -> void:
	if not is_instance_valid(player): return
	var camera = get_viewport().get_camera_2d()
	var cam_pos = camera.global_position if camera else player.global_position
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy = node as Node2D
		if not is_instance_valid(enemy) or enemy.is_in_group("minibosses") or enemy.is_in_group("bosses"):
			continue
		if enemy.global_position.distance_to(cam_pos) > 1200.0:
			# Reposition offscreen enemy closer onscreen
			enemy.global_position = _spawn_position(randf_range(700.0, 950.0))
