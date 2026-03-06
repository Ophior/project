extends Control

# =============================================
# Combat rules (MULTI VICTORY):
# 1. Destroy Head (70% miss) → INSTANT VICTORY
# 2. Destroy Torso (10% miss) → INSTANT VICTORY
# 3. OR Destroy all Limbs (15% miss each) + Torso
# =============================================

var enemy_hp: int = 200  # NON-HEAD HP only (torso + limbs)
var enemy_name: String = "Job"
var last_potion_turn: int = 0
var is_player_turn: bool = true
var body_part_hps: Dictionary = {}
var current_attack_type: String = ""
var targeting_popup: CanvasLayer = null
var part_list: Array[String] = ["Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg"]

# Loaded per-enemy from EnemyData
var miss_chances: Dictionary = {}  # e.g., {"Head": 0.7, "Torso": 0.1, "default_limb": 0.15}
var player_damage_ranges: Dictionary = {}  # e.g., {"physical": [15,25], "fire": [30,45]}
var critical_parts: Array = []  # Changed to untyped Array to avoid type mismatch

@onready var player_hp_bar: ProgressBar = $PlayerHP
@onready var player_hp_bar_label: Label = $PlayerHP/ValueLabel
@onready var player_mana_bar: ProgressBar = $PlayerMana
@onready var player_mana_bar_label: Label = $PlayerMana/ValueLabel
@onready var enemy_hp_bar: ProgressBar = $EnemyHP
@onready var enemy_hp_bar_label: Label = $EnemyHP/ValueLabel
@onready var enemy_name_label: Label = $EnemyName
@onready var player_name_label: Label = $PlayerHPName
@onready var enemy_body: Node2D = $EnemyBody
@onready var combat_log: RichTextLabel = $CombatLog
@onready var attack_btn: Button = $AttackBtn
@onready var fireball_btn: Button = $FireballBtn
@onready var heal_btn: Button = $HealBtn
@onready var potion_btn: Button = $PotionBtn
@onready var flee_btn: Button = $FleeBtn

func _ready() -> void:
	Inventory.set_current_scene(scene_file_path)
	
	if Inventory.defeated_job and not Inventory.is_random_fight:
		get_tree().change_scene_to_file("res://room2.tscn")
		return
	
	var enemy_data: Dictionary
	if Inventory.is_random_fight:
		enemy_data = EnemyData.pick_random_enemy()
		enemy_name = Inventory.random_enemy_name if Inventory.random_enemy_name else enemy_data["name"]
	else:
		enemy_data = EnemyData.get_boss_data()
		enemy_name = enemy_data["name"]
	
	# Load per-enemy logic data
	miss_chances = enemy_data.get("miss_chances", {"Head": 0.7, "Torso": 0.1, "default_limb": 0.15})
	player_damage_ranges = enemy_data.get("player_damage_ranges", {"physical": [15, 25], "fire": [30, 45]})
	critical_parts = enemy_data.get("critical_parts", ["Head", "Torso"])  # Removed cast
	
	var base_hp = enemy_data["base_hp"]
	var proportions = EnemyData.get_body_part_proportions()
	var total_non_head = 0
	for part in proportions:
		var max_hp: int = round(base_hp * proportions[part])
		body_part_hps[part] = {"hp": max_hp, "max_hp": max_hp}
		if part != "Head":
			total_non_head += max_hp
	enemy_hp = total_non_head
	
	var tex_path = Inventory.get_enemy_texture_path(enemy_name)
	var enemy_tex = null
	if ResourceLoader.exists(tex_path) and tex_path != "":
		enemy_tex = load(tex_path)
	
	var part_visuals: Dictionary = {
		"Head": {"scale": Vector2(0.35, 0.35), "position": Vector2(0, -140)},
		"Torso": {"scale": Vector2(0.7, 1.0), "position": Vector2(0, -40)},
		"Right Arm": {"scale": Vector2(0.25, 0.4), "position": Vector2(80, -70)},
		"Left Arm": {"scale": Vector2(0.25, 0.4), "position": Vector2(-80, -70)},
		"Right Leg": {"scale": Vector2(0.25, 0.5), "position": Vector2(60, 90)},
		"Left Leg": {"scale": Vector2(0.25, 0.5), "position": Vector2(-60, 90)}
	}
	
	for part in part_visuals:
		var sprite_name = get_sprite_name(part)
		var sprite = enemy_body.get_node_or_null(sprite_name)
		if sprite and enemy_tex:
			sprite.texture = enemy_tex
			sprite.scale = part_visuals[part]["scale"]
			sprite.position = part_visuals[part]["position"]
	
	if enemy_name_label: enemy_name_label.text = enemy_name
	if player_name_label: player_name_label.text = "You"
	
	player_hp_bar.max_value = Inventory.max_player_hp
	player_mana_bar.max_value = Inventory.max_mana
	Inventory.mana = Inventory.max_mana
	enemy_hp_bar.max_value = enemy_hp
	
	update_hp_bars()
	update_mana_bars()
	
	if combat_log:
		combat_log.bbcode_enabled = true
		combat_log.text = "[center][color=yellow][b]A wild " + enemy_name + " appears![/b][/color][/center]\n[color=cyan]Your turn.[/color]"
		combat_log.visible = true
		force_scroll_to_bottom()
	
	update_player_buttons()

