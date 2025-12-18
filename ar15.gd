##############################################################################
# Weapon Script - AR-15
##############################################################################

extends Node3D

#region WEAPON STATS
const WEAPON_NAME = "AR-15"
const DAMAGE = 17.0
const FIRE_RATE = 0.08  # Faster than AK
const MAX_AMMO = 30
const RELOAD_TIME = 1.8
const SHOOT_RANGE = 1000.0
const FIRE_MODE = "FULL_AUTO"  # "FULL_AUTO" or "SEMI_AUTO"
#endregion

#region ADS CONSTANTS
const ADS_FOV = 60.0  # Field of view when aiming
const HIP_POSITION = Vector3(0.3, -0.2, -0.4)  # Default weapon position
const ADS_POSITION = Vector3(0, -0.15, -0.3)  # Position when aiming
const ADS_TRANSITION_SPEED = 15.0  # How fast to transition to/from ADS
#endregion

#region MOVEMENT ANIMATION CONSTANTS
const SPRINT_POSITION = Vector3(0.2, -0.2, -0.3)  # Left and down
const SPRINT_ROTATION = Vector3(-5, 50, 25)  # Tilt

const TAC_SPRINT_POSITION = Vector3(0.4, -0.1, -0.3)  # Up and right
const TAC_SPRINT_ROTATION = Vector3(80, 10, 5)  # Point up like COD

const CROUCH_POSITION = Vector3(0.25, -0.15, -0.35)  # Slight adjust
const CROUCH_ROTATION = Vector3(-5, 5, 25)  # Tilt left like Apex

const ANIM_TRANSITION_SPEED = 12.0  # Speed of weapon position/rotation transitions
#endregion

#region VISUAL RECOIL CONSTANTS
# Visual gun kick when shooting (separate from camera recoil)
const RECOIL_KICK_AMOUNT = Vector3(0.02, 0.01, 0.08)  # X (up), Y (side), Z (back)
const RECOIL_KICK_ROTATION = Vector3(-3.0, 0.0, 0.0)  # Slight upward rotation
const RECOIL_KICK_SPEED = 25.0  # How fast the gun kicks back
const RECOIL_RETURN_SPEED = 12.0  # How fast the gun returns to position

# Strafe tilt animation
const STRAFE_TILT_ANGLE = 3.0  # Degrees to tilt when strafing
const STRAFE_TILT_SPEED = 8.0  # How fast the tilt animates
#endregion

#region RECOIL CONSTANTS
# Smooth camera recoil system - AR-15: low recoil, very controllable
const RECOIL_VERTICAL = 0.05  # Less upward kick than AK
const RECOIL_HORIZONTAL_MIN = -0.02  # Less horizontal variation
const RECOIL_HORIZONTAL_MAX = 0.02
const RECOIL_SMOOTHING = 22.0  # Slightly snappier
const RECOIL_RECOVERY_SPEED = 4.0  # Faster recovery
const RECOVERY_DELAY = 0.2  # Delay before recovery starts after last shot
#endregion

#region SPREAD CONSTANTS
# Bullet spread system (cone of fire)
const MOVE_SPREAD_STRENGTH = 0.01  # How much movement affects spread
const DURATION_SPREAD_STRENGTH = 0.003  # Spread added per shot
const MAX_SPREAD = 0.15  # Maximum spread angle in radians
const SPREAD_RECOVERY_RATE = 0.3  # How fast spread recovers per second
#endregion


#region NODE REFERENCES
@onready var camera = get_parent()
@onready var raycast = $RayCast3D
@onready var muzzle_flash = $MuzzleFlash
var weapon_name_label = null
var ammo_count_label = null
#endregion

#region STATE VARIABLES
# Ammo and shooting state
var current_ammo = MAX_AMMO
var can_shoot = true
var time_since_shot = 0.0
var is_reloading = false
var reload_timer = 0.0
var is_aiming = false

# Recoil smoothing (no recovery, just smooth application)
var recoil_target_x = 0.0  # Target vertical recoil
var recoil_target_y = 0.0  # Target horizontal recoil
var recoil_current_x = 0.0  # Current smoothed vertical recoil
var recoil_current_y = 0.0  # Current smoothed horizontal recoil

