extends Node

const QUARTERS := ["Q1 — Funções", "Q2 — Limites", "Q3 — Derivadas", "Q4 — Integrais"]
var unlocked_quarters: int = 1
var miniboss_kills: int = 0

func get_quarter_index_at(position: Vector2) -> int:
	if position.x >= 0.0 and position.y <= 0.0: return 0
	if position.x < 0.0 and position.y <= 0.0: return 1
	if position.x < 0.0 and position.y > 0.0: return 2
	return 3

func get_current_quarter_index(position: Vector2) -> int:
	return get_quarter_index_at(position)

func is_quarter_unlocked(index: int) -> bool:
	return index >= 0 and index < unlocked_quarters

func unlock_next_quarter() -> void:
	if unlocked_quarters < QUARTERS.size():
		unlocked_quarters += 1

func add_miniboss_kill() -> void:
	miniboss_kills += 1

func can_open_chest() -> bool:
	return miniboss_kills > 0

func consume_miniboss_kill() -> bool:
	if miniboss_kills <= 0: return false
	miniboss_kills -= 1
	return true

func get_hud_text(position: Vector2) -> String:
	var current := get_quarter_index_at(position)
	var locked: Array[String] = []
	for index in range(QUARTERS.size()):
		if not is_quarter_unlocked(index): locked.append(QUARTERS[index])
	var current_state: String = QUARTERS[current] if is_quarter_unlocked(current) else "%s (LOCKED)" % QUARTERS[current]
	return "%s  •  Locked: %s" % [current_state, ", ".join(locked) if not locked.is_empty() else "None"]
