extends Control
@onready var gold_label: Label = $Panel/GoldLabel
@onready var buy_potion_button: Button = $Panel/BuyPotionButton
@onready var back_button: Button = $Panel/BackButton

func _ready():
	if not gold_label or not buy_potion_button or not back_button:
		print("ERROR: Missing UI nodes in shop.tscn! Check node names/paths.")
		return
	update_ui()
	# No need to connect pressed signals – already connected in editor
	Inventory.inventory_changed.connect(update_ui)
	update_ui()

func update_ui():
	if gold_label:
		gold_label.text = "Gold: " + str(Inventory.gold)
	if buy_potion_button:
		var can_buy = Inventory.gold >= 25
		buy_potion_button.disabled = not can_buy
		buy_potion_button.text = "Buy Potion - 25 Gold" + (" (not enough)" if not can_buy else "")

func _on_buy_potion_pressed():
	if Inventory.spend_gold(25):
		Inventory.potions += 1
		Inventory.inventory_changed.emit() # This triggers update_ui()

func _on_back_pressed():
	get_tree().change_scene_to_file("res://room1.tscn")