# Recoil recovery system
var is_currently_shooting = false  # Track if we're in a shooting session
var shooting_start_camera_x = 0.0  # Camera X rotation when shooting started
var total_recoil_applied = 0.0  # Total upward recoil applied during shooting
var recovery_amount = 0.0  # Amount to recover after shooting
var is_recovering = false  # Currently in recovery phase
var recovery_current = 0.0  # Current recovery progress
var recovery_target = 0.0  # Target recovery amount
var time_since_last_shot = 0.0  # Time since last shot for recovery trigger

# Spread tracking
var current_spread = 0.0  # Accumulated spread from shooting
#endregion

##############################################################################
# INITIALIZATION
##############################################################################

func _ready():
	# Setup raycast for bullet detection
	raycast.target_position = Vector3(0, 0, -SHOOT_RANGE)
	raycast.enabled = true

	# Set initial position
	position = HIP_POSITION

	# Hide muzzle flash
	if muzzle_flash:
		muzzle_flash.visible = false

	# Get UI references if they exist
	if camera.has_node("UI/WeaponHUD/WeaponName"):
		weapon_name_label = camera.get_node("UI/WeaponHUD/WeaponName")
	if camera.has_node("UI/WeaponHUD/AmmoCount"):
		ammo_count_label = camera.get_node("UI/WeaponHUD/AmmoCount")


	# Start hidden (player will show active weapon)
	visible = false

##############################################################################
# MAIN UPDATE LOOP
##############################################################################

func _process(delta):
	# Don't process if weapon is not visible
	if not visible:
		return

	# Don't process if player has inventory open
	var player_node = camera.get_parent()
	if player_node and player_node.get("inventory_open") and player_node.inventory_open:
		return

	# Update timers
	time_since_shot += delta

	# Update systems
	_update_reload(delta)
	_update_aiming()
	_update_weapon_position(delta)
	_update_weapon_fov(delta)
	_handle_shooting()
	_update_recoil_smoothing(delta)
	_update_spread(delta)
	_update_hud()

##############################################################################
# RELOAD SYSTEM
##############################################################################

func _update_reload(delta):
	"""Handle reload timer and input"""
	# Process reload timer
	if is_reloading:
		reload_timer += delta
		if reload_timer >= RELOAD_TIME:
			# Reload complete
			current_ammo = MAX_AMMO
			is_reloading = false
			reload_timer = 0.0

	# Handle reload input
	if Input.is_action_just_pressed("reload") and not is_reloading and current_ammo < MAX_AMMO:
		is_reloading = true
		reload_timer = 0.0

##############################################################################
# ADS & WEAPON POSITIONING
##############################################################################

func _update_aiming():
	"""Update ADS state based on input and player state"""
	var player_node = camera.get_parent()

	# Can't aim while sprinting
	var is_player_sprinting = false
	var can_use_weapons = true
	if player_node and player_node.has_method("can_use_weapons"):
		can_use_weapons = player_node.can_use_weapons()
	if player_node:
		is_player_sprinting = (
			(player_node.get("is_sprinting") and player_node.is_sprinting) or
			(player_node.get("is_tactical_sprinting") and player_node.is_tactical_sprinting)
		)

	# Update aiming state
	is_aiming = Input.is_action_pressed("aim") and not is_reloading and not is_player_sprinting

func _update_weapon_position(delta):
	"""
	Update weapon position and rotation based on player movement state
	Priority: tactical sprint > sprint > crouch > ADS > hip
	"""
	var target_pos = HIP_POSITION
	var target_rot = Vector3.ZERO

	var player_node = camera.get_parent()
	if player_node:
		# Check player movement states in priority order
		if player_node.get("is_tactical_sprinting") and player_node.is_tactical_sprinting:
			target_pos = TAC_SPRINT_POSITION
			target_rot = TAC_SPRINT_ROTATION
		elif player_node.get("is_sprinting") and player_node.is_sprinting:
			target_pos = SPRINT_POSITION
			target_rot = SPRINT_ROTATION
		elif (player_node.get("is_crouching") and player_node.is_crouching) or \
			 (player_node.get("is_prone") and player_node.is_prone):
			target_pos = CROUCH_POSITION
			target_rot = CROUCH_ROTATION
		elif is_aiming:
			target_pos = ADS_POSITION
			target_rot = Vector3.ZERO
	elif is_aiming:
		target_pos = ADS_POSITION
		target_rot = Vector3.ZERO

	# Smoothly interpolate to target position and rotation
	position = position.lerp(target_pos, ANIM_TRANSITION_SPEED * delta)
	rotation_degrees = rotation_degrees.lerp(target_rot, ANIM_TRANSITION_SPEED * delta)

