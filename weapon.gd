extends Node3D

const WEAPON_NAME = "AK-47"
const DAMAGE = 30.0
const FIRE_RATE = 0.1
const MAX_AMMO = 30
const RELOAD_TIME = 2.0
const SHOOT_RANGE = 1000.0

const ADS_FOV = 60.0
const HIP_POSITION = Vector3(0.3, -0.2, -0.4)
const ADS_POSITION = Vector3(0, -0.15, -0.3)
const ADS_TRANSITION_SPEED = 15.0

# Movement animations
const SPRINT_POSITION = Vector3(0.2, -0.2, -0.3)  # Left and down
const SPRINT_ROTATION = Vector3(-5, 50, 25)  # Tilt
const TAC_SPRINT_POSITION = Vector3(0.4, -0.1, -0.3)  # Up and right
const TAC_SPRINT_ROTATION = Vector3(80, 10, 5)  # Point up like COD
const CROUCH_POSITION = Vector3(0.25, -0.15, -0.35)  # Slight adjust
const CROUCH_ROTATION = Vector3(-5, 5, 25)  # Tilt left like Apex
const ANIM_TRANSITION_SPEED = 12.0

# Smooth recoil system
const RECOIL_VERTICAL = 0.1  # Upward kick
const RECOIL_HORIZONTAL_MIN = -0.03  # Left/right variation
const RECOIL_HORIZONTAL_MAX = 0.03
const RECOIL_SMOOTHING = 20.0  # How fast recoil applies
const RECOIL_RECOVERY_SPEED = 3.0  # Gentle recovery (won't fight player control)

@onready var camera = get_parent()
@onready var raycast = $RayCast3D
@onready var muzzle_flash = $MuzzleFlash
@onready var weapon_name_label = camera.get_node("UI/WeaponHUD/WeaponName")
@onready var ammo_count_label = camera.get_node("UI/WeaponHUD/AmmoCount")

var current_ammo = MAX_AMMO
var can_shoot = true
var time_since_shot = 0.0
var is_reloading = false
var reload_timer = 0.0
var is_aiming = false

# Smooth + powerful recoil variables
var recoil_target_x = 0.0  # Target recoil amount
var recoil_target_y = 0.0
var recoil_current_x = 0.0  # Current smoothed recoil
var recoil_current_y = 0.0

# Track original camera position for smart recovery
var original_camera_x = 0.0
var original_camera_y = 0.0
var has_fired = false  # Track if we've shot since last reset

func _ready():
	raycast.target_position = Vector3(0, 0, -SHOOT_RANGE)
	raycast.enabled = true
	position = HIP_POSITION
	if muzzle_flash:
		muzzle_flash.visible = false
	visible = false