func normalize_part_name(clean_name: String) -> String:
	match clean_name:
		"RightArm": return "Right Arm"
		"LeftArm": return "Left Arm"
		"RightLeg": return "Right Leg"
		"LeftLeg": return "Left Leg"
		_: return clean_name

func get_sprite_name(part: String) -> String:
	match part:
		"Right Arm": return "RightArmSprite"
		"Left Arm": return "LeftArmSprite"
		"Right Leg": return "RightLegSprite"
		"Left Leg": return "LeftLegSprite"
		_: return part + "Sprite"

func force_scroll_to_bottom():
	if combat_log and combat_log.get_v_scroll_bar():
		await get_tree().process_frame
		combat_log.get_v_scroll_bar().value = combat_log.get_v_scroll_bar().max_value

func append_to_log(message: String):
	if combat_log:
		combat_log.text += message
		force_scroll_to_bottom()

func update_player_buttons():
	attack_btn.disabled = not is_player_turn
	fireball_btn.disabled = not is_player_turn or Inventory.mana < 15
	heal_btn.disabled = not is_player_turn or Inventory.mana < 20
	
	var now: int = Time.get_ticks_msec() / 1000
	potion_btn.disabled = not is_player_turn or Inventory.potions <= 0 or Inventory.player_hp >= Inventory.max_player_hp or (now - last_potion_turn < 3)
	
	flee_btn.disabled = not is_player_turn

func disable_buttons():
	attack_btn.disabled = true
	fireball_btn.disabled = true
	heal_btn.disabled = true
	potion_btn.disabled = true
	flee_btn.disabled = true

func update_hp_bars():
	player_hp_bar.value = Inventory.player_hp
	enemy_hp_bar.value = enemy_hp
	player_hp_bar_label.text = str(Inventory.player_hp) + "/" + str(Inventory.max_player_hp)
	enemy_hp_bar_label.text = str(enemy_hp)
	
	var hp_ratio = float(Inventory.player_hp) / Inventory.max_player_hp
	if hp_ratio <= 0.25: player_hp_bar_label.modulate = Color(1, 0.3, 0.3)
	elif hp_ratio <= 0.5: player_hp_bar_label.modulate = Color(1, 0.8, 0.3)
	else: player_hp_bar_label.modulate = Color(1, 1, 1)

func update_mana_bars():
	player_mana_bar.value = Inventory.mana
	if player_mana_bar_label:
		player_mana_bar_label.text = str(Inventory.mana) + "/" + str(Inventory.max_mana)
		var mana_ratio = float(Inventory.mana) / Inventory.max_mana
		if mana_ratio <= 0.25: player_mana_bar_label.modulate = Color(0.4, 0.4, 1.0)
		elif mana_ratio <= 0.5: player_mana_bar_label.modulate = Color(0.7, 0.7, 1.0)
		else: player_mana_bar_label.modulate = Color(1, 1, 1)

func show_targeting(atk_type: String):
	current_attack_type = atk_type
	targeting_popup = preload("res://TargetingPopup.tscn").instantiate()
	get_tree().root.add_child(targeting_popup)
	targeting_popup.layer = 128
	
	targeting_popup.part_selected.connect(_on_part_selected)
	targeting_popup.cancelled.connect(_on_targeting_cancelled)
	
	var disabled_clean = []
	if body_part_hps["Head"]["hp"] <= 0: disabled_clean.append("Head")
	if body_part_hps["Torso"]["hp"] <= 0: disabled_clean.append("Torso")
	if body_part_hps["Right Arm"]["hp"] <= 0: disabled_clean.append("RightArm")
	if body_part_hps["Left Arm"]["hp"] <= 0: disabled_clean.append("LeftArm")
	if body_part_hps["Right Leg"]["hp"] <= 0: disabled_clean.append("RightLeg")
	if body_part_hps["Left Leg"]["hp"] <= 0: disabled_clean.append("LeftLeg")
	
	for clean_name in disabled_clean:
		var btn = targeting_popup.get_node_or_null("Panel/" + clean_name + "Button")
		if btn:
			btn.disabled = true
			btn.modulate = Color(0.4, 0.4, 0.4, 1)