func _update_weapon_fov(delta):
	"""Update camera FOV when aiming down sights"""
	if not camera is Camera3D:
		return

	var target_fov = ADS_FOV if is_aiming else null

	if target_fov != null:
		var player = camera.get_parent()
		if player and player.has_method("get_base_fov"):
			var base_fov = player.get_base_fov()
			camera.fov = lerp(camera.fov, target_fov if is_aiming else base_fov, ADS_TRANSITION_SPEED * delta)

##############################################################################
# SHOOTING SYSTEM
##############################################################################

func _handle_shooting():
	"""Handle shoot input and trigger shooting"""
	var player_node = camera.get_parent()

	# Can't shoot while sprinting
	var is_player_sprinting = false
	if player_node:
		is_player_sprinting = (
			(player_node.get("is_sprinting") and player_node.is_sprinting) or
			(player_node.get("is_tactical_sprinting") and player_node.is_tactical_sprinting)
		)

	# Can't shoot if player's tactical ability prevents it (e.g., Phase)
	var can_use_weapons = true
	if player_node and player_node.has_method("can_use_weapons"):
		can_use_weapons = player_node.can_use_weapons()

	# Check if we should shoot based on fire mode
	var shoot_input = false
	if FIRE_MODE == "SEMI_AUTO":
		shoot_input = Input.is_action_just_pressed("shoot")
	else:  # FULL_AUTO
		shoot_input = Input.is_action_pressed("shoot")

	var wants_to_shoot = (
		shoot_input and
		can_shoot and
		not is_reloading and
		not is_player_sprinting and
		can_use_weapons
	)

	if wants_to_shoot:
		shoot()

func shoot():
	"""Fire a bullet with spread and recoil"""
	# Check ammo
	if current_ammo <= 0:
		return

	# Check fire rate
	if time_since_shot < FIRE_RATE:
		return

	# Fire bullet
	time_since_shot = 0.0
	time_since_last_shot = 0.0  # Reset recovery timer
	current_ammo -= 1

	# Apply recoil (local only)
	_apply_recoil()

	# Show muzzle flash locally
	_show_muzzle_flash()

	# Perform raycast with spread (local only - server will validate)
	_fire_bullet()

	# Accumulate spread from continuous shooting
	current_spread = min(current_spread + DURATION_SPREAD_STRENGTH, MAX_SPREAD)

func _apply_recoil():
	"""Add recoil to target (will be smoothly applied over frames)"""
	# LESS recoil when hipfiring, MORE when aiming
	var recoil_multiplier = 1.0 if is_aiming else 0.5

	# Calculate recoil values
	var kick_vertical = RECOIL_VERTICAL * recoil_multiplier
	var kick_horizontal = randf_range(RECOIL_HORIZONTAL_MIN, RECOIL_HORIZONTAL_MAX) * recoil_multiplier

	# Track total recoil for recovery system
	total_recoil_applied += kick_vertical

	# Add to recoil target (will be smoothly applied in _update_recoil_smoothing)
	recoil_target_x += kick_vertical
	recoil_target_y += kick_horizontal

func _show_muzzle_flash():
	"""Display muzzle flash briefly"""
	if muzzle_flash:
		muzzle_flash.visible = true
		# Hide after short delay
		await get_tree().create_timer(0.05).timeout
		if muzzle_flash:
			muzzle_flash.visible = false

