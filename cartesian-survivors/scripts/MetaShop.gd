class_name MetaShop extends Node

const SAVE_PATH = "user://cartesian_meta.save"

## Instância compartilhada guardada pelo autoload GameState.
## Usar esta função evita múltiplas cópias do save em memória
## (compras na Skill Tree não apareciam na partida seguinte).
static func shared() -> MetaShop:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var gs := tree.root.get_node_or_null("GameState")
	if gs == null:
		return null
	var shop = gs.get("meta_shop")
	return shop as MetaShop

## Retorna a instância compartilhada ou cria uma temporária (sem GameState).
static func acquire() -> MetaShop:
	var shop := shared()
	if shop != null:
		return shop
	var fallback := MetaShop.new()
	fallback.load_data()
	return fallback

var coins: int = 0
var knowledge: int = 0

## Modo de teste: conhecimento ilimitado, sem gravar nada no save.
## Ativado automaticamente ao rodar pelo editor; também pode ser ligado com
## `--infinite-knowledge` (ou `--test-knowledge`) na linha de comando, com
## CARTESIAN_INFINITE_KNOWLEDGE=1 no ambiente, ou com F9 na árvore de
## habilidades. Use `--no-infinite-knowledge` para desligar no editor.
var infinite_knowledge: bool = false

func _init() -> void:
	infinite_knowledge = _detect_infinite_knowledge()

static func _detect_infinite_knowledge() -> bool:
	var enabled := ["--infinite-knowledge", "--test-knowledge"]
	var disabled := ["--no-infinite-knowledge"]
	for arg in OS.get_cmdline_args():
		if arg in enabled:
			return true
		if arg in disabled:
			return false
	for arg in OS.get_cmdline_user_args():
		if arg in enabled:
			return true
		if arg in disabled:
			return false
	var env := OS.get_environment("CARTESIAN_INFINITE_KNOWLEDGE").to_lower()
	if env == "1" or env == "true":
		return true
	if env == "0" or env == "false":
		return false
	# Rodando pelo editor (sessão de teste): conhecimento infinito por padrão.
	return OS.has_feature("editor")

# Upgrade definitions: { key -> { max_level, cost_base, cost_scale, prereqs[] } }
var upgrade_defs := {
	# Core (original)
	"max_hp":        { "max_level": 10, "cost_base": 5, "cost_scale": 5, "prereqs": [] },
	"damage":        { "max_level": 10, "cost_base": 5, "cost_scale": 5, "prereqs": [] },
	"speed":         { "max_level": 10, "cost_base": 5, "cost_scale": 5, "prereqs": [] },
	"magnet":        { "max_level": 10, "cost_base": 5, "cost_scale": 5, "prereqs": [] },
	"cooldown":      { "max_level": 10, "cost_base": 5, "cost_scale": 5, "prereqs": [] },

	# Calculus branch
	"derivative":    { "max_level": 10, "cost_base": 8, "cost_scale": 6, "prereqs": ["cooldown"] },
	"integral":      { "max_level": 10, "cost_base": 8, "cost_scale": 6, "prereqs": [] },
	"limit":         { "max_level": 8,  "cost_base": 10, "cost_scale": 7, "prereqs": ["derivative", "integral"] },

	# Geometry branch
	"symmetry":      { "max_level": 5,  "cost_base": 6, "cost_scale": 6, "prereqs": ["damage"] },
	"fractal":       { "max_level": 10, "cost_base": 8, "cost_scale": 6, "prereqs": ["symmetry"] },

	# Linear Algebra branch
	"vector":        { "max_level": 5,  "cost_base": 6, "cost_scale": 6, "prereqs": ["speed"] },
	"matrix":        { "max_level": 5,  "cost_base": 8, "cost_scale": 7, "prereqs": ["vector"] },

	# Number Theory branch
	"prime":         { "max_level": 10, "cost_base": 6, "cost_scale": 5, "prereqs": ["integral"] },

	# Utility
	"projectile_pierce": { "max_level": 5, "cost_base": 7, "cost_scale": 6, "prereqs": ["damage"] },
	"area_radius":       { "max_level": 10, "cost_base": 5, "cost_scale": 5, "prereqs": [] },
	"luck":              { "max_level": 10, "cost_base": 6, "cost_scale": 5, "prereqs": ["prime"] },

	# Quality of Life
	"starting_level":    { "max_level": 3, "cost_base": 15, "cost_scale": 10, "prereqs": ["limit"] },
}

var upgrades := {}

func _init_defs() -> void:
	for key in upgrade_defs.keys():
		if not upgrades.has(key):
			upgrades[key] = 0

func get_upgrade_cost(upgrade_key: String) -> int:
	var def: Dictionary = upgrade_defs.get(upgrade_key)
	if not def:
		return 9999
	var lvl: int = upgrades.get(upgrade_key, 0)
	return def.cost_base + lvl * def.cost_scale

func can_buy_upgrade(upgrade_key: String) -> bool:
	var def: Dictionary = upgrade_defs.get(upgrade_key)
	if not def:
		return false
	var lvl: int = upgrades.get(upgrade_key, 0)
	if lvl >= def.max_level:
		return false
	if not infinite_knowledge and knowledge < get_upgrade_cost(upgrade_key):
		return false
	# Check prerequisites
	for prereq in def.prereqs:
		if upgrades.get(prereq, 0) <= 0:
			return false
	return true

