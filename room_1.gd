extends Control

@onready var message_label = $MessageLabel
@onready var key_hotspot = $KeyHotspot
@onready var shop_hotspot = $ShopHotspot

func _ready():
	Inventory.set_current_scene(scene_file_path)
	if message_label:
		message_label.visible = false
	
	# Hide key hotspot if player already has the key
	if Inventory.has_item("key") and key_hotspot:
		key_hotspot.visible = false

func _on_key_hotspot_pressed():
	if not Inventory.has_item("key"):
		Inventory.add_item("key")
		key_hotspot.visible = false
		show_message("You picked up the key!")

func _on_door_hotspot_pressed():
	if not Inventory.has_item("key"):
		show_message("The door is locked. You need a key.")
		return
	get_tree().change_scene_to_file("res://room2.tscn")

func _on_shop_hotspot_pressed():
	# Go to the separate shop scene
	get_tree().change_scene_to_file("res://shop.tscn")

func show_message(text: String):
	if not message_label:
		return
	message_label.text = text
	message_label.visible = true
	await get_tree().create_timer(2.0).timeout
	if is_inside_tree():
		message_label.visible = false
