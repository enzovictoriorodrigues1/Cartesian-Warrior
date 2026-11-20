extends Area2D

var speed: float = BalanceConfig.projectile_speed
var damage: float = 20.0
var damage_multiplier: Callable
var remaining_hits: int = 1
var hit_targets: Dictionary = {}
var direction: Vector2 = Vector2.RIGHT
var trajectory_points: PackedVector2Array = PackedVector2Array()
var _trajectory_index: int = 1
var _trajectory_target: Vector2 = Vector2.ZERO
var _following_trajectory: bool = false
var art: WeaponArt

func _ready() -> void:
    art = WeaponArt.new()
    art.configure(&"pencil", Vector2(32, 12))
    art.rotation = direction.angle()
    add_child(art)
    body_entered.connect(_on_body_entered)
    area_entered.connect(_on_area_entered)
    if trajectory_points.size() >= 2:
        _following_trajectory = true
        _trajectory_target = global_position + trajectory_points[1] - trajectory_points[0]

func _physics_process(delta: float) -> void:
    if not _following_trajectory:
        position += direction * speed * delta
        return
    var remaining: float = speed * delta
    while remaining > 0.0 and _following_trajectory:
        var to_target: Vector2 = _trajectory_target - global_position
        var distance: float = to_target.length()
        if distance > 0.001:
            art.rotation = to_target.angle()
        if distance <= remaining or distance <= 0.001:
            global_position = _trajectory_target
            remaining -= distance
            _trajectory_index += 1
            if _trajectory_index >= trajectory_points.size():
                _following_trajectory = false
                queue_free()
            else:
                _trajectory_target = global_position + trajectory_points[_trajectory_index] - trajectory_points[_trajectory_index - 1]
        else:
            global_position += to_target / distance * remaining
            remaining = 0.0

func _on_body_entered(body: Node2D) -> void:
    _hit_enemy(body)

func _on_area_entered(area: Area2D) -> void:
    _hit_enemy(area)

func _hit_enemy(target: Node2D) -> void:
    var id: int = target.get_instance_id()
    if remaining_hits <= 0 or hit_targets.has(id) or not target.is_in_group("enemies") or not target.has_method("take_damage"):
        return
    hit_targets[id] = true
    remaining_hits -= 1
    var multiplier: float = float(damage_multiplier.call()) if damage_multiplier.is_valid() else 1.0
    WeaponArt.spawn_impact(get_parent(), global_position, Color("#ffcb59"), 18.0)
    target.take_damage(damage * multiplier)
    if remaining_hits == 0:
        queue_free()

func _on_screen_exited() -> void:
    queue_free()