func _fire_bullet():
	"""Fire a raycast bullet with spread calculation"""
	# No spread when aiming down sights
	var total_spread = 0.0

	if not is_aiming:
		# Calculate total spread (shooting spread + movement spread)
		total_spread = current_spread

		# Add movement-based spread
		var player_node = camera.get_parent()
		if player_node:
			var horizontal_velocity = Vector3(player_node.velocity.x, 0, player_node.velocity.z).length()
			total_spread += horizontal_velocity * MOVE_SPREAD_STRENGTH

		# Cap at maximum spread
		total_spread = min(total_spread, MAX_SPREAD)

	# Apply random spread offset
	var spread_x = randf_range(-total_spread, total_spread)
	var spread_y = randf_range(-total_spread, total_spread)

	# Calculate ray direction from camera with spread
	var space_state = get_world_3d().direct_space_state
	var camera_pos = camera.global_position
	var camera_forward = -camera.global_transform.basis.z
	var camera_right = camera.global_transform.basis.x
	var camera_up = camera.global_transform.basis.y

	# Apply spread offset to shooting direction
	var spread_direction = (camera_forward + camera_right * spread_x + camera_up * spread_y).normalized()
	var ray_end = camera_pos + spread_direction * SHOOT_RANGE

	# Perform raycast
	var query = PhysicsRayQueryParameters3D.create(camera_pos, ray_end)
	var result = space_state.intersect_ray(query)

	# Handle hit
	if result:
		_handle_bullet_impact(result)

func _handle_bullet_impact(result: Dictionary):
	"""Handle bullet hitting something"""
	var hit_point = result.position
	var hit_normal = result.normal
	var collider = result.collider

	# Check if we hit a player
	if collider.has_method("take_damage"):
		# Make sure we didn't hit ourselves
		var player_parent = camera.get_parent()
		if collider != player_parent:
			# SERVER-SIDE HIT VALIDATION
			# Send hit request to server for validation
			if player_parent and player_parent.has_method("request_hit_validation"):
				# Get target's path for server validation
				var target_path = collider.get_path()
				var shooter_id = multiplayer.get_unique_id()

				# Request server to validate and apply damage
				# Server will send back hitmarker type
				player_parent.request_hit_validation.rpc_id(1, target_path, DAMAGE, shooter_id)

			print("Hit registered: ", collider.name, " for ", DAMAGE, " damage")
		else:
			print("Prevented self-damage")
	else:
		# Hit a surface - create bullet hole
		print("Hit: ", collider.name, " at ", hit_point)

		# Create bullet hole decal
		_create_bullet_hole(hit_point, hit_normal)

func _create_bullet_hole(hit_point: Vector3, hit_normal: Vector3):
	"""Create a bullet hole decal at impact point"""
	var bullet_hole = MeshInstance3D.new()
	var sphere_mesh = SphereMesh.new()
	sphere_mesh.radius = 0.05  # 5cm radius
	sphere_mesh.height = 0.1
	bullet_hole.mesh = sphere_mesh

	# Add to scene root
	get_tree().root.add_child(bullet_hole)

	# Position at hit point, slightly offset along normal to prevent z-fighting
	bullet_hole.global_position = hit_point + hit_normal * 0.01

##############################################################################
# RECOIL SMOOTHING & RECOVERY
##############################################################################

func _update_recoil_smoothing(delta):
	"""
	Smoothly apply recoil to camera over multiple frames
	Also handles the new recovery system based on player compensation
	"""
	var player_node = camera.get_parent()

	# Update time since last shot
	time_since_last_shot += delta

	# Detect if we're actively shooting (time-based instead of input-based)
	var is_shooting = time_since_last_shot < RECOVERY_DELAY

	# Detect shooting session start
	if is_shooting and not is_currently_shooting:
		_start_shooting_session()

	# Detect shooting session end (after delay from last shot)
	if not is_shooting and is_currently_shooting:
		_end_shooting_session()

	# Apply recoil smoothing
	var prev_x = recoil_current_x
	var prev_y = recoil_current_y

	recoil_current_x = lerp(recoil_current_x, recoil_target_x, RECOIL_SMOOTHING * delta)
	recoil_current_y = lerp(recoil_current_y, recoil_target_y, RECOIL_SMOOTHING * delta)

	var delta_x = recoil_current_x - prev_x
	var delta_y = recoil_current_y - prev_y

	camera.rotation.x += delta_x
	if player_node:
		player_node.rotation.y += delta_y

	# Apply recovery if needed
	if is_recovering:
		_apply_recovery(delta)

