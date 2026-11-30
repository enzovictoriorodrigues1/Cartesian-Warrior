class_name ExperienceGem extends Area2D

## Gema de XP.
##
## O merge é centralizado: uma vez a cada MERGE_TICK_FRAMES quadros de física,
## a primeira gema que processa faz uma varredura única (O(n)) de todas as gemas
## livres e funde as que estão na mesma célula da grade espacial. Isso evita o
## merge em cadeia do modelo antigo, em que uma gema já absorvida podia absorver
## outras gemas antes de ser liberada — fazendo esses valores desaparecerem.

const MERGE_RADIUS: float = 80.0
const MERGE_TICK_FRAMES: int = 8
const MAX_VISUAL_SCALE: float = 2.6
const XP_FOR_FULL_SCALE: float = 150.0

static var _last_merge_frame: int = -1

@export var xp_value: float = 25.0
var player: CharacterBody2D
var is_attracted: bool = false
var speed: float = 400.0
var collected: bool = false
var _pulse_phase: float = 0.0

func _ready() -> void:
	add_to_group("collectibles")
	body_entered.connect(_on_body_entered)
	_pulse_phase = randf() * TAU
	var rect := get_node_or_null("ColorRect") as CanvasItem
	if rect:
		rect.visible = false
	_update_visual()

func attract_instantly() -> void:
	is_attracted = true

func _physics_process(delta: float) -> void:
	if collected:
		return
	_pulse_phase += delta * 6.0
	queue_redraw()

	_try_merge_tick()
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

## Dispara no máximo uma varredura global por tick, independentemente de
## quantas gemas existem na cena.
static func _try_merge_tick() -> void:
	var frame := Engine.get_physics_frames()
	if frame == _last_merge_frame:
		return
	if _last_merge_frame >= 0 and frame - _last_merge_frame < MERGE_TICK_FRAMES:
		return
	_last_merge_frame = frame
	_merge_all_gems()

static func _merge_all_gems() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var buckets: Dictionary = {}
	var r_sq := MERGE_RADIUS * MERGE_RADIUS
	for node in tree.get_nodes_in_group("collectibles"):
		var gem := node as ExperienceGem
		if gem == null or gem.collected or gem.is_attracted or gem.is_queued_for_deletion():
			continue
		var cell := Vector2i(
			floori(gem.global_position.x / MERGE_RADIUS),
			floori(gem.global_position.y / MERGE_RADIUS))
		var target_gem: ExperienceGem = null
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var neighbor := buckets.get(Vector2i(cell.x + dx, cell.y + dy)) as ExperienceGem
				if neighbor == null or not is_instance_valid(neighbor) or neighbor.collected or neighbor.is_queued_for_deletion():
					continue
				if neighbor.global_position.distance_squared_to(gem.global_position) <= r_sq:
					target_gem = neighbor
					break
			if target_gem != null:
				break
		if target_gem == null:
			buckets[cell] = gem
		else:
			target_gem._absorb(gem)

func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_pulse_phase)
	var is_big := xp_value >= 50.0
	var is_huge := xp_value >= 120.0
	var outer_col := Color("#1b5e20") if not is_huge else Color("#6a3b00")
	var mid_col := Color("#39d353").lerp(Color("#ffe047"), pulse * 0.45)
	if is_huge:
		mid_col = Color("#ff9800").lerp(Color("#fff176"), pulse * 0.55)
	elif is_big:
		mid_col = Color("#7ee787").lerp(Color("#d2ff52"), pulse * 0.5)
	var core_col := Color("#eaff9e") if not is_huge else Color("#fff9c4")
	# Pixelated Minecraft-style XP orb
	draw_rect(Rect2(-5, -5, 10, 10), outer_col)
	draw_rect(Rect2(-6, -3, 12, 6), outer_col)
	draw_rect(Rect2(-3, -6, 6, 12), outer_col)
	draw_rect(Rect2(-4, -4, 8, 8), mid_col)
	draw_rect(Rect2(-5, -2, 10, 4), mid_col)
	draw_rect(Rect2(-2, -5, 4, 10), mid_col)
	draw_rect(Rect2(-2, -2, 4, 4), core_col)
	draw_rect(Rect2(-3, -3, 2, 2), Color.WHITE)

## Transfere o valor da outra gema e a libera. Nunca absorve uma gema já
## coletada/absorvida, para nenhum valor de XP ser descartado.
func _absorb(other: ExperienceGem) -> void:
	if other == self or other.collected or other.is_queued_for_deletion():
		return
	xp_value += other.xp_value
	other.xp_value = 0.0
	other.collected = true
	other.queue_free()
	_update_visual()

func _update_visual() -> void:
	scale = Vector2.ONE * minf(MAX_VISUAL_SCALE, 1.0 + xp_value / XP_FOR_FULL_SCALE)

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
