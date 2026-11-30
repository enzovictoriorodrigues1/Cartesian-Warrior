class_name WeaponManager extends Node2D

@export var player: CharacterBody2D
var active_weapons: Dictionary = {"pencil": 1}
var active_passives: Dictionary = {}
var cooldowns: Dictionary = {"set_square": 0.0, "protractor": 0.0, "ruler": 0.0}
var compass_angle: float = 0.0
var mimic_boost_remaining := 0.0
var damage_boost_remaining := 0.0
var protractor_hits: Array[Area2D] = []
var compass_hit: Area2D
var pencil_trajectory: PackedVector2Array = PackedVector2Array()
const HITBOX_SCRIPT = preload("res://scripts/WeaponHitbox.gd")
const EVOLVED_LEVEL: int = 15
const MAX_PASSIVE_LEVEL: int = 15
const PI_RADIUS_PER_LEVEL: float = 20.0
const MIMIC_BOOST_DURATION: float = 20.0
const MIMIC_POWER_MULTIPLIER: float = 1.5
const DAMAGE_BOOST_DURATION: float = 12.0
const DAMAGE_BOOST_MULTIPLIER: float = 1.5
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
	if damage_boost_remaining > 0.0:
		damage_boost_remaining = maxf(0.0, damage_boost_remaining - delta)
		if is_zero_approx(damage_boost_remaining):
			damage_boost_remaining = 0.0
			_refresh_boost_display()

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

func _base_cooldown(id: String) -> float:
	var lvl: int = get_weapon_level(id)
	match id:
		"set_square":
			var cd: float = 2.8
			if lvl >= 8: cd = 2.1
			elif lvl >= 4: cd = 2.5
			return cd
		"protractor":
			var cd: float = 2.0
			if lvl >= 9: cd = 1.2
			elif lvl >= 5: cd = 1.5
			return cd
		"ruler":
			var cd: float = 4.0
			if lvl >= 7: cd = 2.7
			elif lvl >= 3: cd = 3.6
			return cd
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
	active_passives[id] = mini(MAX_PASSIVE_LEVEL, previous_level + 1)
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
	return MIMIC_POWER_MULTIPLIER if mimic_boost_remaining > 0.0 else 1.0

## Bônus temporário do somatório (Σ): afeta somente dano, nunca limpa a tela.
func get_damage_boost_multiplier() -> float:
	return DAMAGE_BOOST_MULTIPLIER if damage_boost_remaining > 0.0 else 1.0

## Multiplicador aplicado no dano de todas as armas (mimic × somatório).
func get_total_damage_multiplier() -> float:
	return get_power_multiplier() * get_damage_boost_multiplier()

func get_passive_power(id: String) -> float:
	return get_passive_level(id) * get_power_multiplier()

func grant_mimic_boost() -> void:
	var was_active := mimic_boost_remaining > 0.0
	mimic_boost_remaining = MIMIC_BOOST_DURATION
	if not was_active:
		_refresh_mimic_effects()

func grant_damage_boost() -> void:
	var was_active := damage_boost_remaining > 0.0
	damage_boost_remaining = DAMAGE_BOOST_DURATION
	if not was_active:
		_refresh_boost_display()

func _refresh_boost_display() -> void:
	if not is_inside_tree():
		return
	var ui := get_tree().get_first_node_in_group("ui")
	if ui and ui.has_method("update_equipment_display"):
		ui.update_equipment_display()

func _refresh_mimic_effects() -> void:
	if not is_inside_tree():
		return
	_rebuild_compass()
	_refresh_protractors()
	_update_pencil_cooldown()
	var ui := get_tree().get_first_node_in_group("ui")
	if ui and ui.has_method("update_equipment_display"):
		ui.update_equipment_display()

func get_movement_bonus() -> float:
	return get_passive_power("pythagoras") * 20.0

# Cached meta multipliers to avoid creating MetaShop every frame
var _cached_damage_multiplier: float = 1.0
var _cached_cooldown_multiplier: float = 1.0
var _meta_cache_time: float = 0.0
const META_CACHE_DURATION: float = 1.0

func _refresh_meta_cache() -> void:
	var shop := MetaShop.shared()
	if shop == null:
		shop = MetaShop.acquire()
	_cached_damage_multiplier = shop.get_damage_multiplier()
	_cached_cooldown_multiplier = shop.get_cooldown_multiplier()
	_meta_cache_time = META_CACHE_DURATION

func _get_meta_damage_multiplier() -> float:
	if _meta_cache_time <= 0.0:
		_refresh_meta_cache()
	return _cached_damage_multiplier

func _get_meta_cooldown_multiplier() -> float:
	if _meta_cache_time <= 0.0:
		_refresh_meta_cache()
	return _cached_cooldown_multiplier

