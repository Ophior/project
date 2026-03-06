# Inventory.gd (FULL)
extends Node
signal inventory_changed
var items: Dictionary = {}
var defeated_job: bool = false
var player_hp: int = 200
var max_player_hp: int = 200
var mana: int = 50
var max_mana: int = 50
var potions: int = 1
var xp: int = 0
var level: int = 1
var attack_bonus: int = 0
var defense: int = 0
var gold: int = 0
var current_scene: String = "res://room1.tscn"

var random_enemy_hp: int = 60
var random_enemy_damage: int = 20
var random_enemy_name: String = "Monster"
var is_random_fight: bool = false

const SAVE_FILE = "user://save.json"

func set_current_scene(path: String):
	current_scene = path

func has_item(item_name: String) -> bool:
	return items.has(item_name) and items[item_name] > 0

func add_item(item_name: String, quantity: int = 1):
	items[item_name] = items.get(item_name, 0) + quantity
	if items[item_name] <= 0:
		items.erase(item_name)
	inventory_changed.emit()

func remove_item(item_name: String, quantity: int = 1):
	if has_item(item_name):
		add_item(item_name, -quantity)

func get_item_count(item_name: String) -> int:
	return items.get(item_name, 0)

func spend_gold(cost: int) -> bool:
	if gold < cost:
		return false
	gold -= cost
	inventory_changed.emit()
	return true

func use_potion() -> bool:
	if potions <= 0:
		return false
	potions -= 1
	player_hp += 25
	if player_hp > max_player_hp:
		player_hp = max_player_hp
	inventory_changed.emit()
	return true

func add_gold(amount: int):
	gold += amount
	inventory_changed.emit()

func gain_xp(amount: int):
	xp += amount
	var new_level = int(xp / 100.0) + 1
	if new_level > level:
		var levels_gained = new_level - level
		level = new_level
		max_player_hp += 10 * levels_gained
		player_hp = max_player_hp
		attack_bonus += 5 * levels_gained
		defense += 3 * levels_gained
		max_mana += 15 * levels_gained
		mana = max_mana
		inventory_changed.emit()

func start_random_fight():
	is_random_fight = true
	var enemy = EnemyData.pick_random_enemy()
	random_enemy_name   = enemy["name"]
	random_enemy_hp     = enemy["base_hp"]      
	random_enemy_damage = enemy["base_damage"]  

func start_boss_fight():
	is_random_fight = false
	var boss = EnemyData.get_boss_data()
	random_enemy_name   = boss["name"]
	random_enemy_hp     = boss["base_hp"]       
	random_enemy_damage = boss["base_damage"]   

func get_enemy_texture_path(enemy_name: String) -> String:
	# Simplified: Always check EnemyData
	for e in EnemyData.get_all_enemies():
		if e.name == enemy_name:
			return e.texture
	return ""

func reset_inventory():
	items.clear()
	defeated_job = false
	player_hp = max_player_hp
	mana = max_mana
	potions = 1
	xp = 0
	level = 1
	attack_bonus = 0
	defense = 0
	gold = 0
	is_random_fight = false
	inventory_changed.emit()

func save_game():
	var save_data = {
		"items": items,
		"defeated_job": defeated_job,
		"player_hp": player_hp,
		"mana": mana,
		"max_mana": max_mana,
		"potions": potions,
		"xp": xp,
		"level": level,
		"attack_bonus": attack_bonus,
		"defense": defense,
		"gold": gold,
		"current_scene": current_scene
	}
	var file = FileAccess.open(SAVE_FILE, FileAccess.WRITE)
	file.store_string(JSON.stringify(save_data, "  ", false))
	file.close()
	print("Game saved!")

func load_game():
	if not FileAccess.file_exists(SAVE_FILE):
		reset_inventory()
		return
	var file = FileAccess.open(SAVE_FILE, FileAccess.READ)
	var json_string = file.get_as_text()
	file.close()
	var json = JSON.new()
	var parse_result = json.parse(json_string)
	if parse_result == OK:
		var data = json.data
		items = data.get("items", {})
		defeated_job = data.get("defeated_job", false)
		player_hp = data.get("player_hp", 100)
		mana = data.get("mana", 50)
		max_mana = data.get("max_mana", 50)
		potions = data.get("potions", 1)
		xp = data.get("xp", 0)
		level = data.get("level", 1)
		attack_bonus = data.get("attack_bonus", 0)
		defense = data.get("defense", 0)
		gold = data.get("gold", 0)
		current_scene = data.get("current_scene", "res://room1.tscn")
		inventory_changed.emit()
		print("Game loaded!")
