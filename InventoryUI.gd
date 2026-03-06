# FULL InventoryUI.gd - Paste this entire file
extends CanvasLayer

@onready var inventory_label: RichTextLabel = $Panel/InventoryLabel
@onready var player_hp_bar: ProgressBar = $Panel/PlayerHPBar
@onready var player_hp_bar_label: Label = $Panel/PlayerHPBar/ValueLabel
@onready var xp_bar: ProgressBar = $Panel/XPBar
@onready var xp_bar_label: Label = $Panel/XPBar/ValueLabel
@onready var save_button: Button = $Panel/SaveButton
@onready var load_button: Button = $Panel/LoadButton
@onready var reset_button: Button = $Panel/ResetButton
@onready var grid: GridContainer = $Panel/ScrollContainer/GridContainer
@onready var potion_button: Button = $Panel/PotionButton

var inventory_open: bool = false

const SCENES_WHERE_INVENTORY_IS_DISABLED = [
	"res://main_menu.tscn",
	"res://combat.tscn",
	"res://shop.tscn",
]

func _ready():
	Inventory.inventory_changed.connect(self._on_change)
	self.hide_inventory()
	potion_button.pressed.connect(self._on_potion_button_pressed)

func _input(event):
	if event.is_action_pressed("toggle_inventory"):
		var current_scene = get_tree().current_scene
		if current_scene == null:
			return
		
		var path = current_scene.scene_file_path
		if path in SCENES_WHERE_INVENTORY_IS_DISABLED:
			return
		
		if inventory_open:
			hide_inventory()
		else:
			show_inventory()

func show_inventory():
	var in_combat = get_tree().current_scene and get_tree().current_scene.scene_file_path == "res://combat.tscn"
	
	var text: String = "[center][font_size=20][color=W][b]INVENTORY[/b][/color][/font_size][/center]\n\n"
	text += "[font_size=20][color=#88ff88][b]Stats[/b][/color][/font_size]\n"
	
	var base_xp = (Inventory.level - 1) * 100
	var xp_progress = Inventory.xp - base_xp
	
	# ← NEW: Added Gold display (gold color)
	text += " [color=white]Level " + str(Inventory.level) + "[/color]\n"
	text += " [color=white]HP: " + str(Inventory.player_hp) + " / " + str(Inventory.max_player_hp) + "[/color]\n"
	text += " [color=#ffd700][b]Gold: " + str(Inventory.gold) + "[/b][/color]\n"  # ← NEW
	
	if in_combat:
		text += "\n[center][font_size=16][color=#ff4444][b]In combat — save/load disabled[/b][/color][/font_size][/center]"
	
	inventory_label.text = text
	
	# Update bars + labels
	player_hp_bar.max_value = Inventory.max_player_hp
	player_hp_bar.value = Inventory.player_hp
	player_hp_bar_label.text = str(Inventory.player_hp) + "/" + str(Inventory.max_player_hp)
	
	xp_bar.max_value = 100
	xp_bar.value = xp_progress
	xp_bar_label.text = str(xp_progress) + "/100"
	
	# Color-code player HP label
	var hp_ratio = float(Inventory.player_hp) / Inventory.max_player_hp
	if hp_ratio <= 0.25:
		player_hp_bar_label.modulate = Color(1, 0.3, 0.3)  # Red
	elif hp_ratio <= 0.5:
		player_hp_bar_label.modulate = Color(1, 0.8, 0.3)  # Orange
	else:
		player_hp_bar_label.modulate = Color(1, 1, 1)      # White
	xp_bar_label.modulate = Color(1, 1, 1)
	
	for child in grid.get_children():
		child.queue_free()
	
	if not Inventory.items.is_empty():
		for item_name in Inventory.items.keys():
			var quantity = Inventory.items[item_name]
			self.add_slot(item_name, quantity, in_combat)
	
	if Inventory.defeated_job:
		self.add_slot("defeated_job", 1, in_combat)
	
	if Inventory.items.is_empty() and not Inventory.defeated_job:
		var empty = Label.new()
		empty.text = "No items yet..."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.modulate = Color(0.7, 0.7, 0.7)
		grid.add_child(empty)
	
	# Potion button logic
	if in_combat or Inventory.potions <= 0:
		potion_button.disabled = true
		potion_button.text = "No Potion" if Inventory.potions <= 0 else "Combat"
	else:
		potion_button.disabled = false
		potion_button.text = "Use Potion (" + str(Inventory.potions) + ")"
	
	if in_combat:
		save_button.disabled = true
		load_button.disabled = true
		reset_button.disabled = true
		save_button.text = "Combat"
	else:
		save_button.disabled = false
		load_button.disabled = false
		reset_button.disabled = false
		save_button.text = "Save"
	
	$Panel.visible = true
	$Panel.modulate.a = 0.0
	$ModalBlocker.visible = true
	$ModalBlocker.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property($Panel, "modulate:a", 1.0, 0.3).set_ease(Tween.EASE_OUT)
	inventory_open = true

func add_slot(item_name: String, quantity: int, _in_combat: bool):
	var slot = Button.new()
	slot.flat = true
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.tooltip_text = item_name.capitalize()
	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	slot.add_child(hbox)
	var icon = ColorRect.new()
	icon.custom_minimum_size = Vector2(64, 64)
	icon.color = get_item_color(item_name)
	hbox.add_child(icon)
	var count_label = Label.new()
	count_label.text = str(quantity) if quantity > 1 else ""
	count_label.add_theme_font_size_override("font_size", 18)
	count_label.modulate = Color(1, 0.95, 0.7)
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	hbox.add_child(count_label)
	grid.add_child(slot)

func get_item_color(item_name: String) -> Color:
	match item_name:
		"key": return Color(1.0, 0.84, 0.0)
		"defeated_job": return Color(1.0, 1.0, 1.0)
		_: return Color(0.65, 0.65, 0.65)

func _on_potion_button_pressed():
	if Inventory.use_potion():
		self.show_inventory()
		inventory_label.text += "\n\n[color=#00ff88][b]Potion used! +25 HP[/b][/color]"
	else:
		inventory_label.text += "\n\n[color=#ff8888]No potions left![/color]"

func hide_inventory():
	var tween = create_tween()
	tween.tween_property($Panel, "modulate:a", 0.0, 0.3)
	tween.tween_property($ModalBlocker, "modulate:a", 0.0, 0.3) 
	tween.tween_callback(func():
		$Panel.visible = false
		$ModalBlocker.visible = false                         
	)
	inventory_open = false

func _on_change():
	if inventory_open:
		self.show_inventory()

func _on_save_button_pressed():
	if get_tree().current_scene.scene_file_path == "res://combat.tscn": return
	Inventory.save_game()
	inventory_label.text += "\n\n[center][color=#88ff88][b]Game Saved![/b][/color][/center]"
	await get_tree().create_timer(1.5).timeout
	self.show_inventory()

func _on_load_button_pressed():
	if get_tree().current_scene.scene_file_path == "res://combat.tscn": return
	Inventory.load_game()
	await get_tree().create_timer(0.5).timeout
	get_tree().change_scene_to_file(Inventory.current_scene)

func _on_reset_button_pressed():
	if get_tree().current_scene.scene_file_path == "res://combat.tscn": return
	Inventory.reset_inventory()
	get_tree().change_scene_to_file("res://room1.tscn")
