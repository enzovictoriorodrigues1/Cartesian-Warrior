extends Area2D

var damage: float = 20.0
var damage_multiplier: Callable
var travel_direction: Vector2 = Vector2.ZERO
var travel_speed: float = 0.0
var lifetime: float = 0.4
var elapsed: float = 0.0
var hit_once: Dictionary = {}
var repeat_timers: Dictionary = {}

func configure(weapon: StringName, shape: Shape2D, damage_value: float, direction: Vector2, speed: float, duration: float, visual_size: Vector2) -> void:
	damage = damage_value
	travel_direction = direction.normalized()
	travel_speed = speed
	lifetime = duration
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	var art := WeaponArt.new()
	art.configure(weapon, visual_size, duration, travel_direction)
	add_child(art)
	collision_layer = 0
	collision_mask = 1
	monitoring = true

func get_damage_amount() -> float:
	return damage * float(damage_multiplier.call()) if damage_multiplier.is_valid() else damage

func _physics_process(delta: float) -> void:
	elapsed += delta
	if travel_speed > 0.0:
		global_position += travel_direction * travel_speed * delta
	if has_meta("orbit_line"):
		var angle: float = float(get_meta("orbit_angle")) + delta * float(get_meta("orbit_speed", 3.2))
		set_meta("orbit_angle", angle)
		var orbit_radius: float = float(get_meta("orbit_radius"))
		var center := get_tree().get_first_node_in_group("player") as Node2D
		if is_instance_valid(center):
			global_position = center.global_position + Vector2.from_angle(angle) * orbit_radius
			rotation = angle + PI * 0.5
	for body in get_overlapping_bodies():
		if not body.is_in_group("enemies"):
			continue
		var id: int = body.get_instance_id()
		if bool(get_meta("repeat_damage", false)):
			var wait: float = float(repeat_timers.get(id, 0.0)) - delta
			if wait <= 0.0:
				repeat_timers[id] = 0.35
				if body.has_method("take_damage"):
					body.take_damage(get_damage_amount())
		else:
			if hit_once.has(id):
				continue
			hit_once[id] = true
			if body.has_method("take_damage"):
				body.take_damage(get_damage_amount())
	for key in repeat_timers.keys():
		repeat_timers[key] = maxf(0.0, float(repeat_timers[key]) - delta)
	if elapsed >= lifetime:
		queue_free()