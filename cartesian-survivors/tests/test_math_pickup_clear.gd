extends Node

const ENEMY_SCENE = preload("res://scenes/Enemy.tscn")
const PICKUP_SCENE = preload("res://scenes/MathPickup.tscn")

func _ready() -> void:
	var player := CharacterBody2D.new()
	player.add_to_group("player")
	add_child(player)

	var boss := ENEMY_SCENE.instantiate() as CharacterBody2D
	boss.configure_variant("dodecagon", false, true)
	add_child(boss)
	boss.health = 400.0
	boss.max_health = 400.0

	var common := ENEMY_SCENE.instantiate() as CharacterBody2D
	common.configure_variant("square")
	add_child(common)
	common.health = 100.0
	common.max_health = 100.0

	var pickup := PICKUP_SCENE.instantiate() as Area2D
	pickup.effect = "clear"
	add_child(pickup)
	pickup._on_body_entered(player)

	if not is_equal_approx(boss.health, 300.0):
		_fail("The red pickup must remove exactly 25%% of a boss's current health; got %.1f" % boss.health)
		return
	if not common.is_dead:
		_fail("The red pickup must still eliminate common enemies")
		return
	print("PASS: red pickup boss damage")
	get_tree().quit(0)

func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)
