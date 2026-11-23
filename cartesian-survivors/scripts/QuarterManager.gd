extends Node

signal game_completed

const QUARTERS := ["Q1 — Funções", "Q2 — Limites", "Q3 — Derivadas", "Q4 — Integrais"]
var unlocked_quarters: int = 1
var miniboss_kills: int = 0
var solved_equations: Array[bool] = [false, false, false, false]
var defeated_bosses: Array[bool] = [false, false, false, false]
var boss_active: bool = false
var completion_announced: bool = false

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

func reset_run() -> void:
	unlocked_quarters = 1
	miniboss_kills = 0
	solved_equations = [false, false, false, false]
	defeated_bosses = [false, false, false, false]
	boss_active = false
	completion_announced = false

func get_progress_quarter() -> int:
	for index in range(QUARTERS.size()):
		if not defeated_bosses[index]:
			return index
	return QUARTERS.size()

func mark_equation_solved(index: int) -> void:
	if index == get_progress_quarter() and is_quarter_unlocked(index):
		solved_equations[index] = true

func can_spawn_boss() -> bool:
	var index := get_progress_quarter()
	return index < QUARTERS.size() and is_quarter_unlocked(index) and solved_equations[index] and not boss_active

func mark_boss_spawned() -> void:
	if can_spawn_boss():
		boss_active = true

func register_boss_defeat() -> void:
	var index := get_progress_quarter()
	if index >= QUARTERS.size() or not solved_equations[index]:
		return
	defeated_bosses[index] = true
	boss_active = false
	unlock_next_quarter()
	if get_progress_quarter() >= QUARTERS.size() and not completion_announced:
		completion_announced = true
		game_completed.emit()

func constrain_position(previous: Vector2, desired: Vector2) -> Vector2:
	if is_quarter_unlocked(get_quarter_index_at(desired)):
		return desired
	var result := previous
	var x_candidate := Vector2(desired.x, previous.y)
	if is_quarter_unlocked(get_quarter_index_at(x_candidate)):
		result.x = desired.x
	var y_candidate := Vector2(result.x, desired.y)
	if is_quarter_unlocked(get_quarter_index_at(y_candidate)):
		result.y = desired.y
	return result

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
	return QUARTERS[current] if is_quarter_unlocked(current) else "%s — BLOQUEADO" % QUARTERS[current]

func get_objective_title() -> String:
	var index := get_progress_quarter()
	if index >= QUARTERS.size():
		return "PLANO CARTESIANO CONQUISTADO"
	return "OBJETIVO — %s" % QUARTERS[index]

func get_objective_text() -> String:
	var index := get_progress_quarter()
	if index >= QUARTERS.size():
		return "Todos os bosses foram derrotados."
	if not solved_equations[index]:
		return "1. Encontre a estação  •  2. Resolva a equação  •  3. Derrote o boss"
	if boss_active:
		return "Equação resolvida ✓  •  BOSS LIBERADO — derrote-o para abrir o próximo quadrante"
	return "Equação resolvida ✓  •  O boss está chegando"
