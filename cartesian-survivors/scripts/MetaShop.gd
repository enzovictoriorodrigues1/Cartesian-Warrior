class_name MetaShop extends Node

const SAVE_PATH = "user://cartesian_meta.save"

var coins: int = 0
var knowledge: int = 0
var upgrades = {
	"max_hp": 0,
	"damage": 0,
	"speed": 0,
	"magnet": 0,
	"cooldown": 0
}
const MAX_UPGRADE_LEVEL := 10

func get_upgrade_cost(upgrade_key: String) -> int:
	return (int(upgrades.get(upgrade_key, MAX_UPGRADE_LEVEL)) + 1) * 5

func can_buy_upgrade(upgrade_key: String) -> bool:
	return upgrades.has(upgrade_key) and upgrades[upgrade_key] < MAX_UPGRADE_LEVEL and knowledge >= get_upgrade_cost(upgrade_key)

func load_data() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
		coins = file.get_32()
		knowledge = coins
		for key in upgrades.keys():
			if file.get_position() + 4 <= file.get_length():
				upgrades[key] = file.get_32()
			else:
				upgrades[key] = 0
		if file.get_position() + 4 <= file.get_length():
			knowledge = file.get_32()

func save_data() -> void:
	coins = knowledge
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_32(coins)
	for key in upgrades.keys():
		file.store_32(upgrades[key])
	file.store_32(knowledge)

func grant_knowledge(amount: int = 1) -> void:
	if amount <= 0:
		return
	knowledge += amount
	coins = knowledge
	save_data()

func buy_upgrade(upgrade_key: String, cost: int) -> bool:
	if coins >= cost and upgrades.has(upgrade_key) and upgrades[upgrade_key] < MAX_UPGRADE_LEVEL:
		coins -= cost
		knowledge = coins
		upgrades[upgrade_key] += 1
		save_data()
		return true
	return false