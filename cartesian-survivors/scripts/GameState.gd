extends Node

var selected_character: String = "p1"
var quarter_tutorial_shown: bool = false
var how_to_play_shown: bool = false
var demo_mode: bool = false
var pocket_mode: bool = false
var demo_selected_config: Dictionary = {}
var demo_queues: Dictionary = {}
var demo_boss_spawned: Array[bool] = [false, false, false, false]
var demo_pending_next_quarter: int = -1

func reset_demo_queues(selected: Dictionary) -> void:
	demo_queues.clear()
	demo_pending_next_quarter = -1
	var defaults := {0: [4, 5, 6, 7, 8], 1: [0, 1, 2, 3, 0], 2: [0, 1, 2, 3, 4], 3: [0, 1, 2, 3, 4]}
	for q in range(4):
		var arr: Array[int] = []
		for item in selected.get(q, []):
			arr.append(int(item))
		for item in defaults[q]:
			if arr.size() >= 5:
				break
			arr.append(int(item))
		arr.resize(5)
		demo_queues[q] = arr
	demo_boss_spawned = [false, false, false, false]

func has_demo_problems(quarter_idx: int) -> bool:
	var arr: Array = demo_queues.get(quarter_idx, [])
	return not arr.is_empty()

func pop_demo_problem(quarter_idx: int) -> int:
	var arr: Array = demo_queues.get(quarter_idx, [])
	if arr.is_empty():
		return -1
	return int(arr.pop_front())

func requeue_demo_problem(quarter_idx: int, problem_id: int) -> void:
	if problem_id < 0:
		return
	var arr: Array = demo_queues.get(quarter_idx, [])
	arr.append(problem_id)
	demo_queues[quarter_idx] = arr

func get_first_demo_quarter() -> int:
	for q in range(4):
		if has_demo_problems(q):
			return q
	return 0

func get_next_demo_quarter(after_q: int) -> int:
	for q in range(after_q + 1, 4):
		if has_demo_problems(q):
			return q
	return -1

# MetaShop instance for persistent access
var meta_shop: MetaShop

func _ready() -> void:
	meta_shop = MetaShop.new()
	meta_shop.name = "MetaShop"
	add_child(meta_shop)
	meta_shop.load_data()
	set_meta("meta_shop", meta_shop)

## Recarrega o save do disco. Chamado ao iniciar uma partida para que
## compras feitas na Skill Tree valham imediatamente.
func reload_meta() -> void:
	if meta_shop:
		meta_shop.load_data()

const CHARACTERS = {
	"p1": {
		"name": "Euler (P1)",
		"title": "O Matemático Clássico",
		"desc": "Equilibrado. Começa com o Lápis.",
		"texture_path": "res://assets/Arts/P1_Static.png",
		"starting_weapon": "pencil",
		"hp": 100.0,
		"speed": 320.0,
		"collection_radius": 140.0
	}
}
