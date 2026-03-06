extends Node


@export var goblin: Dictionary = {
	"name": "Goblin", "base_hp": 50, "base_damage": 10, "Headtexture": "res://enemies/goblin.png",
	"miss_chances": {"Head": 0.7, "Torso": 0.1, "default_limb": 0.15},
	"player_damage_ranges": {"physical": [15, 25], "fire": [30, 45]},
	"critical_parts": ["Head", "Torso"]
}

@export var wolf: Dictionary = {
	"name": "Wolf", "base_hp": 45, "base_damage": 12, "texture": "res://enemies/wolf.png",
	"miss_chances": {"Head": 0.7, "Torso": 0.1, "default_limb": 0.15},
	"player_damage_ranges": {"physical": [15, 25], "fire": [30, 45]},
	"critical_parts": ["Head", "Torso"]
}

@export var skeleton: Dictionary = {
	"name": "Skeleton", "base_hp": 40, "base_damage": 15, "texture": "res://enemies/skeleton.png",
	"miss_chances": {"Head": 0.7, "Torso": 0.1, "default_limb": 0.15},
	"player_damage_ranges": {"physical": [15, 25], "fire": [30, 45]},
	"critical_parts": ["Head", "Torso"]
}


@export var job: Dictionary = {
	"name": "Job", "base_hp": 500, "base_damage": 100, "texture": "res://enemies/job.png",
	"miss_chances": {"Head": 0.7, "Torso": 0.1, "default_limb": 0.15},
	"player_damage_ranges": {"physical": [10, 20], "fire": [70, 80]},
	"critical_parts": ["Head", "Torso"]
}

# ────────────────────────────────────────────────────────────────
# Body part proportions (sum should be ≈1.0) - shared, but could be per-enemy if needed
# ────────────────────────────────────────────────────────────────
const BODY_PART_PROPORTIONS: Dictionary = {
	"Head": 0.15,
	"Torso": 0.50,
	"Right Arm": 0.10,
	"Left Arm": 0.10,
	"Right Leg": 0.075,
	"Left Leg": 0.075
}

# ────────────────────────────────────────────────────────────────
# Attacks per body part (min/max damage — scaled later if needed) - shared, but could be per-enemy
# ────────────────────────────────────────────────────────────────
const ATTACKS_BY_PART: Dictionary = {
	"Head": [
		{"name": "Bite", "min_dmg": 12, "max_dmg": 22},
		{"name": "Headbutt", "min_dmg": 20, "max_dmg": 30}
	],
	"Torso": [
		{"name": "Tackle", "min_dmg": 25, "max_dmg": 40}
	],
	"Right Arm": [
		{"name": "Punch", "min_dmg": 15, "max_dmg": 25},
		{"name": "Claw", "min_dmg": 20, "max_dmg": 35}
	],
	"Left Arm": [
		{"name": "Punch", "min_dmg": 10, "max_dmg": 20},
		{"name": "Claw", "min_dmg": 18, "max_dmg": 28}
	],
	"Right Leg": [
		{"name": "Kick", "min_dmg": 15, "max_dmg": 25}
	],
	"Left Leg": [
		{"name": "Kick", "min_dmg": 18, "max_dmg": 28}
	]
}

# Fallback when no body parts can attack - shared
const WEAK_FALLBACK_ATTACK = {
	"name": "Desperate Flail",
	"min_dmg": 5,
	"max_dmg": 10
}

func get_random_enemies() -> Array[Dictionary]:
	return [goblin, wolf, skeleton,]

func get_all_enemies() -> Array[Dictionary]:
	return [goblin, wolf, skeleton, job,]

func pick_random_enemy() -> Dictionary:
	var enemies = get_random_enemies()
	return enemies[randi() % enemies.size()]

func get_boss_data() -> Dictionary:
	return job

func get_enemy_by_name(enemy_name: String) -> Dictionary:
	for e in get_all_enemies():
		if e["name"] == enemy_name:
			return e
	return {}

func get_body_part_proportions() -> Dictionary:
	return BODY_PART_PROPORTIONS.duplicate(true)

func get_attacks_by_part() -> Dictionary:
	return ATTACKS_BY_PART.duplicate(true)

func get_weak_fallback_attack() -> Dictionary:
	return WEAK_FALLBACK_ATTACK.duplicate(true)
