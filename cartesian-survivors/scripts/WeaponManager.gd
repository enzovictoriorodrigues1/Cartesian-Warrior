class_name WeaponManager extends Node2D

@export var player: CharacterBody2D
var active_weapons: Dictionary = {"pencil": 1}
var active_passives: Dictionary = {}
var cooldowns: Dictionary = {"set_square": 0.0, "protractor": 0.0, "ruler": 0.0}
var compass_angle: float = 0.0
var mimic_boost_remaining := 0.0
var protractor_hits: Array[Area2D] = []
var compass_hit: Area2D
var origin_charge_time: float = 0.0
var pencil_trajectory: PackedVector2Array = PackedVector2Array()
const HITBOX_SCRIPT = preload("res://scripts/WeaponHitbox.gd")
const EVOLVED_LEVEL: int = 8
const PI_RADIUS_PER_LEVEL: float = 20.0
const MIMIC_BOOST_DURATION: float = 30.0
const PROTRACTOR_BASE_RADIUS: float = 150.0

func _ready() -> void:
	if not player:
		player = get_parent() as CharacterBody2D
	if not player:
		player = get_tree().get_first_node_in_group("player") as CharacterBody2D

func _process(delta: float) -> void:
	if not is_instance_valid(player) or get_tree().paused:
		return
	if mimic_boost_remaining > 0.0:
		mimic_boost_remaining = maxf(0.0, mimic_boost_remaining - delta)
		if is_zero_approx(mimic_boost_remaining):
			mimic_boost_remaining = 0.0
			_refresh_mimic_effects()
	
	# Update meta cache
	_meta_cache_time = maxf(0.0, _meta_cache_time - delta)
	
	global_position = player.global_position
	if get_weapon_level("compass") > 0:
		_process_compass(delta)
	for weapon_id in ["set_square", "protractor", "ruler"]:
		if get_weapon_level(weapon_id) <= 0:
			continue
		cooldowns[weapon_id] += delta
		var reduction: float = get_passive_power("euler_e") * 0.25
		var interval: float = max(0.4, (_base_cooldown(weapon_id) - reduction) * _get_meta_cooldown_multiplier())
		if cooldowns[weapon_id] >= interval:
			cooldowns[weapon_id] = 0.0
			match weapon_id:
				"set_square": _fire_set_square()
				"protractor": _fire_protractor()
				"ruler": _fire_ruler()
	_process_origin_zone(delta)

func _base_cooldown(id: String) -> float:
	match id:
		"set_square": return 2.8
		"protractor": return 3.2
		"ruler": return 4.0
	return 2.0

func add_weapon(id: String) -> void:
	if not ["pencil", "compass", "set_square", "protractor", "ruler"].has(id):
		push_warning("Unknown weapon id: " + id)
		return
	active_weapons[id] = mini(EVOLVED_LEVEL, get_weapon_level(id) + 1)
	if id == "compass":
		_rebuild_compass()

func add_passive(id: String) -> void:
	if not ["pi_constant", "euler_e", "pythagoras"].has(id):
		return
	var previous_level := get_passive_level(id)
	active_passives[id] = mini(5, previous_level + 1)
	if get_passive_level(id) == previous_level:
		return
	if id == "pi_constant":
		_rebuild_compass()
		_refresh_protractors()
	elif id == "euler_e":
		_update_pencil_cooldown()
		_refresh_protractors()

func get_weapon_level(id: String) -> int:
	return int(active_weapons.get(id, 0))

func get_passive_level(id: String) -> int:
	return int(active_passives.get(id, 0))

func get_power_multiplier() -> float:
	return 10.0 if mimic_boost_remaining > 0.0 else 1.0

func get_passive_power(id: String) -> float:
	return get_passive_level(id) * get_power_multiplier()

func grant_mimic_boost() -> void:
	var was_active := mimic_boost_remaining > 0.0
	mimic_boost_remaining = MIMIC_BOOST_DURATION
	if not was_active:
		_refresh_mimic_effects()

func _refresh_mimic_effects() -> void:
	_rebuild_compass()
	_refresh_protractors()
	_update_pencil_cooldown()
	var ui := get_tree().get_first_node_in_group("ui")
	if ui:
		ui.update_equipment_display()

func get_movement_bonus() -> float:
	return get_passive_power("pythagoras") * 20.0

