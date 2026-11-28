class_name ExperienceGem extends Area2D

## Gema de XP.
##
## O merge é centralizado: uma vez a cada MERGE_TICK_FRAMES quadros de física,
## a primeira gema que processa faz uma varredura única (O(n)) de todas as gemas
## livres e funde as que estão na mesma célula da grade espacial. Isso evita o
## merge em cadeia do modelo antigo, em que uma gema já absorvida podia absorver
## outras gemas antes de ser liberada — fazendo esses valores desaparecerem.

const MERGE_RADIUS: float = 48.0
const MERGE_TICK_FRAMES: int = 15
const MAX_VISUAL_SCALE: float = 2.5
const XP_FOR_FULL_SCALE: float = 100.0

static var _last_merge_frame: int = -1

@export var xp_value: float = 25.0
var player: CharacterBody2D
var is_attracted: bool = false
var speed: float = 400.0
var collected: bool = false

func _ready() -> void:
	add_to_group("collectibles")
	body_entered.connect(_on_body_entered)
	_update_visual()

func attract_instantly() -> void:
	is_attracted = true

func _physics_process(delta: float) -> void:
	if collected:
		return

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
	for node in tree.get_nodes_in_group("collectibles"):
		var gem := node as ExperienceGem
		if gem == null or gem.collected or gem.is_attracted or gem.is_queued_for_deletion():
			continue
		var cell := Vector2i(
			floori(gem.global_position.x / MERGE_RADIUS),
			floori(gem.global_position.y / MERGE_RADIUS))
		var existing := buckets.get(cell) as ExperienceGem
		if existing == null or not is_instance_valid(existing) or existing.collected or existing.is_queued_for_deletion():
			buckets[cell] = gem
		else:
			existing._absorb(gem)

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