func _on_targeting_cancelled() -> void:
	is_player_turn = true
	call_deferred("update_player_buttons")

func _on_part_selected(part_clean: String):
	var dict_key = normalize_part_name(part_clean)
	perform_player_attack(dict_key)
	call_deferred("update_player_buttons")

func perform_player_attack(part: String):
	await get_tree().create_timer(0.2).timeout
	
	if current_attack_type == "physical":
		append_to_log("\n[color=red][b]You attack " + part + "![/b][/color]")
	else:
		Inventory.mana -= 15
		update_mana_bars()
		append_to_log("\n[color=orange][b]Fireball hits " + part + "![/b][/color]")
	
	# Miss chance (loaded per-enemy)
	var miss_chance: float = miss_chances.get(part, miss_chances.get("default_limb", 0.0))
	await get_tree().create_timer(0.3).timeout
	if randf() < miss_chance:
		append_to_log("\n[color=gray][b]You missed the " + part + "...[/b][/color]")
		await get_tree().create_timer(0.6).timeout
		enemy_turn()
		call_deferred("update_player_buttons")
		return
	else:
		append_to_log("\n[color=#ffaa00][b]" + part.to_upper() + " HIT![/b][/color]")
	
	# Damage (loaded per-enemy)
	var damage_range = player_damage_ranges.get(current_attack_type, [15, 25])
	var damage: int = randi_range(damage_range[0], damage_range[1]) + Inventory.attack_bonus
	var remaining: int = body_part_hps[part]["hp"]
	var dealt: int = min(damage, remaining)
	body_part_hps[part]["hp"] = max(0, body_part_hps[part]["hp"] - dealt)
	
	if part != "Head":
		enemy_hp -= dealt
	
	update_hp_bars()
	append_to_log(" [color=yellow]" + str(dealt) + "[/color] damage!")
	
	if body_part_hps[part]["hp"] <= 0:
		destroy_part_visual(part)
		append_to_log("\n[color=purple][b]" + part + " destroyed![/b][/color]")
		if part in critical_parts:
			append_to_log("\n[color=lime][b]CRITICAL PART DESTROYED! INSTANT VICTORY![/b][/color]")
			enemy_hp = 0
			update_hp_bars()
			check_win()
			return
	
	if enemy_hp <= 0:
		check_win()
		return
	
	await get_tree().create_timer(0.5).timeout
	enemy_turn()
	call_deferred("update_player_buttons")

func _notification(what):
	if what == NOTIFICATION_PREDELETE:
		if targeting_popup and targeting_popup.is_inside_tree():
			targeting_popup.queue_free()
		update_player_buttons()

func destroy_part_visual(part: String):
	var sprite_name = get_sprite_name(part)
	var sprite = enemy_body.get_node_or_null(sprite_name)
	if sprite:
		sprite.visible = false
		spawn_blood_effect(sprite.position)

func spawn_blood_effect(local_pos: Vector2):
	var blood = ColorRect.new()
	blood.color = Color(0.9, 0.2, 0.2, 1.0)
	blood.size = Vector2(25 + randi() % 15, 25 + randi() % 15)
	blood.position = local_pos + Vector2(-15, -15) + Vector2(randi() % 20 - 10, randi() % 20 - 10)
	enemy_body.add_child(blood)
	var tween = create_tween()
	tween.tween_property(blood, "scale", Vector2(2.0, 2.0), 0.4)
	tween.parallel().tween_property(blood, "modulate:a", 0.0, 0.6)
	tween.tween_callback(blood.queue_free)