func _meta_damage_multiplier() -> float:
	var shop := MetaShop.new()
	shop.load_data()
	var multiplier := 1.0 + float(shop.upgrades.get("damage", 0)) * 0.08
	shop.free()
	return multiplier

func _meta_cooldown_multiplier() -> float:
	var shop := MetaShop.new()
	shop.load_data()
	var multiplier := maxf(0.5, 1.0 - float(shop.upgrades.get("cooldown", 0)) * 0.05)
	shop.free()
	return multiplier

# Cached meta multipliers to avoid creating MetaShop every frame
var _cached_damage_multiplier: float = 1.0
var _cached_cooldown_multiplier: float = 1.0
var _meta_cache_time: float = 0.0
const META_CACHE_DURATION: float = 1.0

func _get_meta_damage_multiplier() -> float:
	if _meta_cache_time <= 0.0:
		_cached_damage_multiplier = _meta_damage_multiplier()
		_cached_cooldown_multiplier = _meta_cooldown_multiplier()
		_meta_cache_time = META_CACHE_DURATION
	return _cached_damage_multiplier

func _get_meta_cooldown_multiplier() -> float:
	if _meta_cache_time <= 0.0:
		_cached_damage_multiplier = _meta_damage_multiplier()
		_cached_cooldown_multiplier = _meta_cooldown_multiplier()
		_meta_cache_time = META_CACHE_DURATION
	return _cached_cooldown_multiplier

# Cached meta multipliers to avoid creating MetaShop every frame
var _cached_damage_multiplier: float = 1.0
var _cached_cooldown_multiplier: float = 1.0
var _meta_cache_time: float = 0.0
const META_CACHE_DURATION: float = 1.0

func _get_meta_damage_multiplier() -> float:
	if _meta_cache_time <= 0.0:
		_cached_damage_multiplier = _meta_damage_multiplier()
		_cached_cooldown_multiplier = _meta_cooldown_multiplier()
		_meta_cache_time = META_CACHE_DURATION
	return _cached_damage_multiplier

func _get_meta_cooldown_multiplier() -> float:
	if _meta_cache_time <= 0.0:
		_cached_damage_multiplier = _meta_damage_multiplier()
		_cached_cooldown_multiplier = _meta_cooldown_multiplier()
		_meta_cache_time = META_CACHE_DURATION
	return _cached_cooldown_multiplier

func get_pencil_base_damage() -> float:
	var level: int = maxi(1, get_weapon_level("pencil"))
	return (BalanceConfig.pencil_damage_base + BalanceConfig.pencil_damage_per_level * float(level - 1)) * BalanceConfig.weapon_damage_multiplier * _get_meta_damage_multiplier()

func _update_pencil_cooldown() -> void:
	if is_instance_valid(player):
		var timer := player.get_node_or_null("WeaponTimer") as Timer
		if timer:
			var interval := maxf(0.2, (0.8 - get_passive_power("euler_e") * 0.08) * _meta_cooldown_multiplier())
			if not timer.is_stopped() and not is_equal_approx(timer.wait_time, interval):
				var remaining_fraction := clampf(timer.time_left / timer.wait_time, 0.0, 1.0)
				timer.start(maxf(0.001, interval * remaining_fraction))
			timer.wait_time = interval

func _rebuild_compass() -> void:
	if is_instance_valid(compass_hit):
		compass_hit.queue_free()
	compass_hit = null
	if get_weapon_level("compass") <= 0 or not is_instance_valid(player) or not get_tree().current_scene:
		return
	var radius: float = 120.0 + get_weapon_level("compass") * 10.0 + _pi_radius_bonus()
	var shape := CircleShape2D.new()
	shape.radius = radius
	var comp_lvl = get_weapon_level("compass")
	compass_hit = _make_hitbox(&"compass", shape, (BalanceConfig.compass_damage_base + comp_lvl * BalanceConfig.compass_damage_per_level) * _get_meta_damage_multiplier(), Vector2.ZERO, 0.0, 999999.0, Vector2(radius * 2, radius * 2))
	compass_hit.global_position = player.global_position
	compass_hit.rotation = compass_angle
	compass_hit.set_meta("repeat_damage", true)