func is_unlocked(upgrade_key: String) -> bool:
	var def: Dictionary = upgrade_defs.get(upgrade_key)
	if not def:
		return false
	for prereq in def.prereqs:
		if upgrades.get(prereq, 0) <= 0:
			return false
	return true

func get_max_level(upgrade_key: String) -> int:
	var def: Dictionary = upgrade_defs.get(upgrade_key)
	return def.max_level if def else 0

func get_prereqs(upgrade_key: String) -> Array[String]:
	var result: Array[String] = []
	var def: Dictionary = upgrade_defs.get(upgrade_key)
	if not def:
		return result
	for prereq in def.prereqs:
		result.append(str(prereq))
	return result

func load_data() -> void:
	_init_defs()
	if FileAccess.file_exists(SAVE_PATH):
		var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file == null:
			return
		coins = file.get_32()
		for key in upgrades.keys():
			if file.get_position() + 4 <= file.get_length():
				upgrades[key] = file.get_32()
			else:
				upgrades[key] = 0
		if file.get_position() + 4 <= file.get_length():
			knowledge = file.get_32()
		else:
			knowledge = coins
	# Migrate old saves: if new keys missing, add them at 0
	_init_defs()

func save_data() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_32(coins)
	for key in upgrades.keys():
		file.store_32(upgrades[key])
	file.store_32(knowledge)

func grant_knowledge(amount: int = 1) -> void:
	if amount <= 0:
		return
	knowledge += amount
	coins = knowledge
	if not infinite_knowledge:
		save_data()

func buy_upgrade(upgrade_key: String) -> bool:
	var cost: int = get_upgrade_cost(upgrade_key)
	if (infinite_knowledge or knowledge >= cost) and can_buy_upgrade(upgrade_key):
		if not infinite_knowledge:
			knowledge -= cost
			coins = knowledge
		upgrades[upgrade_key] += 1
		if not infinite_knowledge:
			save_data()
		return true
	return false

# --- Synergy Bonuses ---
func get_synergy_bonuses() -> Dictionary:
	var bonuses: Dictionary = {}
	var deriv: int = upgrades.get("derivative", 0)
	var integ: int = upgrades.get("integral", 0)
	if deriv >= 10 and integ >= 10:
		bonuses["calculus_mastery"] = true
	var sym: int = upgrades.get("symmetry", 0)
	var frac: int = upgrades.get("fractal", 0)
	if sym >= 5 and frac >= 10:
		bonuses["geometry_mastery"] = true
	var vect: int = upgrades.get("vector", 0)
	var matr: int = upgrades.get("matrix", 0)
	if vect >= 5 and matr >= 5:
		bonuses["algebra_mastery"] = true
	return bonuses

# --- Stat Getters (used by Player, WeaponManager, etc.) ---
func get_max_hp_multiplier() -> float:
	return 1.0 + upgrades.get("max_hp", 0) * BalanceConfig.meta_max_hp_bonus_per_level

func get_damage_multiplier() -> float:
	return 1.0 + upgrades.get("damage", 0) * BalanceConfig.meta_damage_bonus_per_level

func get_speed_multiplier() -> float:
	var mult: float = 1.0 + upgrades.get("speed", 0) * BalanceConfig.meta_speed_bonus_per_level
	# Vector synergy: doubles Pythagoras bonus (handled in WeaponManager)
	if upgrades.get("vector", 0) > 0:
		mult += upgrades.get("vector", 0) * BalanceConfig.meta_vector_speed_bonus_per_level * 0.01
	return mult

func get_magnet_bonus() -> float:
	return upgrades.get("magnet", 0) * BalanceConfig.meta_magnet_bonus_per_level

func get_cooldown_multiplier() -> float:
	var base: float = maxf(0.5, 1.0 - upgrades.get("cooldown", 0) * BalanceConfig.meta_cooldown_reduction_per_level)
	# Derivative stacks multiplicatively
	var deriv: int = upgrades.get("derivative", 0)
	if deriv > 0:
		base *= maxf(0.5, 1.0 - deriv * BalanceConfig.meta_derivative_cooldown_per_level)
	return base

func get_xp_multiplier() -> float:
	return 1.0 + upgrades.get("integral", 0) * BalanceConfig.meta_integral_xp_per_level

func get_spawn_rate_multiplier() -> float:
	var limit_lvl: int = upgrades.get("limit", 0)
	if limit_lvl > 0:
		return maxf(0.5, 1.0 - limit_lvl * BalanceConfig.meta_limit_spawn_reduction_per_level)
	return 1.0

func get_pierce_bonus() -> int:
	var per_levels: int = maxi(1, BalanceConfig.meta_projectile_pierce_per_levels)
	return ceili(float(upgrades.get("projectile_pierce", 0)) / float(per_levels))

func get_area_radius_multiplier() -> float:
	return 1.0 + upgrades.get("area_radius", 0) * BalanceConfig.meta_area_radius_per_level

func get_math_pickup_chance_bonus() -> float:
	return upgrades.get("prime", 0) * BalanceConfig.meta_prime_pickup_chance_per_level \
		 + upgrades.get("luck", 0) * BalanceConfig.meta_luck_pickup_chance_per_level

func get_mimic_quality_bonus() -> float:
	return upgrades.get("luck", 0) * BalanceConfig.meta_luck_mimic_quality_per_level

func get_starting_level_bonus() -> int:
	return upgrades.get("starting_level", 0) * BalanceConfig.meta_starting_level_per_level

func get_boss_hp_reduction() -> float:
	return upgrades.get("fractal", 0) * BalanceConfig.meta_fractal_boss_hp_reduction_per_level