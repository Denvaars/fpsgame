extends Node3D

const WEAPON_NAME = "Knife"
const DAMAGE = 75.0
const ATTACK_RATE = 0.5
const MELEE_RANGE = 2.0

const HOLD_POSITION = Vector3(0.2, -0.3, -0.4)
const ATTACK_POSITION = Vector3(0.1, -0.15, -0.2)
const ATTACK_SPEED = 25.0

# Movement animations
const SPRINT_POSITION = Vector3(0.2, -0.2, -0.3)
const SPRINT_ROTATION = Vector3(-5, 50, 25)
const TAC_SPRINT_POSITION = Vector3(0.4, -0.1, -0.3)
const TAC_SPRINT_ROTATION = Vector3(80, 10, 5)
const CROUCH_POSITION = Vector3(0.25, -0.15, -0.35)
const CROUCH_ROTATION = Vector3(-5, 5, 25)
const ANIM_TRANSITION_SPEED = 12.0

@onready var camera = get_parent()
@onready var raycast = $RayCast3D
@onready var weapon_name_label = camera.get_node("UI/WeaponHUD/WeaponName")
@onready var ammo_count_label = camera.get_node("UI/WeaponHUD/AmmoCount")

var can_attack = true
var time_since_attack = 0.0
var is_attacking = false

func _ready():
	raycast.target_position = Vector3(0, 0, -MELEE_RANGE)
	raycast.enabled = true
	position = HOLD_POSITION
	visible = false

func _process(delta):
	if not visible:
		return

	# Check if player inventory is open
	var player_node = camera.get_parent()
	if player_node and player_node.get("inventory_open") and player_node.inventory_open:
		return

	time_since_attack += delta

	# Handle attack
	if Input.is_action_just_pressed("shoot") and can_attack:
		attack()

	# Get player movement state for animations
	var target_pos = HOLD_POSITION
	var target_rot = Vector3.ZERO

	if is_attacking:
		# Attack animation takes priority
		target_pos = ATTACK_POSITION
		target_rot = Vector3.ZERO
	elif player_node:
		# Check player movement states (priority: tac sprint > sprint > crouch > hold)
		if player_node.get("is_tactical_sprinting") and player_node.is_tactical_sprinting:
			target_pos = TAC_SPRINT_POSITION
			target_rot = TAC_SPRINT_ROTATION
		elif player_node.get("is_sprinting") and player_node.is_sprinting:
			target_pos = SPRINT_POSITION
			target_rot = SPRINT_ROTATION
		elif (player_node.get("is_crouching") and player_node.is_crouching) or (player_node.get("is_prone") and player_node.is_prone):
			target_pos = CROUCH_POSITION
			target_rot = CROUCH_ROTATION

	# Smooth transitions
	var anim_speed = ATTACK_SPEED if is_attacking else ANIM_TRANSITION_SPEED
	position = position.lerp(target_pos, anim_speed * delta)
	rotation_degrees = rotation_degrees.lerp(target_rot, ANIM_TRANSITION_SPEED * delta)

	# Update HUD
	if ammo_count_label:
		ammo_count_label.text = "MELEE"

	if weapon_name_label:
		weapon_name_label.text = WEAPON_NAME

func attack():
	if time_since_attack < ATTACK_RATE:
		return

	time_since_attack = 0.0
	is_attacking = true

	# Quick slash animation
	await get_tree().create_timer(0.1).timeout

	# Raycast for hit detection
	raycast.force_raycast_update()
	if raycast.is_colliding():
		var hit_point = raycast.get_collision_point()
		var collider = raycast.get_collider()

		# Apply damage through player's hit validation system
		var player_node = camera.get_parent()
		if player_node and player_node.has_method("request_hit_validation"):
			# Check if this is a headshot
			var is_headshot = false
			if collider.has_meta("is_headshot_area"):
				is_headshot = true
				# Get the actual entity (parent of headshot area)
				collider = collider.get_parent()

			# Get the target path for RPC
			var target_path = collider.get_path()

			# Get shooter ID
			var shooter_id = multiplayer.get_unique_id()

			# Call hit validation on server with melee damage
			player_node.request_hit_validation.rpc_id(1, target_path, DAMAGE, shooter_id, 1.0, 1.0, is_headshot, WEAPON_NAME)

			print("Melee Hit: ", collider.name, " Damage: ", DAMAGE, " Headshot: ", is_headshot)

	# Return to hold position
	await get_tree().create_timer(0.15).timeout
	is_attacking = false