func _process_compass(delta: float) -> void:
	if not is_instance_valid(compass_hit):
		_rebuild_compass()
	if not is_instance_valid(compass_hit):
		return
	compass_angle += (2.8 + get_passive_power("euler_e") * 0.35) * delta
	compass_hit.global_position = player.global_position
	compass_hit.rotation = compass_angle

func _get_level_multiplier() -> float:
	var lvl = 1
	if player and "level" in player:
		lvl = player.level
	# Weak in early levels (e.g. 0.5 at level 1), strong in later levels (scales up past 1.5+)
	return clamp(0.4 + float(lvl) * 0.15, 0.4, 3.5)

func _make_hitbox(weapon: StringName, shape: Shape2D, damage: float, direction: Vector2, speed: float, duration: float, size: Vector2) -> Area2D:
	damage *= _get_level_multiplier() * BalanceConfig.weapon_damage_multiplier * _meta_damage_multiplier()
	var hit: Area2D = Area2D.new()
	hit.set_script(HITBOX_SCRIPT)
	hit.configure(weapon, shape, damage, direction, speed, duration, size)
	hit.damage_multiplier = get_power_multiplier
	get_tree().current_scene.add_child(hit)
	return hit

func _fire_set_square() -> void:
	var enemies: Array[Node2D] = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is Node2D:
			enemies.append(enemy as Node2D)
	if enemies.is_empty():
		return
	var camera: Camera2D = get_viewport().get_camera_2d()
	var viewport_size: Vector2 = get_viewport_rect().size
	var screen_center: Vector2 = camera.get_screen_center_position() if camera else player.global_position
	var world_size: Vector2 = viewport_size / (camera.zoom if camera else Vector2.ONE)
	var corner_anchors: Array[Vector2] = [
		screen_center + Vector2(-world_size.x * 0.38, -world_size.y * 0.38),
		screen_center + Vector2(world_size.x * 0.38, -world_size.y * 0.38),
		screen_center + Vector2(-world_size.x * 0.38, world_size.y * 0.38),
		screen_center + Vector2(world_size.x * 0.38, world_size.y * 0.38)
	]
	# Choose the visible screen corner with the largest enemy cluster, then
	# place the impact at the center of that corner's nearby enemies.
	var target: Vector2 = enemies[0].global_position
	var best_count: int = -1
	for anchor in corner_anchors:
		var cluster: Array[Node2D] = []
		for enemy in enemies:
			if enemy.global_position.distance_to(anchor) <= 260.0:
				cluster.append(enemy)
		if cluster.size() > best_count:
			best_count = cluster.size()
			var cluster_center := Vector2.ZERO
			for enemy in cluster:
				cluster_center += enemy.global_position
			if not cluster.is_empty():
				target = cluster_center / float(cluster.size())
	# If no corner contains enemies, fall back to the densest local cluster.
	if best_count == 0:
		var fallback_count: int = -1
		for candidate in enemies:
			var cluster_count: int = 0
			for other in enemies:
				if candidate.global_position.distance_squared_to(other.global_position) <= 180.0 * 180.0:
					cluster_count += 1
			if cluster_count > fallback_count:
				fallback_count = cluster_count
				target = candidate.global_position
	var count: int = mini(BalanceConfig.set_square_projectiles_max, BalanceConfig.set_square_projectiles_base + get_weapon_level("set_square") / 3 * BalanceConfig.set_square_projectiles_per_three_levels)
	for i in range(count):
		var size: float = 32.0 + get_weapon_level("set_square") * 2.0
		var shape := ConvexPolygonShape2D.new()
		shape.points = PackedVector2Array([
			Vector2(-size, -size) * 0.5,
			Vector2(-size, size) * 0.5,
			Vector2(size, size) * 0.5,
		])
		var hit := _make_hitbox(&"set_square", shape, (BalanceConfig.set_square_damage_base + get_weapon_level("set_square") * BalanceConfig.set_square_damage_per_level) * BalanceConfig.weapon_damage_multiplier * _get_meta_damage_multiplier(), Vector2.ZERO, 0.0, 1.2, Vector2(size, size))
		var landing: Vector2 = target + Vector2(randf_range(-28.0, 28.0), randf_range(-28.0, 28.0))
		hit.global_position = landing + Vector2(0.0, -260.0 - float(i) * 35.0)
		hit.rotation = randf() * TAU
		var tween: Tween = create_tween()
		tween.tween_property(hit, "global_position", landing, 0.35 + float(i) * 0.08).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_IN)
		tween.tween_callback(func():
			WeaponArt.spawn_impact(get_tree().current_scene, landing, Color("#ffcb59"), size * 0.8)
		)

