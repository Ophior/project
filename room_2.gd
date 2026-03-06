extends Control

@onready var message_label = $MessageLabel
@onready var job_hotspot = $JobHotspot
@onready var random_enemy_hotspot = $RandomEnemyHotspot
@onready var back_hotspot: TextureButton = $BackHotspot  # ← NEW

func _ready():
	Inventory.set_current_scene(scene_file_path)
	if message_label:
		message_label.visible = false
	
	# Hide/show job hotspot based on whether main job is defeated
	var defeated = Inventory.defeated_job
	if job_hotspot:
		job_hotspot.visible = not defeated
	
	# Back hotspot always visible (no conditions)
	if back_hotspot:
		back_hotspot.visible = true

func show_message(text: String):
	if not message_label:
		return
	message_label.text = text
	message_label.visible = true
	await get_tree().create_timer(2.0).timeout
	if is_inside_tree():
		message_label.visible = false

func _on_job_hotspot_pressed():
	Inventory.start_boss_fight()  # ← NEW: Sets boss vars
	get_tree().change_scene_to_file("res://combat.tscn")

func _on_random_enemy_hotspot_pressed():
	# This is a RANDOM fight → should NOT affect defeated_job
	Inventory.start_random_fight()
	show_message("A wild " + Inventory.random_enemy_name + " appears!")
	await get_tree().create_timer(1.2).timeout
	get_tree().change_scene_to_file("res://combat.tscn")

func _on_exit_hotspot_pressed():
	if not Inventory.defeated_job:
		show_message("The path is blocked. Deal with the obstacle first.")
		return
	# You can change this to a win screen later
	get_tree().change_scene_to_file("res://room1.tscn")

func _on_back_hotspot_pressed():  # ← NEW: Unconditional back to Room1

	# Optional: Confirmation message
	show_message("Returning to Room 1...")
	
	# Small delay for message to show
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file("res://room1.tscn")
