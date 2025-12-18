extends StaticBody3D

# Target for practice shooting
# Acts like a player for hitmarker testing

const MAX_HEALTH = 100.0
const MAX_SHIELD = 100.0

var current_health = MAX_HEALTH
var current_shield = MAX_SHIELD

@onready var headshot_area = $HeadshotArea
@onready var headshot_mesh = $HeadshotArea/HeadshotMesh

func _ready():
	# Reset health/shield
	current_health = MAX_HEALTH
	current_shield = MAX_SHIELD

	# Mark headshot area for raycast detection
	if headshot_area:
		headshot_area.set_meta("is_headshot_area", true)

	# Color the headshot area red to make it visually distinct
	if headshot_mesh:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.0, 0.0, 1.0)  # Red
		headshot_mesh.set_surface_override_material(0, mat)

@rpc("any_peer", "call_local", "reliable")
func receive_damage(damage: float, armor_mult: float = 1.0, health_mult: float = 1.0):
	take_damage(damage, armor_mult, health_mult)

func take_damage(damage: float, armor_mult: float = 1.0, health_mult: float = 1.0):
	var damage_to_shield = 0.0
	var damage_to_health = 0.0
	var was_killed = false

	print("  [TARGET] Taking damage:")
	print("    Base damage: ", damage)
	print("    Armor mult: ", armor_mult, "x")
	print("    Health mult: ", health_mult, "x")
	print("    Shield before: ", current_shield)
	print("    Health before: ", current_health)

	# Apply damage to shield first (with armor multiplier)
	if current_shield > 0:
		damage_to_shield = min(damage, current_shield) * armor_mult
		current_shield -= damage_to_shield
		damage -= (damage_to_shield / armor_mult)  # Subtract the pre-multiplied amount
		print("    Shield damage dealt: ", damage_to_shield)

	# Apply remaining damage to health (with health multiplier)
	if damage > 0:
		damage_to_health = min(damage, current_health) * health_mult
		current_health -= damage_to_health
		print("    Health damage dealt: ", damage_to_health)

	print("    Shield after: ", current_shield)
	print("    Health after: ", current_health)

	# Check if "killed"
	if current_health <= 0:
		was_killed = true
		_on_target_destroyed()

	# Return damage info for hitmarker (similar to player)
	return {
		"shield_damage": damage_to_shield,
		"health_damage": damage_to_health,
		"was_killed": was_killed
	}

func _on_target_destroyed():
	# Reset after short delay
	await get_tree().create_timer(1.0).timeout
	current_health = MAX_HEALTH
	current_shield = MAX_SHIELD
	print("Target reset!")
