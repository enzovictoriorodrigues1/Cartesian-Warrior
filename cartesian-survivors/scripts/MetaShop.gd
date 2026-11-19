class_name MetaShop extends Node

const SAVE_PATH = "user://cartesian_meta.save"

var coins: int = 0
var upgrades = {
	"max_hp": 0,
	"damage": 0,
	"speed": 0,
	"magnet": 0,
	"cooldown": 0
}

func load_data() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
		coins = file.get_32()
		for key in upgrades.keys():
			upgrades[key] = file.get_32()

func save_data() -> void:
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_32(coins)
	for key in upgrades.keys():
		file.store_32(upgrades[key])

func buy_upgrade(upgrade_key: String, cost: int) -> bool:
	if coins >= cost and upgrades.has(upgrade_key):
		coins -= cost
		upgrades[upgrade_key] += 1
		save_data()
		return true
	return false