func _pi_radius_bonus() -> float:
	return get_passive_power("pi_constant") * PI_RADIUS_PER_LEVEL

func _fire_protractor() -> void:
	var level: int = get_weapon_level("protractor")
	var line_length: float = 90.0 + float(level) * 8.0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(line_length, 12.0 + float(level) * 2.0)
	var hit := _make_hitbox(&"protractor", shape, (BalanceConfig.protractor_damage_base + float(level) * BalanceConfig.protractor_damage_per_level) * BalanceConfig.weapon_damage_multiplier * _get_meta_damage_multiplier(), Vector2.ZERO, 0.0, 3.0, shape.size)
	hit.global_position = player.global_position
	hit.rotation = compass_angle
	hit.set_meta("orbit_line", true)
	hit.set_meta("orbit_angle", compass_angle)
	hit.set_meta("repeat_damage", true)
	protractor_hits.append(hit)
	_refresh_protractors()

func _refresh_protractors() -> void:
	var radius := PROTRACTOR_BASE_RADIUS + _pi_radius_bonus()
	var orbit_speed := 3.2 + get_passive_power("euler_e") * 0.35
	protractor_hits = protractor_hits.filter(is_instance_valid)
	for hit in protractor_hits:
		hit.set_meta("orbit_radius", radius)
		hit.set_meta("orbit_speed", orbit_speed)
		hit.scale = Vector2.ONE * (radius / PROTRACTOR_BASE_RADIUS)

func _fire_ruler() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var camera: Camera2D = get_viewport().get_camera_2d()
	var center: Vector2 = camera.get_screen_center_position() if camera else player.global_position
	var world_size: Vector2 = viewport_size / (camera.zoom if camera else Vector2.ONE)
	# Reduced ruler size (smaller scale)
	var ruler_scale: float = 0.25 + 0.05 * float(get_weapon_level("ruler") - 1)

	# Select side of screen with more enemies (Top, Bottom, Left, Right)
	var enemies = get_tree().get_nodes_in_group("enemies")
	var counts = {"top": 0, "bottom": 0, "left": 0, "right": 0}
	for e in enemies:
		if e is Node2D:
			var rel = e.global_position - center
			if abs(rel.x) > abs(rel.y):
				if rel.x > 0: counts["right"] += 1
				else: counts["left"] += 1
			else:
				if rel.y > 0: counts["bottom"] += 1
				else: counts["top"] += 1
	var best_side: String = "top"
	var max_c = -1
	for side in counts:
		if counts[side] > max_c:
			max_c = counts[side]
			best_side = side

	var horizontal_travel := best_side == "left" or best_side == "right"
	var span := world_size.y if horizontal_travel else world_size.x
	var line_size := Vector2((span + 120.0) * ruler_scale, 18.0 * ruler_scale)
	var direction := Vector2.DOWN
	match best_side:
		"bottom": direction = Vector2.UP
		"left": direction = Vector2.RIGHT
		"right": direction = Vector2.LEFT
	var sweep_distance := (world_size.x if horizontal_travel else world_size.y) + 60.0
	var duration := 1.4
	var shape := RectangleShape2D.new()
	shape.size = line_size
	var hit := _make_hitbox(&"ruler", shape, (BalanceConfig.ruler_damage_base + get_weapon_level("ruler") * BalanceConfig.ruler_damage_per_level) * BalanceConfig.weapon_damage_multiplier * _get_meta_damage_multiplier(), direction, sweep_distance / duration, duration, line_size)
	hit.global_position = center - direction * sweep_distance * 0.5
	if horizontal_travel:
		hit.rotation = PI * 0.5

func _process_origin_zone(delta: float) -> void:
	if player.global_position.length() < 80.0:
		origin_charge_time += delta
		if origin_charge_time >= 4.0:
			origin_charge_time = 0.0
			player.heal(25.0)
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if enemy is Node2D and enemy.global_position.distance_to(player.global_position) < 450.0 and enemy.has_method("take_damage"):
					enemy.take_damage(40.0 * _get_meta_damage_multiplier() * get_power_multiplier())
	else:
		origin_charge_time = maxf(0.0, origin_charge_time - delta * 0.5)
