extends StaticBody3D

# Target for practice shooting
# Acts like a player for hitmarker testing

const MAX_HEALTH = 100.0
const MAX_SHIELD = 100.0

var current_health = MAX_HEALTH
var current_shield = MAX_SHIELD

func _ready():
	# Reset health/shield
	current_health = MAX_HEALTH
	current_shield = MAX_SHIELD

@rpc("any_peer", "call_local", "reliable")
func receive_damage(damage: float):
	take_damage(damage)

func take_damage(damage: float):
	var damage_to_shield = 0.0
	var damage_to_health = 0.0
	var was_killed = false

	# Apply damage to shield first
	if current_shield > 0:
		damage_to_shield = min(damage, current_shield)
		current_shield -= damage_to_shield
		damage -= damage_to_shield

	# Apply remaining damage to health
	if damage > 0:
		damage_to_health = min(damage, current_health)
		current_health -= damage_to_health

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
