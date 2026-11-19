class_name ExperienceGem extends Area2D

@export var xp_value: float = 25.0
var player: CharacterBody2D
var is_attracted: bool = false
var speed: float = 400.0
var collected: bool = false

var merge_timer: float = 0.0

func _ready() -> void:
	add_to_group("collectibles")
	body_entered.connect(_on_body_entered)

func attract_instantly() -> void:
	is_attracted = true

func _physics_process(delta: float) -> void:
	merge_timer += delta
	if merge_timer > 1.0 and not is_attracted and not collected:
		merge_timer = 0.0
		for other in get_tree().get_nodes_in_group("collectibles"):
			if other != self and other is ExperienceGem and not other.collected and not other.is_attracted:
				if global_position.distance_to(other.global_position) < 40.0:
					xp_value += other.xp_value
					other.collected = true
					other.queue_free()
					scale = Vector2.ONE * min(2.5, 1.0 + xp_value / 100.0)
					break

	if collected:
		return
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as CharacterBody2D
		if not is_instance_valid(player):
			return
	var collection_radius := 120.0
	if "collection_radius" in player:
		collection_radius = player.collection_radius
	if global_position.distance_to(player.global_position) <= collection_radius:
		is_attracted = true
	if is_attracted:
		var direction := (player.global_position - global_position).normalized()
		global_position += direction * speed * delta
		speed += 400.0 * delta
		if global_position.distance_to(player.global_position) < 20.0:
			_collect(player)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_collect(body)

func _collect(body: Node2D) -> void:
	if collected:
		return
	collected = true
	if body.has_method("add_xp"):
		body.add_xp(xp_value)
	queue_free()