func enemy_turn():
	append_to_log("\n[color=orange][b]" + enemy_name + " attacks![/b][/color]")
	await get_tree().create_timer(0.5).timeout
	
	var attacks_by_part = EnemyData.get_attacks_by_part()
	var available: Array[Dictionary] = []
	for part in attacks_by_part:
		if body_part_hps[part]["hp"] > 0:
			for atk in attacks_by_part[part]:
				available.append({"part": part, "atk": atk})
	
	var attack_info: Dictionary
	var attack_display: String
	if available.is_empty():
		attack_info = {"atk": EnemyData.get_weak_fallback_attack()}
		attack_display = "flails desperately"
	else:
		var chosen = available[randi() % available.size()]
		attack_info = chosen
		attack_display = attack_info["part"] + " " + attack_info["atk"]["name"]
	
	append_to_log("\n[color=yellow][b]" + enemy_name + "'s " + attack_display + "![/b][/color]")
	await get_tree().create_timer(0.8).timeout
	
	if randf() < 0.3:
		append_to_log("\n[color=purple][b]Miss![/b][/color]")
	else:
		var dmg_min = attack_info["atk"]["min_dmg"]
		var dmg_max = attack_info["atk"]["max_dmg"]
		var damage: int = randi_range(dmg_min, dmg_max)
		damage = max(1, damage - Inventory.defense)
		append_to_log("\n[color=red][b]Hits for [color=yellow]" + str(damage) + "[/color] damage![/b][/color]")
		Inventory.player_hp -= damage
		if Inventory.player_hp < 0: Inventory.player_hp = 0
		update_hp_bars()
		check_lose()
	
	Inventory.mana = min(Inventory.max_mana, Inventory.mana + 12)
	update_mana_bars()
	
	await get_tree().create_timer(1.2).timeout
	is_player_turn = true
	update_player_buttons()

func _on_attack_btn_pressed():
	if not is_player_turn: return
	disable_buttons()
	is_player_turn = false
	show_targeting("physical")

func _on_fireball_btn_pressed():
	if not is_player_turn: return
	if Inventory.mana < 15:
		update_player_buttons()
		return
	disable_buttons()
	is_player_turn = false
	show_targeting("fire")

func _on_heal_btn_pressed():
	if not is_player_turn: return
	if Inventory.mana < 20:
		update_player_buttons()
		return
	disable_buttons()
	is_player_turn = false
	Inventory.mana -= 20
	var heal_amount: int = randi_range(20, 35)
	Inventory.player_hp += heal_amount
	if Inventory.player_hp > Inventory.max_player_hp:
		Inventory.player_hp = Inventory.max_player_hp
	update_mana_bars()
	append_to_log("\n[color=green][b]Heal spell restores [color=yellow]" + str(heal_amount) + "[/color] HP![/b][/color]")
	update_hp_bars()
	await get_tree().create_timer(0.8).timeout
	enemy_turn()

func _on_potion_btn_pressed():
	if not is_player_turn: return
	var now: int = Time.get_ticks_msec() / 1000
	if Inventory.potions <= 0 or Inventory.player_hp >= Inventory.max_player_hp or (now - last_potion_turn < 3):
		update_player_buttons()
		return
	disable_buttons()
	is_player_turn = false
	last_potion_turn = now
	Inventory.potions -= 1
	Inventory.player_hp += 25
	if Inventory.player_hp > Inventory.max_player_hp:
		Inventory.player_hp = Inventory.max_player_hp
	append_to_log("\n[color=green][b]Potion used! +25 HP[/b][/color]")
	update_hp_bars()
	await get_tree().create_timer(0.8).timeout
	enemy_turn()

func _on_flee_btn_pressed():
	get_tree().change_scene_to_file("res://room2.tscn")

func check_win():
	if enemy_hp <= 0:
		append_to_log("\n\n[color=lime][b][font_size=32]VICTORY![/font_size][/b][/color]")
		var xp_gain = 30 if Inventory.is_random_fight else 50
		append_to_log("\n[color=cyan][b]+ " + str(xp_gain) + " XP[/b][/color]")
		Inventory.gain_xp(xp_gain)
		
		if Inventory.is_random_fight:
			var gold_gained = randi_range(15, 35)
			Inventory.add_gold(gold_gained)
			append_to_log("\n[color=#ffd700][b]+ " + str(gold_gained) + " Gold![/b][/color]")
		else:
			Inventory.defeated_job = true
		
		await get_tree().create_timer(2.0).timeout
		get_tree().change_scene_to_file("res://room2.tscn")

func check_lose():
	if Inventory.player_hp <= 0:
		append_to_log("\n\n[color=red][b][font_size=32]DEFEATED...[/font_size][/b][/color]")
		Inventory.player_hp = Inventory.max_player_hp
		Inventory.mana = Inventory.max_mana
		await get_tree().create_timer(2.0).timeout
		get_tree().change_scene_to_file("res://main_menu.tscn")