func get_pencil_base_damage() -> float:
	var level: int = maxi(1, get_weapon_level("pencil"))
	return (BalanceConfig.pencil_damage_base + BalanceConfig.pencil_damage_per_level * float(level - 1)) * BalanceConfig.weapon_damage_multiplier * _get_meta_damage_multiplier()

func _update_pencil_cooldown() -> void:
	if is_instance_valid(player):
		var timer := player.get_node_or_null("WeaponTimer") as Timer
		if timer:
			var lvl := get_weapon_level("pencil")
			var base_wait: float = 0.8
			if lvl >= 7:
				base_wait = 0.60
			elif lvl >= 4:
				base_wait = 0.70
			var interval := maxf(0.15, (base_wait - get_passive_power("euler_e") * 0.08) * _get_meta_cooldown_multiplier())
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
	var comp_lvl: int = get_weapon_level("compass")
	var radius: float = 120.0 + float(comp_lvl) * 12.0 + _pi_radius_bonus()
	var shape := CircleShape2D.new()
	shape.radius = radius
	compass_hit = _make_hitbox(&"compass", shape, BalanceConfig.compass_damage_base + float(comp_lvl) * BalanceConfig.compass_damage_per_level, Vector2.ZERO, 0.0, 999999.0, Vector2(radius * 2, radius * 2))
	compass_hit.global_position = player.global_position
	compass_hit.rotation = compass_angle
	compass_hit.set_meta("repeat_damage", true)
	var points: int = 1
	if comp_lvl >= 10:
		points = 4
	elif comp_lvl >= 8:
		points = 3
	elif comp_lvl >= 4:
		points = 2
	compass_hit.set_meta("compass_points", points)
	compass_hit.set_meta("compass_full_circle", comp_lvl >= EVOLVED_LEVEL)

func _process_compass(delta: float) -> void:
	if not is_instance_valid(compass_hit):
		_rebuild_compass()
	if not is_instance_valid(compass_hit):
		return
	var comp_lvl: int = get_weapon_level("compass")
	var speed_bonus: float = 0.0
	if comp_lvl >= 7:
		speed_bonus += 1.0
	elif comp_lvl >= 3:
		speed_bonus += 0.5
	compass_angle += (2.8 + speed_bonus + get_passive_power("euler_e") * 0.35) * delta
	compass_hit.global_position = player.global_position
	compass_hit.rotation = compass_angle

func _get_level_multiplier() -> float:
	var lvl = 1
	if player and "level" in player:
		lvl = player.level
	# Weak in early levels (e.g. 0.5 at level 1), strong in later levels (scales up past 1.5+)
	return clamp(0.4 + float(lvl) * 0.15, 0.4, 3.5)

## Ponto único de aplicação dos multiplicadores de dano de hitbox.
## Os chamadores passam apenas o dano-base da arma.
func compute_hitbox_damage(base_damage: float) -> float:
	return base_damage * _get_level_multiplier() * BalanceConfig.weapon_damage_multiplier * _get_meta_damage_multiplier()

