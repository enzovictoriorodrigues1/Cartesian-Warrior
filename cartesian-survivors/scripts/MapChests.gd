extends Node2D

const CLOSED_TEXTURE = preload("res://assets/Arts/bau-normal.png")
const MIMIC_TEXTURE = preload("res://assets/Arts/bau-mimic.png")
const STATION_TEXTURE = preload("res://assets/Arts/estacao-matematica.png")
const OPEN_RANGE := 72.0
const STATION_SPAWN_INTERVAL := 30.0
const MAX_ACTIVE_STATIONS := 20
const QUARTER_KINDS := ["coordinates", "system", "pythagoras", "progression"]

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
var _station_spawn_timer: float = 0.0
@onready var player = $"../Player"
@onready var ui = $"../GameUI"

func _ready() -> void:
	add_to_group("map_chest_manager")
	rng.randomize()
	if not QuarterManager.quarter_unlocked.is_connected(_on_quarter_unlocked):
		QuarterManager.quarter_unlocked.connect(_on_quarter_unlocked)
	var is_demo: bool = has_node("/root/GameState") and get_node("/root/GameState").demo_mode
	if is_demo:
		for quarter_idx in range(4):
			var sx := 1.0 if quarter_idx == 0 or quarter_idx == 3 else -1.0
			var sy := -1.0 if quarter_idx == 0 or quarter_idx == 1 else 1.0
			for offset in [Vector2(360, 360), Vector2(1050, 420), Vector2(650, 1050), Vector2(1500, 900), Vector2(1050, 1650)]:
				var station := _place_interaction(STATION_TEXTURE, Vector2(sx * offset.x, sy * offset.y), "math_stations")
				station.set_meta("challenge_kind", QUARTER_KINDS[quarter_idx])
	else:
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

func _on_quarter_unlocked(quarter_index: int) -> void:
	if has_node("/root/GameState") and get_node("/root/GameState").demo_mode:
		return
	var sign_x := 1.0 if (quarter_index == 0 or quarter_index == 3) else -1.0
	var sign_y := -1.0 if (quarter_index == 0 or quarter_index == 1) else 1.0
	var welcome_pos := Vector2(sign_x * 460.0, sign_y * 460.0)
	QuarterManager.grant_chest_token()
	spawn_miniboss_chest(welcome_pos)
	var station_pos := Vector2(sign_x * 580.0, sign_y * 380.0)
	var station := _place_interaction(STATION_TEXTURE, to_local(station_pos), "math_stations")
	station.set_meta("challenge_kind", QUARTER_KINDS[clampi(quarter_index, 0, QUARTER_KINDS.size() - 1)])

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

func _process(delta: float) -> void:
	if not get_tree().paused:
		var is_demo: bool = has_node("/root/GameState") and bool(get_node("/root/GameState").demo_mode)
		if not is_demo:
			_station_spawn_timer += delta
			if _station_spawn_timer >= STATION_SPAWN_INTERVAL:
				_station_spawn_timer = 0.0
				_spawn_station_in_player_quarter()
	var target := _find_nearest()
	if target and target.is_in_group("math_stations") and has_node("/root/GameState") and get_node("/root/GameState").demo_mode and get_node("/root/GameState").has_demo_problems(QuarterManager.get_quarter_index_at(target.global_position)):
		_open_nearest()
		return
	prompt.visible = is_instance_valid(target)
	if target:
		prompt.text = "E  Resolver desafio" if target.is_in_group("math_stations") else "E  Abrir baú"
		prompt.global_position = target.global_position - Vector2(115, 58)

func _has_station_in_quarter(quarter_idx: int) -> bool:
	for node in get_tree().get_nodes_in_group("math_stations"):
		if node is Node2D and QuarterManager.get_quarter_index_at((node as Node2D).global_position) == quarter_idx:
			return true
	return false

func _spawn_station_in_player_quarter() -> void:
	if not is_instance_valid(player):
		return
	if has_node("/root/GameState") and get_node("/root/GameState").demo_mode and not get_node("/root/GameState").has_demo_problems(QuarterManager.get_quarter_index_at(player.global_position)):
		return
	if get_tree().get_nodes_in_group("math_stations").size() >= MAX_ACTIVE_STATIONS:
		return
	var quarter_idx := QuarterManager.get_quarter_index_at(player.global_position)
	var half := BalanceConfig.world_half_size - Vector2(80.0, 80.0)
	var spawn_pos: Vector2 = player.global_position
	var found := false
	for _attempt in range(16):
		var angle := rng.randf() * TAU
		var dist := rng.randf_range(220.0, 520.0)
		var candidate: Vector2 = player.global_position + Vector2.from_angle(angle) * dist
		candidate.x = clampf(candidate.x, -half.x, half.x)
		candidate.y = clampf(candidate.y, -half.y, half.y)
		if QuarterManager.get_quarter_index_at(candidate) == quarter_idx:
			spawn_pos = candidate
			found = true
			break
	if not found:
		var sign_x := 1.0 if (quarter_idx == 0 or quarter_idx == 3) else -1.0
		var sign_y := -1.0 if (quarter_idx == 0 or quarter_idx == 1) else 1.0
		spawn_pos = Vector2(
			clampf(player.global_position.x + sign_x * 220.0, -half.x, half.x),
			clampf(player.global_position.y + sign_y * 220.0, -half.y, half.y)
		)
	var station := _place_interaction(STATION_TEXTURE, to_local(spawn_pos), "math_stations")
	station.set_meta("challenge_kind", QUARTER_KINDS[clampi(quarter_idx, 0, QUARTER_KINDS.size() - 1)])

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
		var q_idx := QuarterManager.get_quarter_index_at(target.global_position)
		ui.mimic_challenge.start_station(target.get_meta("challenge_kind"), target, ui.grant_station_skill_point.bind(q_idx))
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
