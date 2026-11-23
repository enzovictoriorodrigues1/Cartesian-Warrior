extends Node2D

const CLOSED_TEXTURE = preload("res://assets/Arts/bau-normal.png")
const MIMIC_TEXTURE = preload("res://assets/Arts/bau-mimic.png")
const STATION_TEXTURE = preload("res://assets/Arts/estacao-matematica.png")
const OPEN_RANGE := 72.0

const STATION_POSITIONS := {
	"coordinates": [
		Vector2(280, -300),
		Vector2(1200, -700),
		Vector2(600, -1500),
		Vector2(2000, -1300),
	],
	"pythagoras": [
		Vector2(-760, 450),
		Vector2(-1500, 1100),
		Vector2(-500, 1600),
		Vector2(-2200, 900),
	],
	"progression": [
		Vector2(790, 840),
		Vector2(1600, 500),
		Vector2(900, 1700),
		Vector2(2200, 1400),
	],
	"system": [
		Vector2(-1050, -920),
		Vector2(-500, -1600),
		Vector2(-1900, -600),
		Vector2(-1600, -1700),
	],
}

var rng := RandomNumberGenerator.new()
var prompt: Label
@onready var player = $"../Player"
@onready var ui = $"../GameUI"

func _ready() -> void:
	add_to_group("map_chest_manager")
	rng.randomize()
	for kind in STATION_POSITIONS:
		for point in STATION_POSITIONS[kind]:
			var station := _place_interaction(STATION_TEXTURE, point, "math_stations")
			station.set_meta("challenge_kind", kind)

	prompt = Label.new()
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.size.x = 230.0
	prompt.add_theme_font_size_override("font_size", 22)
	prompt.add_theme_color_override("font_outline_color", Color("#27243a"))
	prompt.add_theme_constant_override("outline_size", 7)
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt.z_index = 2
	add_child(prompt)
	prompt.hide()

func spawn_miniboss_chest(point: Vector2) -> void:
	_place_interaction(CLOSED_TEXTURE, to_local(point), "chests")

func _place_interaction(texture: Texture2D, point: Vector2, group: StringName) -> Sprite2D:
	var marker := Sprite2D.new()
	marker.texture = texture
	marker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	marker.position = point
	marker.scale = Vector2(3, 3)
	marker.z_index = 1
	add_child(marker)
	marker.add_to_group(group)
	marker.add_to_group("map_interactables")
	return marker

func _process(_delta: float) -> void:
	var target := _find_nearest()
	prompt.visible = is_instance_valid(target)
	if target:
		prompt.text = "E  Resolver desafio" if target.is_in_group("math_stations") else "E  Abrir baú"
		prompt.global_position = target.global_position - Vector2(115, 58)

func _find_nearest() -> Sprite2D:
	if not is_instance_valid(player):
		return null
	var closest: Sprite2D
	var limit := OPEN_RANGE * OPEN_RANGE
	for node in get_tree().get_nodes_in_group("map_interactables"):
		var chest := node as Sprite2D
		if chest == null:
			continue
		var distance := chest.global_position.distance_squared_to(player.global_position)
		if distance <= limit:
			closest = chest
			limit = distance
	return closest

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		if _open_nearest():
			get_viewport().set_input_as_handled()

func _open_nearest() -> bool:
	if get_tree().paused:
		return false
	var target := _find_nearest()
	if not target:
		return false
	if target.is_in_group("chests") and not QuarterManager.can_open_chest():
		return false
	if target.is_in_group("chests") and not QuarterManager.consume_miniboss_kill():
		return false
	target.remove_from_group("map_interactables")
	prompt.hide()
	if target.is_in_group("math_stations"):
		target.remove_from_group("math_stations")
		ui.mimic_challenge.start_station(target.get_meta("challenge_kind"), target, ui.grant_station_skill_point)
	else:
		target.remove_from_group("chests")
		var mimic_chance: float = BalanceConfig.mimic_chest_chance + MetaShop.acquire().get_mimic_quality_bonus()
		if rng.randf() < mimic_chance:
			target.texture = MIMIC_TEXTURE
			ui.mimic_challenge.start(player.get_node("WeaponManager"), target)
		else:
			target.queue_free()
			ui.grant_skill_point()
	return true
