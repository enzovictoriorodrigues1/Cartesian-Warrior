extends Node

const QUARTERS := [
	"Q1 — Vetores e Geometria Analítica",
	"Q2 — Matrizes e Sistemas Lineares",
	"Q3 — Transformações Lineares",
	"Q4 — Autovalores e Autovetores"
]
const QUARTER_MATH_TYPES := {
	0: "Vetores (produto escalar, norma, projeção)",
	1: "Matrizes (determinante, inversa, Ax=b)",
	2: "Transformações Lineares (T(v)=Av, rotação, reflexão)",
	3: "Autovalores e Autovetores (Av=λv, covariância)"
}
const QUARTER_XP_MULTIPLIERS := [1.0, 1.35, 1.75, 2.25]
const QUARTER_DROP_MULTIPLIERS := [1.0, 1.25, 1.5, 1.8]

signal quarter_unlocked(quarter_index: int)

var unlocked_quarters: int = 1
var miniboss_kills: int = 0
var miniboss_kill_times: Array[float] = []  # Track when minibosses were killed

func reset() -> void:
	unlocked_quarters = 1
	miniboss_kills = 0
	miniboss_kill_times.clear()

func get_quarter_index_at(position: Vector2) -> int:
	if position.x >= 0.0 and position.y <= 0.0: return 0
	if position.x < 0.0 and position.y <= 0.0: return 1
	if position.x < 0.0 and position.y > 0.0: return 2
	return 3

func is_quarter_unlocked(index: int) -> bool:
	return index >= 0 and index < unlocked_quarters

func unlock_next_quarter() -> void:
	if unlocked_quarters < QUARTERS.size():
		var new_index := unlocked_quarters
		unlocked_quarters += 1
		quarter_unlocked.emit(new_index)

func get_xp_multiplier(quarter_index: int) -> float:
	if quarter_index >= 0 and quarter_index < QUARTER_XP_MULTIPLIERS.size():
		return QUARTER_XP_MULTIPLIERS[quarter_index]
	return 1.0

func get_drop_multiplier(quarter_index: int) -> float:
	if quarter_index >= 0 and quarter_index < QUARTER_DROP_MULTIPLIERS.size():
		return QUARTER_DROP_MULTIPLIERS[quarter_index]
	return 1.0

func on_miniboss_killed(kill_time: float) -> void:
	miniboss_kills += 1
	miniboss_kill_times.append(kill_time)
	# Um kill desbloqueia no máximo um quadrante, mas o tempo exigido é
	# cumulativo (Q2 em 4min, Q3 em 8min, Q4 em 12min). Assim um kill tardio
	# não deixa a progressão presa numa janela que já passou.
	var required_time := 240.0 * float(unlocked_quarters)
	if kill_time >= required_time and unlocked_quarters < QUARTERS.size():
		unlock_next_quarter()

func can_open_chest() -> bool:
	return miniboss_kills > 0

func grant_chest_token() -> void:
	miniboss_kills += 1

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

func get_current_math_type(position: Vector2) -> String:
	var current := get_quarter_index_at(position)
	if is_quarter_unlocked(current):
		return QUARTER_MATH_TYPES.get(current, "Desconhecido")
	return "LOCKED"
