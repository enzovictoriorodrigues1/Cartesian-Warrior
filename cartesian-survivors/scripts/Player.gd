extends CharacterBody2D

@export var max_hp: float = 100.0
@export var move_speed: float = 320.0
@export var collection_radius: float = 140.0
@export var hp_regen: float = 0.5
@export var projectile_scene: PackedScene = preload("res://scenes/Projectile.tscn")

var current_hp: float
var xp: float = 0.0
var level: int = 1
var next_level_xp: float = 100.0
var target_zoom: float = 1.0

var walk_frame: int = 0
var walk_timer: float = 0.0
var static_tex: Texture2D
var walk_tex: Texture2D
var _xp_multiplier: float = 1.0
var is_dead: bool = false


@onready var camera: Camera2D = $Camera2D
@onready var weapon_timer: Timer = $WeaponTimer
@onready var sprite: Sprite2D = $Sprite2D
@onready var weapon_manager: WeaponManager = $WeaponManager

signal hp_changed(current: float, max_val: float)
signal xp_changed(current: float, max_val: float)
signal leveled_up(new_level: int)
signal player_died

func _ready() -> void:
	static_tex = sprite.texture if sprite else null

	add_to_group("player")
	_apply_selected_character()
	_apply_meta_upgrades()
	if has_node("/root/GameState") and bool(get_node("/root/GameState").demo_mode):
		var start_q: int = int(get_node("/root/GameState").get_first_demo_quarter())
		if is_instance_valid(QuarterManager):
			QuarterManager.unlocked_quarters = maxi(QuarterManager.unlocked_quarters, start_q + 1)
		var sx := 1.0 if (start_q == 0 or start_q == 3) else -1.0
		var sy := -1.0 if (start_q == 0 or start_q == 1) else 1.0
		position = Vector2(sx * 360.0, sy * 360.0)

	current_hp = max_hp
	hp_changed.emit(current_hp, max_hp)
	xp_changed.emit(xp, next_level_xp)

	if weapon_timer:
		weapon_timer.timeout.connect(_shoot)

	if camera:
		camera.position_smoothing_enabled = false
		camera.zoom = Vector2(1.0, 1.0)
		target_zoom = camera.zoom.x
		camera.rotation = 0.0
		camera.offset = Vector2.ZERO

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			target_zoom = clamp(target_zoom + 0.1, 1.0, 2.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			target_zoom = clamp(target_zoom - 0.1, 1.0, 2.5)

func _apply_meta_upgrades() -> void:
	var ms := MetaShop.acquire()
	max_hp *= ms.get_max_hp_multiplier()
	move_speed *= ms.get_speed_multiplier()
	collection_radius += ms.get_magnet_bonus()
	hp_regen = BalanceConfig.player_hp_regen
	_xp_multiplier = ms.get_xp_multiplier()

	# Apply starting level bonus
	var starting_level_bonus := ms.get_starting_level_bonus()
	if starting_level_bonus > 0:
		level += starting_level_bonus
		next_level_xp = _xp_required_for_level(level)

## Mesma progressão usada em add_xp (100 * 1.3^(nível-1)).
func _xp_required_for_level(for_level: int) -> float:
	return 100.0 * pow(1.3, float(maxi(1, for_level) - 1))

func _apply_selected_character() -> void:
	var char_id = "p1"
	if has_node("/root/GameState"):
		char_id = get_node("/root/GameState").selected_character
		var char_data = get_node("/root/GameState").CHARACTERS.get(char_id, {})
		if char_data.size() > 0:
			max_hp = char_data.get("hp", 100.0)
			move_speed = char_data.get("speed", 320.0)
			collection_radius = char_data.get("collection_radius", 140.0)

			var tex_path: String = char_data.get("texture_path", "")
			if tex_path != "" and ResourceLoader.exists(tex_path):
				var tex = load(tex_path) as Texture2D
				if sprite and tex:
					sprite.texture = tex
					static_tex = tex
					sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					sprite.scale = Vector2(1.8, 1.8)

			# A animação de caminhada é opcional: usa a do personagem se existir.
			# Sem isso, o P2 exibiria o sprite de caminhada do P1.
			walk_tex = null
			var walk_path: String = char_data.get("walk_texture_path", "")
			if walk_path == "" and tex_path != "":
				walk_path = tex_path.replace("_Static", "_Walk").replace(".png", ".webp")
			if walk_path != "" and ResourceLoader.exists(walk_path):
				walk_tex = load(walk_path) as Texture2D

			var starting_w = char_data.get("starting_weapon", "pencil")
			if weapon_manager and "active_weapons" in weapon_manager:
				weapon_manager.active_weapons.clear()
				weapon_manager.add_weapon(starting_w)
	else:
		var p1_tex = "res://assets/Arts/P1_Static.png"
		if sprite and ResourceLoader.exists(p1_tex):
			var tex = load(p1_tex) as Texture2D
			sprite.texture = tex
			static_tex = tex
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.scale = Vector2(1.8, 1.8)

func _shoot() -> void:
	if not projectile_scene:
		return

	if weapon_manager and weapon_manager.get_weapon_level("pencil") <= 0:
		return

	var dir := Vector2.RIGHT
	var closest: Node2D = null
	var min_dist_sq := INF
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or ("is_dead" in e and e.is_dead):
			continue
		var d_sq := global_position.distance_squared_to(e.global_position)
		if d_sq < min_dist_sq:
			min_dist_sq = d_sq
			closest = e
	if closest:
		var delta_vec := closest.global_position - global_position
		if delta_vec.length_squared() > 0.0001:
			dir = delta_vec.normalized()

	var pencil_lvl: int = weapon_manager.get_weapon_level("pencil") if weapon_manager else 1
	var base_count: int = 1
	if pencil_lvl >= 10:
		base_count = 5
	elif pencil_lvl >= 8:
		base_count = 4
	elif pencil_lvl >= 6:
		base_count = 3
	elif pencil_lvl >= 4:
		base_count = 2
	var total_count: int = maxi(1, base_count + BalanceConfig.projectile_quantity_bonus)
	var offsets: Array[float] = []
	if total_count == 1:
		offsets.append(0.0)
	else:
		var step: float = 0.13
		var start: float = -step * float(total_count - 1) * 0.5
		for i in range(total_count):
			offsets.append(start + step * float(i))

	for offset_angle in offsets:
		var proj := projectile_scene.instantiate() as Area2D
		if proj == null:
			continue
		var proj_dir: Vector2 = dir.rotated(offset_angle)
		if "direction" in proj:
			proj.direction = proj_dir
			proj.speed = BalanceConfig.projectile_speed * (1.0 + 0.10 * float(pencil_lvl - 1))
			if weapon_manager:
				proj.damage = weapon_manager.get_pencil_base_damage()
				proj.damage_multiplier = weapon_manager.get_total_damage_multiplier
				proj.remaining_hits = BalanceConfig.projectile_hits_base + floori(float(pencil_lvl) / 3.0) * BalanceConfig.projectile_hits_per_three_levels
		proj.global_position = global_position + proj_dir * 32.0
		if weapon_manager and pencil_lvl >= WeaponManager.EVOLVED_LEVEL and not weapon_manager.pencil_trajectory.is_empty() and "trajectory_points" in proj:
			proj.trajectory_points = weapon_manager.pencil_trajectory.duplicate()
		get_parent().add_child(proj)

func _physics_process(delta: float) -> void:
	var input_vector := Vector2.ZERO
	input_vector.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	input_vector.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")

	if input_vector == Vector2.ZERO:
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): input_vector.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): input_vector.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): input_vector.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): input_vector.x += 1.0
	input_vector = input_vector.normalized()
	var bonus_speed: float = weapon_manager.get_movement_bonus() if weapon_manager else 0.0
	velocity = input_vector * (move_speed * BalanceConfig.player_move_speed_multiplier + bonus_speed)

	if is_instance_valid(QuarterManager):
		var qm = QuarterManager
		var step := velocity * delta
		var x_target := position + Vector2(step.x, 0.0)
		var y_target := position + Vector2(0.0, step.y)
		if step.x != 0.0 and not qm.is_quarter_unlocked(qm.get_quarter_index_at(x_target)):
			velocity.x = 0.0
		if step.y != 0.0 and not qm.is_quarter_unlocked(qm.get_quarter_index_at(y_target)):
			velocity.y = 0.0

	move_and_slide()
	# World boundaries
	var world_half: Vector2 = BalanceConfig.world_half_size
	position.x = clamp(position.x, -world_half.x, world_half.x)
	position.y = clamp(position.y, -world_half.y, world_half.y)


	if camera:
		camera.zoom = camera.zoom.lerp(Vector2(target_zoom, target_zoom), delta * 10.0)

	if sprite:
		if input_vector.x < 0:
			sprite.flip_h = false
		elif input_vector.x > 0:
			sprite.flip_h = true
		if input_vector != Vector2.ZERO and walk_tex:
			walk_timer += delta
			if walk_timer > 0.15:
				walk_timer = 0.0
				walk_frame = 1 - walk_frame
			# If walk_tex is a spritesheet or gif, swap or pulse scale
			sprite.texture = walk_tex
			sprite.scale = Vector2(1.8, 1.8) + (Vector2(0.1, -0.1) if walk_frame == 1 else Vector2.ZERO)
		else:
			if static_tex: sprite.texture = static_tex
			sprite.scale = Vector2(1.8, 1.8)

	hp_regen = BalanceConfig.player_hp_regen
	if hp_regen > 0 and current_hp < max_hp:
		heal(hp_regen * delta)

func take_damage(amount: float) -> void:
	if is_dead:
		return
	var minimum_hp := 1.0 if has_node("/root/GameState") and get_node("/root/GameState").demo_mode else 0.0
	current_hp = max(minimum_hp, current_hp - amount)
	hp_changed.emit(current_hp, max_hp)
	if current_hp <= 0:
		die()

func heal(amount: float) -> void:
	current_hp = min(max_hp, current_hp + amount)
	hp_changed.emit(current_hp, max_hp)

func add_xp(amount: float) -> void:
	xp += amount * _xp_multiplier
	while xp >= next_level_xp:
		xp -= next_level_xp
		level += 1
		next_level_xp *= 1.3
		leveled_up.emit(level)
	xp_changed.emit(xp, next_level_xp)

func die() -> void:
	if is_dead:
		return
	is_dead = true
	player_died.emit()
