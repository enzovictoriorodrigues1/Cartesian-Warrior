extends Node2D

const CLOSED_TEXTURE = preload("res://assets/Arts/bau-normal.png")
const MIMIC_TEXTURE = preload("res://assets/Arts/bau-mimic.png")
const STATION_TEXTURE = preload("res://assets/Arts/estacao-matematica.png")
const OPEN_RANGE := 72.0

const STATION_POSITIONS := {
	"coordinates": Vector2(280, -300),
	"pythagoras": Vector2(-760, 450),
	"progression": Vector2(790, 840),
	"system": Vector2(-1050, -920),
}
const STATION_QUARTERS := {
	"coordinates": 0,
	"system": 1,
	"pythagoras": 2,
	"progression": 3,
}

var rng := RandomNumberGenerator.new()
var prompt: Label
@onready var player = $"../Player"
@onready var ui = $"../GameUI"

func _ready() -> void:
	add_to_group("map_chest_manager")
	for kind in STATION_POSITIONS:
		var station := _place_interaction(STATION_TEXTURE, STATION_POSITIONS[kind], "math_stations")
		station.set_meta("challenge_kind", kind)
		station.set_meta("quarter_index", STATION_QUARTERS[kind])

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
	var closest: Sprite2D
	var limit := OPEN_RANGE * OPEN_RANGE
	for node in get_tree().get_nodes_in_group("map_interactables"):
		var chest := node as Sprite2D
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
		var quarter_index := int(target.get_meta("quarter_index"))
		ui.mimic_challenge.start_station(target.get_meta("challenge_kind"), target, ui.grant_station_skill_point.bind(quarter_index))
	else:
		target.remove_from_group("chests")
		if rng.randi_range(1, 5) == 1:
			target.texture = MIMIC_TEXTURE
			ui.mimic_challenge.start(player.get_node("WeaponManager"), target)
		else:
			target.queue_free()
			ui.grant_skill_point()
	return true
