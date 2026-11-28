extends Node

const QUARTERS := ["Q1 — Funções", "Q2 — Limites", "Q3 — Derivadas", "Q4 — Integrais"]
const QUARTER_MATH_TYPES := {
	0: "Funções (f(x), domínio, imagem, composição)",
	1: "Limites (lim x→a, ∞, indeterminações)",
	2: "Derivadas (definição, regras, aplicações)",
	3: "Integrais (indefinida, definida, TFC)"
}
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
		unlocked_quarters += 1

func on_miniboss_killed(kill_time: float) -> void:
	miniboss_kills += 1
	miniboss_kill_times.append(kill_time)
	# Um kill desbloqueia no máximo um quadrante, mas o tempo exigido é
	# cumulativo (Q2 em 3min, Q3 em 6min, Q4 em 9min). Assim um kill tardio
	# não deixa a progressão presa numa janela que já passou.
	var required_time := 180.0 * float(unlocked_quarters)
	if kill_time >= required_time and unlocked_quarters < QUARTERS.size():
		unlock_next_quarter()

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

func get_current_math_type(position: Vector2) -> String:
	var current := get_quarter_index_at(position)
	if is_quarter_unlocked(current):
		return QUARTER_MATH_TYPES.get(current, "Desconhecido")
	return "LOCKED"
