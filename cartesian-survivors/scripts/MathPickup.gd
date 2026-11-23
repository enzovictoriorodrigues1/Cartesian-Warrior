extends Area2D

@export_enum("heal", "xp", "damage") var effect: String = "heal"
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
			"damage":
				icon.text = "Σ"
				icon.add_theme_color_override("font_color", Color(1.0, 0.45, 0.2))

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
		"damage":
			# Somatório: apenas aumenta o dano por um tempo curto.
			var manager := body.get_node_or_null("WeaponManager")
			if manager and manager.has_method("grant_damage_boost"):
				manager.grant_damage_boost()
	queue_free()
