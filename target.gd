extends StaticBody3D

# Target for practice shooting
# Acts like a player for hitmarker testing

const MAX_HEALTH = 100.0
const MAX_SHIELD = 100.0

var current_health = MAX_HEALTH
var current_shield = MAX_SHIELD
var is_dead = false  # Track if target is already destroyed

# Nameplate
var nameplate_scene = preload("res://nameplate.tscn")
var nameplate: Sprite3D = null

@onready var headshot_area = $HeadshotArea
@onready var headshot_mesh = $HeadshotArea/HeadshotMesh

func _ready():
	# Add to targets group for grenade damage
	add_to_group("targets")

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

	# Create nameplate
	_create_nameplate()

@rpc("any_peer", "call_local", "reliable")
func receive_damage(damage: float, armor_mult: float = 1.0, health_mult: float = 1.0, attacker_id: int = -1):
	take_damage(damage, armor_mult, health_mult, attacker_id)

func take_damage(damage: float, armor_mult: float = 1.0, health_mult: float = 1.0, attacker_id: int = -1):
	# Don't take damage if already dead
	if is_dead:
		print("  [TARGET] Already dead, ignoring damage")
		return {
			"shield_damage": 0.0,
			"health_damage": 0.0,
			"was_killed": false
		}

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

	# Update nameplate
	update_nameplate()

	# Check if "killed"
	if current_health <= 0:
		was_killed = true
		_on_target_destroyed(attacker_id)

	# Return damage info for hitmarker (similar to player)
	return {
		"shield_damage": damage_to_shield,
		"health_damage": damage_to_health,
		"was_killed": was_killed
	}

func _on_target_destroyed(attacker_id: int = -1):
	is_dead = true  # Mark as dead to prevent multiple kills
	print("Target destroyed!")

	# Register kill in kill feed
	if attacker_id != -1:
		var attacker_name = "Player"

		# Get player name from the player instance
		var players = get_tree().get_nodes_in_group("players")
		for player in players:
			if player.get_multiplayer_authority() == attacker_id:
				if player.has_method("_get_player_name"):
					attacker_name = player._get_player_name(attacker_id)
				break

		# Register kill (weapon name will be "Grenade" or whatever killed it)
		KillFeedManager.register_kill(attacker_name, "Grenade", "Target", attacker_id, -1)

	# Reset after short delay
	await get_tree().create_timer(1.0).timeout
	current_health = MAX_HEALTH
	current_shield = MAX_SHIELD
	is_dead = false  # Mark as alive again

	# Update nameplate
	if nameplate:
		nameplate.update_bars(current_health, current_shield)

	print("Target reset!")

##############################################################################
# NAMEPLATE
##############################################################################

func _create_nameplate():
	"""Create and setup the nameplate"""
	nameplate = nameplate_scene.instantiate()
	add_child(nameplate)

	# Position above target (adjust Y offset as needed)
	nameplate.position = Vector3(0, 0.75, 0)

	# Setup nameplate data
	nameplate.setup("Target", MAX_HEALTH, MAX_SHIELD)
	nameplate.update_bars(current_health, current_shield)

	# Initially hidden (will show when player looks at it)
	nameplate.hide_nameplate()

func update_nameplate():
	"""Update nameplate with current health/shield"""
	if nameplate:
		nameplate.update_bars(current_health, current_shield)
