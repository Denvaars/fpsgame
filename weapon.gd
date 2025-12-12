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

# Bullet spread system
const MOVE_SPREAD_STRENGTH = 0.01  # How much movement affects spread
const DURATION_SPREAD_STRENGTH = 0.003  # How much each shot adds to spread
const MAX_SPREAD = 0.15  # Maximum spread angle in radians
const SPREAD_RECOVERY_RATE = 0.3  # How fast spread recovers per second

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
var total_recoil_applied = 0.0  # Total upward recoil applied during shooting

# Bullet spread tracking
var current_spread = 0.0  # Current spread accumulation from shooting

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

	# Handle ADS (can't aim while sprinting)
	var is_player_sprinting = false
	if player_node:
		is_player_sprinting = (player_node.get("is_sprinting") and player_node.is_sprinting) or (player_node.get("is_tactical_sprinting") and player_node.is_tactical_sprinting)

	is_aiming = Input.is_action_pressed("aim") and not is_reloading and not is_player_sprinting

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

	# Handle shooting (can't shoot while sprinting)
	var is_shooting = Input.is_action_pressed("shoot") and can_shoot and not is_reloading and not is_player_sprinting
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

	# Smart recovery - recover only the recoil amount minus player control
	if not is_shooting:
		if has_fired:
			# Calculate where camera would be with only recoil (no player input)
			var recoiled_position = original_camera_x + total_recoil_applied
			var current_position = camera.rotation.x

			# Only track downward pulls - ignore upward movement
			# If current is above recoiled, player_pulled_down = 0 (they looked up, don't count it)
			# If current is below recoiled, player_pulled_down = how much they pulled down
			var player_pulled_down = max(0.0, recoiled_position - current_position)

			# Recovery amount = total recoil - how much player already controlled
			var recovery_needed = total_recoil_applied - player_pulled_down

			# Only recover if there's recoil left to recover (positive value)
			if recovery_needed > 0.001:
				# Apply recovery toward original position
				var recovery_amount = -recovery_needed * RECOIL_RECOVERY_SPEED * delta
				camera.rotation.x += recovery_amount
			else:
				# No recovery needed, reset
				has_fired = false
				total_recoil_applied = 0.0

	# Spread recovery when not shooting
	if not is_shooting and current_spread > 0.0:
		current_spread = max(0.0, current_spread - SPREAD_RECOVERY_RATE * delta)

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
		total_recoil_applied = 0.0
		var player_node = camera.get_parent()
		if player_node:
			original_camera_y = player_node.rotation.y

	# Add recoil to target - smoothed for powerful but smooth feel
	var recoil_multiplier = 0.5 if is_aiming else 1.0
	var kick_vertical = RECOIL_VERTICAL * recoil_multiplier
	var kick_horizontal = randf_range(RECOIL_HORIZONTAL_MIN, RECOIL_HORIZONTAL_MAX) * recoil_multiplier

	recoil_target_x += kick_vertical
	recoil_target_y += kick_horizontal

	# Track total recoil applied
	total_recoil_applied += kick_vertical

	# Show muzzle flash briefly
	if muzzle_flash:
		muzzle_flash.visible = true
		await get_tree().create_timer(0.05).timeout
		if muzzle_flash:
			muzzle_flash.visible = false

	# Calculate bullet spread
	var player_node = camera.get_parent()
	var total_spread = current_spread

	# Add movement-based spread
	if player_node:
		var horizontal_velocity = Vector3(player_node.velocity.x, 0, player_node.velocity.z).length()
		total_spread += horizontal_velocity * MOVE_SPREAD_STRENGTH

	# Cap spread at maximum
	total_spread = min(total_spread, MAX_SPREAD)

	# Apply random spread to shooting direction
	var spread_x = randf_range(-total_spread, total_spread)
	var spread_y = randf_range(-total_spread, total_spread)

	# Raycast from camera (player's eyes) with spread applied
	var space_state = get_world_3d().direct_space_state
	var camera_pos = camera.global_position
	var camera_forward = -camera.global_transform.basis.z
	var camera_right = camera.global_transform.basis.x
	var camera_up = camera.global_transform.basis.y

	# Apply spread offset to direction
	var spread_direction = (camera_forward + camera_right * spread_x + camera_up * spread_y).normalized()
	var ray_end = camera_pos + spread_direction * SHOOT_RANGE

	var query = PhysicsRayQueryParameters3D.create(camera_pos, ray_end)
	var result = space_state.intersect_ray(query)

	# Accumulate spread from continuous shooting
	current_spread = min(current_spread + DURATION_SPREAD_STRENGTH, MAX_SPREAD)

	if result:
		var hit_point = result.position
		var hit_normal = result.normal
		var collider = result.collider

		# TODO: Apply damage to collider if it has health
		print("Hit: ", collider.name, " at ", hit_point)

		# Create bullet hole at impact point
		var bullet_hole = MeshInstance3D.new()
		var sphere_mesh = SphereMesh.new()
		sphere_mesh.radius = 0.05  # 0.1 diameter (10cm)
		sphere_mesh.height = 0.1
		bullet_hole.mesh = sphere_mesh

		# Add to scene root
		get_tree().root.add_child(bullet_hole)

		# Position at hit point, slightly offset along normal to prevent z-fighting
		bullet_hole.global_position = hit_point + hit_normal * 0.01

func get_total_spread() -> float:
	# Calculate total spread including movement for crosshair display
	var player_node = camera.get_parent()
	var total_spread = current_spread

	# Add movement-based spread
	if player_node:
		var horizontal_velocity = Vector3(player_node.velocity.x, 0, player_node.velocity.z).length()
		total_spread += horizontal_velocity * MOVE_SPREAD_STRENGTH

	return min(total_spread, MAX_SPREAD)