func _make_hitbox(weapon: StringName, shape: Shape2D, damage: float, direction: Vector2, speed: float, duration: float, size: Vector2) -> Area2D:
	var final_damage := compute_hitbox_damage(damage)
	var hit: Area2D = Area2D.new()
	hit.set_script(HITBOX_SCRIPT)
	hit.configure(weapon, shape, final_damage, direction, speed, duration, size)
	hit.damage_multiplier = get_total_damage_multiplier
	var scene := get_tree().current_scene
	if scene == null:
		hit.queue_free()
		return hit
	# Durante o _ready do Player a cena ainda está montando os filhos e
	# add_child() falha, deixando o Compasso invisível fora da árvore.
	if scene.is_node_ready():
		scene.add_child(hit)
	else:
		scene.add_child.call_deferred(hit)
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
	var lvl: int = get_weapon_level("set_square")
	var count: int = clamp(1 + int((lvl - 1) / 2), 1, BalanceConfig.set_square_projectiles_max)
	for i in range(count):
		var size: float = 72.0 + float(lvl) * 6.0
		var shape := ConvexPolygonShape2D.new()
		shape.points = PackedVector2Array([
			Vector2(-size, -size) * 0.5,
			Vector2(-size, size) * 0.5,
			Vector2(size, size) * 0.5,
		])
		var drop_time: float = 0.75 + float(i) * 0.18
		var hit := _make_hitbox(&"set_square", shape, BalanceConfig.set_square_damage_base + float(lvl) * BalanceConfig.set_square_damage_per_level, Vector2.ZERO, 0.0, 1.4, Vector2(size, size))
		hit.set_meta("dropping", true)
		var landing: Vector2 = target + Vector2(randf_range(-35.0, 35.0), randf_range(-35.0, 35.0))
		hit.global_position = landing + Vector2(0.0, -420.0 - float(i) * 50.0)
		hit.rotation = randf() * TAU

		# Ground landing shadow/telegraph indicator
		WeaponArt.spawn_impact(get_tree().current_scene, landing, Color(1.0, 0.8, 0.25, 0.4), size * 0.5)

		var tween: Tween = create_tween().set_parallel(true)
		tween.tween_property(hit, "global_position", landing, drop_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(hit, "rotation", hit.rotation + TAU * 2.0, drop_time).set_trans(Tween.TRANS_LINEAR)
		tween.chain().tween_callback(func():
			if is_instance_valid(hit):
				hit.set_meta("dropping", false)
				if is_inside_tree():
					WeaponArt.spawn_impact(get_tree().current_scene, landing, Color("#ffcb59"), size * 0.9)
					if lvl >= 10:
						WeaponArt.spawn_impact(get_tree().current_scene, landing, Color("#58e68c"), size * 1.4)
		)

func _pi_radius_bonus() -> float:
	return get_passive_power("pi_constant") * PI_RADIUS_PER_LEVEL

func _fire_protractor() -> void:
	if not is_instance_valid(player):
		return
	var level: int = get_weapon_level("protractor")
	var aim_dir := Vector2.RIGHT
	var min_dist_sq := INF
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or ("is_dead" in e and e.is_dead):
			continue
		var d_sq := player.global_position.distance_squared_to((e as Node2D).global_position)
		if d_sq < min_dist_sq:
			min_dist_sq = d_sq
			var delta_vec: Vector2 = (e as Node2D).global_position - player.global_position
			if delta_vec.length_squared() > 0.0001:
				aim_dir = delta_vec.normalized()

	var half_steps: int = roundi(lerpf(1.0, 5.0, float(clampi(level, 1, EVOLVED_LEVEL) - 1) / float(EVOLVED_LEVEL - 1)))
	var size_scale := 1.0 + _pi_radius_bonus() * 0.015
	var proj_size := Vector2(30.0, 14.0) * size_scale
	var shape := RectangleShape2D.new()
	shape.size = proj_size
	var speed := 540.0 + get_passive_power("euler_e") * 35.0
	var dmg := BalanceConfig.protractor_damage_base + float(level) * BalanceConfig.protractor_damage_per_level

	protractor_hits = protractor_hits.filter(is_instance_valid)
	for step in range(-half_steps, half_steps + 1):
		var angle_offset := deg_to_rad(float(step) * 18.0)
		var dir := aim_dir.rotated(angle_offset)
		var hit := _make_hitbox(&"protractor", shape, dmg, dir, speed, 1.1, proj_size)
		hit.global_position = player.global_position + dir * 24.0
		hit.rotation = dir.angle() + PI * 0.5
		protractor_hits.append(hit)

func _refresh_protractors() -> void:
	protractor_hits = protractor_hits.filter(is_instance_valid)

func _fire_ruler() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var camera: Camera2D = get_viewport().get_camera_2d()
	var center: Vector2 = camera.get_screen_center_position() if camera else player.global_position
	var world_size: Vector2 = viewport_size / (camera.zoom if camera else Vector2.ONE)
	var lvl: int = get_weapon_level("ruler")
	var ruler_scale: float = clampf(0.18 + 0.033 * float(lvl - 1), 0.18, 0.65)
	if lvl >= EVOLVED_LEVEL:
		ruler_scale = 0.65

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

	var sides_to_sweep: Array[String] = [best_side]
	if lvl >= 9:
		var opposite := {"top": "bottom", "bottom": "top", "left": "right", "right": "left"}
		sides_to_sweep.append(opposite[best_side])

	for s in sides_to_sweep:
		var horizontal_travel := s == "left" or s == "right"
		var span := world_size.y if horizontal_travel else world_size.x
		var line_size := Vector2((span + 120.0) * ruler_scale, 24.0 * ruler_scale)
		var direction := Vector2.DOWN
		match s:
			"bottom": direction = Vector2.UP
			"left": direction = Vector2.RIGHT
			"right": direction = Vector2.LEFT
		var sweep_distance := (world_size.x if horizontal_travel else world_size.y) + 60.0
		var duration: float = 1.1 if lvl >= 7 else 1.4
		var shape := RectangleShape2D.new()
		shape.size = line_size
		var hit := _make_hitbox(&"ruler", shape, BalanceConfig.ruler_damage_base + float(lvl) * BalanceConfig.ruler_damage_per_level, direction, sweep_distance / duration, duration, line_size)
		hit.global_position = center - direction * sweep_distance * 0.5
		if horizontal_travel:
			hit.rotation = PI * 0.5

