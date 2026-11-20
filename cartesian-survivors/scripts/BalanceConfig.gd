extends Node

# CARTESIAN SURVIVORS — AJUSTES DE BALANCE
# Edite estes valores para equilibrar a partida. Multiplicadores: 1.0 mantém o padrão.

# Inimigos
var enemy_health_multiplier: float = 1.0
var enemy_contact_damage_multiplier: float = 1.0
var enemy_speed_multiplier: float = 1.0
var regular_health_growth_per_minute: float = 0.45
var regular_damage_growth_per_minute: float = 0.25
var miniboss_health_multiplier: float = 1.0
var boss_health_multiplier: float = 1.0
var elite_dash_speed_multiplier: float = 1.0
var math_pickup_drop_chance: float = 0.03
var common_xp_gems: int = 1
var miniboss_xp_gems: int = 4
var boss_xp_gems: int = 9

# Jogador e projétil
var player_move_speed_multiplier: float = 1.0
var player_hp_regen: float = 0.5
var projectile_speed: float = 450.0
var projectile_quantity_bonus: int = 0
var projectile_hits_base: int = 1
var projectile_hits_per_three_levels: int = 1

# Dano de armas: multiplicador global e valores-base por arma.
var weapon_damage_multiplier: float = 1.0
var pencil_damage_base: float = 20.0
var pencil_damage_per_level: float = 4.0
var compass_damage_base: float = 18.0
var compass_damage_per_level: float = 5.0
var set_square_damage_base: float = 25.0
var set_square_damage_per_level: float = 6.0
var protractor_damage_base: float = 20.0
var protractor_damage_per_level: float = 5.0
var ruler_damage_base: float = 40.0
var ruler_damage_per_level: float = 10.0
var set_square_projectiles_base: int = 1
var set_square_projectiles_per_three_levels: int = 1
var set_square_projectiles_max: int = 4

# Ritmo de geração de inimigos
var miniboss_interval: float = 180.0
var boss_interval: float = 300.0
var max_active_enemies: int = 45
var spawn_interval_start: float = 1.2
var spawn_interval_min: float = 0.35
var spawn_interval_reduction_per_minute: float = 0.12
var spawn_wave_growth_seconds: float = 40.0
var spawn_wave_max_count: int = 5