func _process(delta):
	if not visible:
		return

	# Check if player inventory is open
	var player_node = camera.get_parent()
	if player_node and player_node.get("inventory_open") and player_node.inventory_open:
		return

	time_since_shot += delta

	# Handle reloading
	if is_reloading:
		reload_timer += delta
		if reload_timer >= RELOAD_TIME:
			current_ammo = MAX_AMMO
			is_reloading = false
			reload_timer = 0.0

	# Handle reload input
	if Input.is_action_just_pressed("reload") and not is_reloading and current_ammo < MAX_AMMO:
		is_reloading = true
		reload_timer = 0.0

	# Handle ADS
	is_aiming = Input.is_action_pressed("aim") and not is_reloading

	# Get player movement state for animations
	var target_pos = HIP_POSITION
	var target_rot = Vector3.ZERO

	if player_node:
		# Check player movement states (priority: tac sprint > sprint > crouch > ads > hip)
		if player_node.get("is_tactical_sprinting") and player_node.is_tactical_sprinting:
			target_pos = TAC_SPRINT_POSITION
			target_rot = TAC_SPRINT_ROTATION
		elif player_node.get("is_sprinting") and player_node.is_sprinting:
			target_pos = SPRINT_POSITION
			target_rot = SPRINT_ROTATION
		elif (player_node.get("is_crouching") and player_node.is_crouching) or (player_node.get("is_prone") and player_node.is_prone):
			target_pos = CROUCH_POSITION
			target_rot = CROUCH_ROTATION
		elif is_aiming:
			target_pos = ADS_POSITION
			target_rot = Vector3.ZERO
	elif is_aiming:
		target_pos = ADS_POSITION
		target_rot = Vector3.ZERO

	# Smooth transitions
	position = position.lerp(target_pos, ANIM_TRANSITION_SPEED * delta)
	rotation_degrees = rotation_degrees.lerp(target_rot, ANIM_TRANSITION_SPEED * delta)

	var target_fov = ADS_FOV if is_aiming else null
	if target_fov != null and camera is Camera3D:
		var player = camera.get_parent()
		if player and player.has_method("get_base_fov"):
			var base_fov = player.get_base_fov()
			camera.fov = lerp(camera.fov, target_fov if is_aiming else base_fov, ADS_TRANSITION_SPEED * delta)

	# Handle shooting
	var is_shooting = Input.is_action_pressed("shoot") and can_shoot and not is_reloading
	if is_shooting:
		shoot()

	# Smooth + powerful recoil system
	# Fast smoothing for kick (powerful feel), slow smoothing for recovery
	var smoothing_speed = RECOIL_SMOOTHING if is_shooting else RECOIL_RECOVERY_SPEED

	# Smooth current toward target
	var prev_x = recoil_current_x
	var prev_y = recoil_current_y
	recoil_current_x = lerp(recoil_current_x, recoil_target_x, smoothing_speed * delta)
	recoil_current_y = lerp(recoil_current_y, recoil_target_y, smoothing_speed * delta)

	# Apply the difference to camera
	var delta_x = recoil_current_x - prev_x
	var delta_y = recoil_current_y - prev_y
	camera.rotation.x += delta_x
	if player_node:
		player_node.rotation.y += delta_y

	# Smart recovery - only recover back to original position
	if not is_shooting:
		if has_fired:
			# Calculate how far we are from original position
			var offset_x = camera.rotation.x - original_camera_x
			var offset_y = 0.0
			if player_node:
				offset_y = player_node.rotation.y - original_camera_y

			# Only recover if still displaced from original (camera still above/offset)
			if offset_x > 0.001:  # Camera is above original position
				# Decay target to bring camera down
				recoil_target_x *= (1.0 - RECOIL_RECOVERY_SPEED * delta)
			else:
				# At or below original - stop recovery
				recoil_target_x = 0.0
				recoil_current_x = 0.0
				has_fired = false  # Reset for next burst

			if abs(offset_y) > 0.001:  # Camera is offset horizontally
				recoil_target_y *= (1.0 - RECOIL_RECOVERY_SPEED * delta)
			else:
				recoil_target_y = 0.0
				recoil_current_y = 0.0

	# Update HUD
	if ammo_count_label:
		if is_reloading:
			ammo_count_label.text = "RELOADING..."
		else:
			ammo_count_label.text = str(current_ammo) + " / " + str(MAX_AMMO)

	if weapon_name_label:
		weapon_name_label.text = WEAPON_NAME

func shoot():
	if current_ammo <= 0:
		return

	if time_since_shot < FIRE_RATE:
		return

	time_since_shot = 0.0
	current_ammo -= 1

	# Store original camera position on first shot
	if not has_fired:
		has_fired = true
		original_camera_x = camera.rotation.x
		var player_node = camera.get_parent()
		if player_node:
			original_camera_y = player_node.rotation.y

	# Add recoil to target - smoothed for powerful but smooth feel
	var recoil_multiplier = 0.5 if is_aiming else 1.0
	var kick_vertical = RECOIL_VERTICAL * recoil_multiplier
	var kick_horizontal = randf_range(RECOIL_HORIZONTAL_MIN, RECOIL_HORIZONTAL_MAX) * recoil_multiplier

	recoil_target_x += kick_vertical
	recoil_target_y += kick_horizontal

	# Show muzzle flash briefly
	if muzzle_flash:
		muzzle_flash.visible = true
		await get_tree().create_timer(0.05).timeout
		if muzzle_flash:
			muzzle_flash.visible = false

	# Raycast for hit detection
	raycast.force_raycast_update()
	if raycast.is_colliding():
		var hit_point = raycast.get_collision_point()
		var hit_normal = raycast.get_collision_normal()
		var collider = raycast.get_collider()

		# TODO: Apply damage to collider if it has health
		print("Hit: ", collider.name, " at ", hit_point)
