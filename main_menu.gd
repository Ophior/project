extends Control

@onready var load_button: Button = $Panel/ButtonContainer/LoadGameButton

func _ready():
	# Check if save exists - disable Load if no save
	if not FileAccess.file_exists(Inventory.SAVE_FILE):
		if load_button:
			load_button.disabled = true
			load_button.text = "No Save"

func _on_new_game_button_pressed():
	Inventory.reset_inventory()
	get_tree().change_scene_to_file("res://room1.tscn")

func _on_load_game_button_pressed():
	if FileAccess.file_exists(Inventory.SAVE_FILE):
		Inventory.load_game()
		get_tree().change_scene_to_file(Inventory.current_scene)
	else:
		# Fallback message (optional)
		print("No save file found - starting new game")
		_on_new_game_button_pressed()

func _on_exit_button_pressed():
	get_tree().quit()
