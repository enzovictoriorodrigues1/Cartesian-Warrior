extends Area2D

@export var bonus_xp: float = 100.0
var collected: bool = false

func _ready() -> void:
	add_to_group("collectibles")
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if collected or not body.is_in_group("player"):
		return
	collected = true
	if body.has_method("add_xp"):
		body.add_xp(bonus_xp)
	queue_free()
