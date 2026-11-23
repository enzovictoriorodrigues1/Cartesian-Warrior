extends Node2D

func _ready() -> void:
	var player := CharacterBody2D.new()
	player.add_to_group("player")
	add_child(player)
	var manager := WeaponManager.new()
	manager.player = player
	player.add_child(manager)
	if not manager.has_method("can_offer_pi_constant"):
		_fail("WeaponManager must expose Pi offer eligibility")
		return
	if manager.can_offer_pi_constant():
		_fail("Pi must not be offered before acquiring Compass or Protractor")
		return

	manager.add_weapon("compass")
	if not manager.can_offer_pi_constant():
		_fail("Pi must become available after acquiring Compass")
		return
	var compass_before := _compass_radius(manager)
	manager.add_passive("pi_constant")
	var compass_after := _compass_radius(manager)
	if not is_equal_approx(compass_after - compass_before, WeaponManager.PI_RADIUS_PER_LEVEL):
		_fail("Pi must expand the Compass radius by one level")
		return

	manager.add_weapon("protractor")
	manager._fire_protractor()
	var protractor: Area2D = manager.protractor_hits.back()
	var orbit_before := float(protractor.get_meta("orbit_radius"))
	manager.add_passive("pi_constant")
	var orbit_after := float(protractor.get_meta("orbit_radius"))
	if not is_equal_approx(orbit_after - orbit_before, WeaponManager.PI_RADIUS_PER_LEVEL):
		_fail("Pi must expand the Protractor orbit by one level")
		return
	print("PASS: Pi constant radius upgrades")
	get_tree().quit(0)

func _compass_radius(manager: WeaponManager) -> float:
	var collision := manager.compass_hit.get_children().filter(func(child): return child is CollisionShape2D).front() as CollisionShape2D
	return (collision.shape as CircleShape2D).radius

func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)
