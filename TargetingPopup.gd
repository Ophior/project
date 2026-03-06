extends CanvasLayer

signal part_selected(part_name: String)
signal cancelled                      # ← NEW: signal for cancel/back/outside click

@onready var panel: Panel = $Panel
@onready var back_button: Button = $Panel/BackButton

func _ready() -> void:
	connect_buttons()
	if back_button:
		back_button.pressed.connect(_on_back_pressed)
		back_button.focus_mode = Control.FOCUS_ALL

func connect_buttons() -> void:
	var buttons = [
		$Panel/HeadButton,
		$Panel/TorsoButton,
		$Panel/RightArmButton,
		$Panel/LeftArmButton,
		$Panel/RightLegButton,
		$Panel/LeftLegButton
	]
	
	for button in buttons:
		if button:
			# Clean up any old connections (defensive)
			for conn in button.pressed.get_connections():
				button.pressed.disconnect(conn.callable)
			
			var part_name = button.name.replace("Button", "")
			button.pressed.connect(func():
				emit_signal("part_selected", part_name)
				await get_tree().create_timer(0.2).timeout
				queue_free()
			)

func _on_back_pressed() -> void:
	emit_signal("cancelled")
	queue_free()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if panel and not panel.get_global_rect().has_point(event.global_position):
			emit_signal("cancelled")
			queue_free()

func _exit_tree() -> void:
	# Safety: release any lingering focus
	if get_viewport().gui_get_focus_owner():
		get_viewport().gui_release_focus()
