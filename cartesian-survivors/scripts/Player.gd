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

var walk_anim_time: float = 0.5
var walk_frame: int = 0
var walk_timer: float = 0.0
var static_tex: Texture2D
var walk_tex: Texture2D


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
	if ResourceLoader.exists("res://assets/Arts/P1_Walk.webp"):
		walk_tex = load("res://assets/Arts/P1_Walk.webp") as Texture2D

	add_to_group("player")
	_apply_selected_character()
	_apply_meta_upgrades()
	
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
	var shop := MetaShop.new()
	shop.load_data()
	max_hp *= 1.0 + float(shop.upgrades.get("max_hp", 0)) * 0.08
	move_speed *= 1.0 + float(shop.upgrades.get("speed", 0)) * 0.04
	collection_radius += float(shop.upgrades.get("magnet", 0)) * 24.0
	hp_regen = BalanceConfig.player_hp_regen
	shop.free()

func _apply_meta_upgrades_cached(shop: MetaShop) -> void:
	max_hp *= 1.0 + float(shop.upgrades.get("max_hp", 0)) * 0.08
	move_speed *= 1.0 + float(shop.upgrades.get("speed", 0)) * 0.04
	collection_radius += float(shop.upgrades.get("magnet", 0)) * 24.0
	hp_regen = BalanceConfig.player_hp_regen

func _apply_selected_character() -> void:
	var char_id = "p1"
	if has_node("/root/GameState"):
		char_id = get_node("/root/GameState").selected_character
		var char_data = get_node("/root/GameState").CHARACTERS.get(char_id, {})
		if char_data.size() > 0:
			max_hp = char_data.get("hp", 100.0)
			move_speed = char_data.get("speed", 320.0)
			collection_radius = char_data.get("collection_radius", 140.0)
			
			var tex_path = char_data.get("texture_path", "")
			if tex_path != "" and ResourceLoader.exists(tex_path):
				var tex = load(tex_path) as Texture2D
				if sprite and tex:
					sprite.texture = tex
					sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					sprite.scale = Vector2(1.8, 1.8)
					
			var starting_w = char_data.get("starting_weapon", "pencil")
			if weapon_manager and "active_weapons" in weapon_manager:
				weapon_manager.active_weapons.clear()
				weapon_manager.add_weapon(starting_w)
	else:
		var p1_tex = "res://assets/Arts/P1_Static.png"
		if sprite and ResourceLoader.exists(p1_tex):
			sprite.texture = load(p1_tex)
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.scale = Vector2(1.8, 1.8)

func _shoot() -> void:
	if not projectile_scene:
		return
		
	if weapon_manager and weapon_manager.get_weapon_level("pencil") <= 0:
		return
	
	var dir := Vector2.RIGHT
	var enemies = get_tree().get_nodes_in_group("enemies")
	if enemies.size() > 0:
		var closest: Node2D = enemies[0]
		var min_dist = global_position.distance_to(closest.global_position)
		for e in enemies:
			var d = global_position.distance_to(e.global_position)
			if d < min_dist:
				min_dist = d
				closest = e
		dir = (closest.global_position - global_position).normalized()
		
	var proj := projectile_scene.instantiate() as Area2D
	if proj == null:
		return
	if "direction" in proj:
		proj.direction = dir
		if weapon_manager:
			proj.damage = weapon_manager.get_pencil_base_damage()
			proj.damage_multiplier = weapon_manager.get_power_multiplier
			proj.remaining_hits = BalanceConfig.projectile_hits_base + floori(float(weapon_manager.get_weapon_level("pencil")) / 3.0) * BalanceConfig.projectile_hits_per_three_levels + BalanceConfig.projectile_quantity_bonus
	proj.global_position = global_position + dir * 32.0
	if weapon_manager and weapon_manager.get_weapon_level("pencil") >= 8 and not weapon_manager.pencil_trajectory.is_empty() and "trajectory_points" in proj:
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
	var world_half = Vector2(3500.0, 2500.0)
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
	current_hp = max(0.0, current_hp - amount)
	hp_changed.emit(current_hp, max_hp)
	if current_hp <= 0:
		die()

func heal(amount: float) -> void:
	current_hp = min(max_hp, current_hp + amount)
	hp_changed.emit(current_hp, max_hp)

func add_xp(amount: float) -> void:
	xp += amount
	while xp >= next_level_xp:
		xp -= next_level_xp
		level += 1
		next_level_xp *= 1.3
		leveled_up.emit(level)
	xp_changed.emit(xp, next_level_xp)

func die() -> void:
	player_died.emit()