func _start_shooting_session():
	"""Initialize tracking when player starts shooting"""
	is_currently_shooting = true
	is_recovering = false

	# Store starting camera position
	shooting_start_camera_x = camera.rotation.x

	# Reset recoil tracking
	total_recoil_applied = 0.0
	recovery_current = 0.0
	recovery_target = 0.0

func _end_shooting_session():
	"""Calculate recovery when player stops shooting"""
	is_currently_shooting = false

	# Calculate expected camera position if no player compensation
	var expected_camera_x = shooting_start_camera_x + total_recoil_applied

	# Get actual current camera position
	var actual_camera_x = camera.rotation.x

	# Calculate how much player compensated (pulled down)
	# If actual is LESS than expected, player pulled down
	var player_compensation = expected_camera_x - actual_camera_x

	# Calculate recovery needed (only recover what player didn't compensate)
	var recovery_needed = total_recoil_applied - player_compensation

	# Reset horizontal recoil (no horizontal recovery, let it stay where player moved it)
	recoil_target_y = 0.0
	recoil_current_y = 0.0

	# Only recover if there's meaningful recoil left
	if recovery_needed > 0.01:
		is_recovering = true
		recovery_target = recovery_needed
		recovery_current = 0.0
	else:
		# Player fully compensated, no recovery needed
		recovery_target = 0.0

func _apply_recovery(delta):
	"""Smoothly move camera down to recover from recoil"""
	if recovery_target <= 0.0:
		is_recovering = false
		return

	# Store previous recovery for delta calculation
	var prev_recovery = recovery_current

	# Smoothly interpolate recovery toward target
	recovery_current = lerp(recovery_current, recovery_target, RECOIL_RECOVERY_SPEED * delta)

	# Calculate how much we recovered this frame
	var recovery_step = recovery_current - prev_recovery

	# Apply recovery (move camera down by the recovery amount)
	camera.rotation.x -= recovery_step

	# Check if recovery is complete
	if abs(recovery_target - recovery_current) < 0.001:
		is_recovering = false
		recovery_current = 0.0
		recovery_target = 0.0

##############################################################################
# SPREAD SYSTEM
##############################################################################

func _update_spread(delta):
	"""Update bullet spread recovery when not shooting"""
	var is_shooting = Input.is_action_pressed("shoot") and not is_reloading

	# Recover spread when not shooting
	if not is_shooting and current_spread > 0.0:
		current_spread = max(0.0, current_spread - SPREAD_RECOVERY_RATE * delta)

func get_total_spread() -> float:
	"""
	Calculate total spread for crosshair display
	Includes both shooting spread and movement spread
	"""
	var player_node = camera.get_parent()
	var total_spread = current_spread

	# Add movement-based spread
	if player_node:
		var horizontal_velocity = Vector3(player_node.velocity.x, 0, player_node.velocity.z).length()
		total_spread += horizontal_velocity * MOVE_SPREAD_STRENGTH

	return min(total_spread, MAX_SPREAD)

##############################################################################
# HUD UPDATES
##############################################################################

func _update_hud():
	"""Update weapon HUD elements"""
	# Update ammo count
	if ammo_count_label:
		if is_reloading:
			ammo_count_label.text = "RELOADING..."
		else:
			ammo_count_label.text = "%d / %d" % [current_ammo, MAX_AMMO]

	# Update weapon name
	if weapon_name_label:
		weapon_name_label.text = WEAPON_NAME

##############################################################################
# MULTIPLAYER
##############################################################################

@rpc("any_peer", "call_local", "unreliable")
func _show_shot_effect():
	"""Show muzzle flash for other players"""
	# Don't show effect twice on the shooter's screen
	var player_parent = get_parent()
	if player_parent and player_parent.is_multiplayer_authority():
		return

	# Show muzzle flash
	if muzzle_flash:
		muzzle_flash.visible = true
		await get_tree().create_timer(0.05).timeout
		if muzzle_flash:
			muzzle_flash.visible = false

@rpc("any_peer", "call_local", "unreliable")
func _show_bullet_impact(hit_point: Vector3, hit_normal: Vector3):
	"""Show bullet impact for other players"""
	# Don't show impact twice on the shooter's screen
	var player_parent = get_parent()
	if player_parent and player_parent.is_multiplayer_authority():
		return

	# Create bullet hole
	_create_bullet_hole(hit_point, hit_normal)
