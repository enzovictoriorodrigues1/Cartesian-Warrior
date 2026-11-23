extends Node2D

@export var player: CharacterBody2D
@export var enemy_scene: PackedScene
@export var spawn_radius: float = 900.0
@export var despawn_radius: float = 1800.0
# Ajuste estes valores em scripts/BalanceConfig.gd


var elapsed_time: float = 0.0
var spawn_timer: float = 0.0
var next_miniboss_time: float
var miniboss_index := 0
var boss_index := 0

func _ready() -> void:
	next_miniboss_time = BalanceConfig.miniboss_interval
	if not is_instance_valid(player):
		player = get_node_or_null("../Player") as CharacterBody2D
	if not enemy_scene:
		enemy_scene = preload("res://scenes/Enemy.tscn")

func _process(delta: float) -> void:
	_manage_offscreen_enemies()

	if not is_instance_valid(player):
		player = get_node_or_null("../Player") as CharacterBody2D
		return
	_despawn_distant_enemies()
	elapsed_time += delta
	spawn_timer += delta
	if QuarterManager.can_spawn_boss() and get_tree().get_nodes_in_group("bosses").is_empty():
		if _spawn_boss():
			QuarterManager.mark_boss_spawned()
	if elapsed_time >= next_miniboss_time and get_tree().get_nodes_in_group("minibosses").is_empty():
		_spawn_miniboss()
		next_miniboss_time = elapsed_time + BalanceConfig.miniboss_interval
	var interval := maxf(BalanceConfig.spawn_interval_min, BalanceConfig.spawn_interval_start - (elapsed_time / 60.0 * BalanceConfig.spawn_interval_reduction_per_minute))
	if spawn_timer >= interval:
		spawn_timer = 0.0
		spawn_spawn_wave()

func _despawn_distant_enemies() -> void:
	var cutoff_squared: float = despawn_radius * despawn_radius
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if not is_instance_valid(enemy) or enemy.is_in_group("minibosses") or enemy.is_in_group("bosses"):
			continue
		if enemy.global_position.distance_squared_to(player.global_position) > cutoff_squared:
			enemy.queue_free()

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
	var candidate := player.global_position
	for attempt in range(12):
		var angle := randf() * TAU
		var radius := randf_range(spawn_radius * 0.8, spawn_radius) if distance < 0.0 else distance
		candidate = player.global_position + Vector2(cos(angle), sin(angle)) * radius
		if QuarterManager.is_quarter_unlocked(QuarterManager.get_quarter_index_at(candidate)):
			return candidate
	return QuarterManager.constrain_position(player.global_position, candidate)

func _spawn_miniboss() -> void:
	var variant := "nonagon" if miniboss_index % 2 == 0 else "hendecagon"
	miniboss_index += 1
	_spawn_enemy(variant, true)

func _spawn_boss() -> bool:
	var variant := "dodecagon" if boss_index % 2 == 0 else "decagon"
	boss_index += 1
	return _spawn_enemy(variant, false, true)

func _spawn_enemy(variant: String, miniboss: bool = false, boss: bool = false) -> bool:
	if not enemy_scene or not is_instance_valid(player):
		return false
	var enemy := enemy_scene.instantiate() as CharacterBody2D
	if not enemy:
		return false
	if enemy.has_method("configure_variant"):
		enemy.configure_variant(variant, miniboss, boss)
	if "player" in enemy:
		enemy.player = player
	enemy.position = get_parent().to_local(_spawn_position(spawn_radius if miniboss or boss else -1.0))
	get_parent().add_child(enemy)
	return true

func spawn_spawn_wave() -> void:
	if not enemy_scene or not is_instance_valid(player): return
	var active_count := get_tree().get_nodes_in_group("enemies").size()
	var available := BalanceConfig.max_active_enemies - active_count
	if available <= 0: return
	var count := mini(available, clampi(1 + int(elapsed_time / BalanceConfig.spawn_wave_growth_seconds), 1, BalanceConfig.spawn_wave_max_count))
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
