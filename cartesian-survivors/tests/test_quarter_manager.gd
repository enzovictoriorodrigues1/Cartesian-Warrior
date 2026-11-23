extends SceneTree

const QUARTER_MANAGER_SCRIPT = preload("res://scripts/QuarterManager.gd")

var failures: Array[String] = []

func _init() -> void:
	var interface_probe := QUARTER_MANAGER_SCRIPT.new()
	for method in ["reset_run", "can_spawn_boss", "mark_equation_solved", "mark_boss_spawned", "register_boss_defeat", "constrain_position"]:
		_check(interface_probe.has_method(method), "Missing required interface: %s" % method)
	_check(interface_probe.has_signal("game_completed"), "Missing required signal: game_completed")
	interface_probe.free()
	if not failures.is_empty():
		_finish()
		return
	_test_station_releases_boss_before_boss_unlocks_quarter()
	_test_miniboss_progress_does_not_unlock_quarter()
	_test_locked_axis_crossings_are_rejected()
	_test_reset_clears_run_progress()
	_test_victory_emits_once_after_fourth_boss()
	_finish()

func _finish() -> void:
	if failures.is_empty():
		print("PASS: quarter progression and boundaries")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _manager() -> Node:
	var manager := QUARTER_MANAGER_SCRIPT.new()
	manager.reset_run()
	return manager

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _test_station_releases_boss_before_boss_unlocks_quarter() -> void:
	var manager := _manager()
	_check(not manager.can_spawn_boss(), "Boss must remain gated before the equation is solved")
	manager.mark_equation_solved(0)
	_check(manager.can_spawn_boss(), "Solving the current equation must release its boss")
	_check(manager.unlocked_quarters == 1, "Solving an equation must not unlock a quadrant")
	manager.mark_boss_spawned()
	_check(not manager.can_spawn_boss(), "Only one boss may be active for the current quadrant")
	manager.register_boss_defeat()
	_check(manager.unlocked_quarters == 2, "Defeating the released boss must unlock the next quadrant")
	manager.free()

func _test_miniboss_progress_does_not_unlock_quarter() -> void:
	var manager := _manager()
	manager.add_miniboss_kill()
	_check(manager.unlocked_quarters == 1, "Miniboss rewards must not unlock quadrants")
	manager.free()

func _test_locked_axis_crossings_are_rejected() -> void:
	var manager := _manager()
	var start := Vector2(20.0, -20.0)
	_check(manager.constrain_position(start, Vector2(-5.0, -20.0)) == Vector2(20.0, -20.0), "Crossing left into locked Q2 must be rejected")
	_check(manager.constrain_position(start, Vector2(20.0, 5.0)) == Vector2(20.0, -20.0), "Crossing down into locked Q4 must be rejected")
	_check(manager.constrain_position(start, Vector2(-5.0, 5.0)) == start, "Diagonal collision recovery into locked space must be rejected")
	_check(manager.constrain_position(start, Vector2(35.0, -35.0)) == Vector2(35.0, -35.0), "Movement inside an unlocked quadrant must remain unchanged")
	manager.free()

func _test_reset_clears_run_progress() -> void:
	var manager := _manager()
	manager.mark_equation_solved(0)
	manager.mark_boss_spawned()
	manager.register_boss_defeat()
	manager.mark_equation_solved(1)
	manager.reset_run()
	_check(manager.unlocked_quarters == 1, "A new run must start with only Q1 unlocked")
	_check(not manager.can_spawn_boss(), "A new run must require solving Q1's equation again")
	manager.free()

func _test_victory_emits_once_after_fourth_boss() -> void:
	var manager := _manager()
	var completion_events := [0]
	manager.game_completed.connect(func(): completion_events[0] += 1)
	for index in range(4):
		manager.mark_equation_solved(index)
		manager.mark_boss_spawned()
		manager.register_boss_defeat()
		_check(completion_events[0] == (1 if index == 3 else 0), "Victory must emit only after boss four")
	manager.register_boss_defeat()
	_check(completion_events[0] == 1, "Victory must emit only once per run")
	manager.free()
