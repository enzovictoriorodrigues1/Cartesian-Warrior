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
	"square": {"name": "Quadrado", "speed": 80.0, "health": 34.0, "damage": 16.0, "radius": 23.0},
	"triangle": {"name": "Triângulo Vetor", "speed": 128.0, "health": 30.0, "damage": 21.0, "radius": 23.0},
	"diamond": {"name": "Losango Interceptor", "speed": 108.0, "health": 52.0, "damage": 25.0, "radius": 26.0},
	"pentagon": {"name": "Pentágono Pulso", "speed": 68.0, "health": 76.0, "damage": 28.0, "radius": 29.0},
	"hexagon": {"name": "Hexágono Cerco", "speed": 62.0, "health": 112.0, "damage": 32.0, "radius": 32.0},
	"heptagon": {"name": "Heptágono Estilhaço", "speed": 90.0, "health": 142.0, "damage": 35.0, "radius": 34.0},
	"octagon": {"name": "Octógono Bastião", "speed": 48.0, "health": 205.0, "damage": 42.0, "radius": 37.0}
}

const MINIBOSS_STATS := {
	"nonagon": {"name": "Nonágono Vetor", "speed": 82.0, "health": 650.0, "damage": 38.0, "radius": 62.0},
	"hendecagon": {"name": "Hendecágono Cerco", "speed": 58.0, "health": 900.0, "damage": 44.0, "radius": 72.0}
}

const BOSS_STATS := {
	"dodecagon": {"name": "Guardião Dodecágono", "speed": 96.0, "health": 1800.0, "damage": 54.0, "radius": 85.0},
	"decagon": {"name": "Titã Decágono", "speed": 76.0, "health": 2450.0, "damage": 62.0, "radius": 94.0}
}
const ART_ROWS := {
	"square": 0, "triangle": 1, "diamond": 2, "pentagon": 3, "hexagon": 4,
	"heptagon": 5, "octagon": 6, "nonagon": 7, "hendecagon": 8,
	"dodecagon": 9, "decagon": 10
}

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
		data = MINIBOSS_STATS.get(variant, MINIBOSS_STATS["nonagon"])
	move_speed = float(data["speed"]) * BalanceConfig.enemy_speed_multiplier
	health = float(data["health"])
	contact_damage = float(data["damage"]) * BalanceConfig.enemy_contact_damage_multiplier
	if is_miniboss:
		health *= BalanceConfig.miniboss_health_multiplier
	elif is_boss:
		health *= BalanceConfig.boss_health_multiplier
	else:
		health *= BalanceConfig.enemy_health_multiplier
	var ui := get_tree().get_first_node_in_group("ui")
	if not is_miniboss and not is_boss and ui and "survival_time" in ui:
		var time_mins: float = ui.survival_time / 60.0
		health *= 1.0 + time_mins * BalanceConfig.regular_health_growth_per_minute
		contact_damage *= 1.0 + time_mins * BalanceConfig.regular_damage_growth_per_minute
	max_health = health
	var radius := float(data["radius"])
	var collider := $CollisionShape2D.shape as CircleShape2D
	collider.radius = radius * 0.86 if is_miniboss or is_boss else radius
	art.scale = Vector2.ONE * radius / 11.5
	art_frame_offset = int(ART_ROWS.get(variant, 0)) * art.hframes
	art.frame = art_frame_offset
	if is_miniboss or is_boss:
		var title := Label.new()
		title.text = ("Chefe   " if is_boss else "Minichefe   ") + data.get("name", variant.capitalize())
		title.position = Vector2(-radius * 1.55, -radius * 1.55 - 40.0)
		title.size.x = radius * 3.1
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_color_override("font_outline_color", Color("#27243a"))
		title.add_theme_constant_override("outline_size", 6)
		title.add_theme_font_size_override("font_size", 23 if is_boss else 18)
		add_child(title)

func _draw() -> void:
	if not (is_miniboss or is_boss) or max_health <= 0.0:
		return
	var width := 142.0 if is_boss else 98.0
	var box := Rect2(-width * 0.5, -art.scale.y * 17.0 - 10.0, width, 9.0)
	draw_rect(box, Color("#27243a"))
	box = box.grow(-2.0)
	box.size.x *= clampf(health / max_health, 0.0, 1.0)
	draw_rect(box, Color("#ea4e58") if phase_two else Color("#ffcb59"))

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
	art.frame = art_frame_offset + (int(animation_time * (9.0 if phase_two else 5.0)) % 2)
	var previous_position := global_position
	var allowed_position := QuarterManager.constrain_position(previous_position, previous_position + velocity * delta)
	velocity = (allowed_position - previous_position) / delta if delta > 0.0 else Vector2.ZERO
	move_and_slide()
	global_position = QuarterManager.constrain_position(previous_position, global_position)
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
		call_deferred("_die_deferred")

func _die_deferred() -> void:
	var drop_parent := get_parent()
	var death_position := global_position
	if gem_scene and drop_parent:
		var gem_count: int = BalanceConfig.boss_xp_gems if is_boss else (BalanceConfig.miniboss_xp_gems if is_miniboss else BalanceConfig.common_xp_gems)
		for i in range(gem_count):
			var gem := gem_scene.instantiate() as Node2D
			if gem:
				drop_parent.add_child(gem)
				var offset := Vector2.ZERO if gem_count == 1 else Vector2.from_angle(TAU * float(i) / float(gem_count)) * 26.0
				gem.global_position = death_position + offset
	if math_pickup_scene and drop_parent and not bool(get_meta("suppress_math_pickup_drop", false)) and randf() < BalanceConfig.math_pickup_drop_chance:
		var pickup := math_pickup_scene.instantiate() as Area2D
		if pickup:
			var effects: Array[String] = ["heal", "xp", "clear"]
			pickup.effect = effects[randi_range(0, effects.size() - 1)]
			drop_parent.add_child(pickup)
			pickup.global_position = death_position + Vector2(18.0, 0.0)
	if (is_miniboss or is_boss) and boss_token_scene and drop_parent:
		var token := boss_token_scene.instantiate() as Node2D
		if token:
			drop_parent.add_child(token)
			token.global_position = death_position
	var ui := get_tree().get_first_node_in_group("ui")
	if ui and ui.has_method("add_kill"):
		ui.add_kill()
	if is_boss:
		QuarterManager.register_boss_defeat()
	elif is_miniboss:
		QuarterManager.add_miniboss_kill()
		var chest_manager := get_tree().get_first_node_in_group("map_chest_manager")
		if chest_manager and chest_manager.has_method("spawn_miniboss_chest"):
			chest_manager.spawn_miniboss_chest(death_position)
	queue_free()
