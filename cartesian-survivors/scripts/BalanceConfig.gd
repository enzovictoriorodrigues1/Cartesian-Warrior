extends Node

# CARTESIAN SURVIVORS — AJUSTES DE BALANCE
# Edite estes valores para equilibrar a partida. Multiplicadores: 1.0 mantém o padrão.

# Inimigos
# Reforço geral: inimigos mais resistentes, rápidos e perigosos.
var enemy_health_multiplier: float = 1.15
var enemy_contact_damage_multiplier: float = 1.06
var enemy_speed_multiplier: float = 1.06
var regular_health_growth_per_minute: float = 1.23
var regular_damage_growth_per_minute: float = 0.68
var miniboss_health_multiplier: float = 1.23
var boss_health_multiplier: float = 1.28
var elite_dash_speed_multiplier: float = 1.10
var math_pickup_drop_chance: float = 0.06
var common_xp_gems: int = 1
var miniboss_xp_gems: int = 4
var quarter_boss_xp_gems: int = 8  # Quarter bosses (stat checks) give more XP
var boss_xp_gems: int = 9

# Jogador e projétil
var player_move_speed_multiplier: float = 1.0
var player_hp_regen: float = 0.5
var world_half_size: Vector2 = Vector2(3500.0, 2500.0)
var projectile_speed: float = 560.0
var projectile_quantity_bonus: int = 0
var projectile_hits_base: int = 1
var projectile_hits_per_three_levels: int = 1

# Dano de armas: multiplicador global e valores-base por arma.
var weapon_damage_multiplier: float = 1.0
var pencil_damage_base: float = 20.0
var pencil_damage_per_level: float = 5.0
var compass_damage_base: float = 18.0
var compass_damage_per_level: float = 5.0
var set_square_damage_base: float = 30.0
var set_square_damage_per_level: float = 8.0
var protractor_damage_base: float = 20.0
var protractor_damage_per_level: float = 6.0
var ruler_damage_base: float = 40.0
var ruler_damage_per_level: float = 12.0
var set_square_projectiles_max: int = 5

# Ritmo de geração de inimigos
var miniboss_interval_min: float = 30.0  # minibosses frequentes (não liberam setor)
var miniboss_interval_max: float = 45.0
var miniboss_interval: float = 37.5  # média; mantido por compatibilidade
var boss_interval: float = 900.0  # 15 minutos (fim da partida)
var mimic_chest_chance: float = 0.2  # 1 em 5 baús é mimic
var math_error_hp_cost: float = 15.0  # vida gasta no 1º erro em desafios matemáticos
var math_error_hp_step: float = 10.0  # aumento de custo em vida a cada novo erro
var max_active_enemies: int = 51
var spawn_interval_start: float = 1.15
var spawn_interval_min: float = 0.30
var spawn_interval_reduction_per_minute: float = 0.12
var spawn_wave_growth_seconds: float = 32.0
var spawn_wave_max_count: int = 6

# Meta Upgrades (Skill Tree)
# Escalonamento reduzido: cada nível rende menos que antes.
var meta_max_hp_bonus_per_level: float = 0.05
var meta_damage_bonus_per_level: float = 0.05
var meta_speed_bonus_per_level: float = 0.025
var meta_magnet_bonus_per_level: float = 14.0
var meta_cooldown_reduction_per_level: float = 0.03

# New Skill Tree Upgrades
var meta_derivative_cooldown_per_level: float = 0.02
var meta_integral_xp_per_level: float = 0.025
var meta_limit_spawn_reduction_per_level: float = 0.03
var meta_vector_speed_bonus_per_level: float = 0.6
var meta_matrix_projectile_per_levels: int = 4
var meta_fractal_boss_hp_reduction_per_level: float = 0.02
var meta_prime_pickup_chance_per_level: float = 0.001
var meta_projectile_pierce_per_levels: int = 3
var meta_area_radius_per_level: float = 0.03
var meta_luck_pickup_chance_per_level: float = 0.001
var meta_luck_mimic_quality_per_level: float = 0.006
var meta_starting_level_per_level: int = 1
