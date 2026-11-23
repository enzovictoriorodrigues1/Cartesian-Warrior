extends Area2D

@export_enum("heal", "xp", "clear") var effect: String = "heal"
@export var amount: float = 35.0
var collected: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var icon := get_node_or_null("Icon") as Label
	if icon:
		match effect:
			"heal":
				icon.text = "∫"
				icon.add_theme_color_override("font_color", Color(0.2, 0.85, 0.35))
			"xp":
				icon.text = "√"
				icon.add_theme_color_override("font_color", Color(0.15, 0.7, 1.0))
			"clear":
				icon.text = "Σ"
				icon.add_theme_color_override("font_color", Color(1.0, 0.25, 0.2))

func _on_body_entered(body: Node2D) -> void:
	if collected or not body.is_in_group("player"):
		return
	collected = true
	match effect:
		"heal":
			if body.has_method("heal"):
				body.heal(amount)
		"xp":
			if body.has_method("add_xp"):
				body.add_xp(amount)
				for gem in get_tree().get_nodes_in_group("collectibles"):
					if gem.has_method("attract_instantly"):
						gem.attract_instantly()
		"clear":
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if enemy != body and enemy.has_method("take_damage"):
					if enemy.is_in_group("bosses") and "health" in enemy:
						enemy.take_damage(float(enemy.health) * 0.25)
					else:
						enemy.set_meta("suppress_math_pickup_drop", true)
						enemy.take_damage(1000000.0)
	queue_free()
