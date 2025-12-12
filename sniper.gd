extends Node3D

const WEAPON_NAME = "AWP"
const DAMAGE = 100.0
const FIRE_RATE = 1.2
const MAX_AMMO = 5
const RELOAD_TIME = 2.5
const SHOOT_RANGE = 2000.0

const ADS_FOV = 30.0  # Very zoomed for sniping
const HIP_POSITION = Vector3(0.35, -0.25, -0.5)
const ADS_POSITION = Vector3(0, -0.08, -0.2)
const ADS_TRANSITION_SPEED = 10.0

# Movement animations
const SPRINT_POSITION = Vector3(0.2, -0.2, -0.3)
const SPRINT_ROTATION = Vector3(-5, 50, 25)
const TAC_SPRINT_POSITION = Vector3(0.4, -0.1, -0.3)
const TAC_SPRINT_ROTATION = Vector3(80, 10, 5)
const CROUCH_POSITION = Vector3(0.25, -0.15, -0.35)
const CROUCH_ROTATION = Vector3(-5, 5, 25)
const ANIM_TRANSITION_SPEED = 12.0

# Smooth recoil system - Sniper: powerful punch
const RECOIL_VERTICAL = 0.35  # Very strong upward kick
const RECOIL_HORIZONTAL_MIN = -0.02  # Minimal horizontal movement
const RECOIL_HORIZONTAL_MAX = 0.02
const RECOIL_SMOOTHING = 15.0  # Slow for heavy punch feel
const RECOIL_RECOVERY_SPEED = 4.0  # Slow recovery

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
var recoil_target_x = 0.0
var recoil_target_y = 0.0
var recoil_current_x = 0.0
var recoil_current_y = 0.0
var total_recoil_applied_x = 0.0
var total_recoil_applied_y = 0.0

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
	var is_shooting = Input.is_action_just_pressed("shoot") and can_shoot and not is_reloading
	if is_shooting:
		shoot()

	# Smooth + powerful recoil system
	var smoothing_speed = RECOIL_SMOOTHING if is_shooting else RECOIL_RECOVERY_SPEED

	var prev_x = recoil_current_x
	var prev_y = recoil_current_y
	recoil_current_x = lerp(recoil_current_x, recoil_target_x, smoothing_speed * delta)
	recoil_current_y = lerp(recoil_current_y, recoil_target_y, smoothing_speed * delta)

	var delta_x = recoil_current_x - prev_x
	var delta_y = recoil_current_y - prev_y
	camera.rotation.x += delta_x
	if player_node:
		player_node.rotation.y += delta_y

	total_recoil_applied_x += delta_x
	total_recoil_applied_y += delta_y

	if not is_shooting:
		recoil_target_x *= (1.0 - RECOIL_RECOVERY_SPEED * delta)
		recoil_target_y *= (1.0 - RECOIL_RECOVERY_SPEED * delta)

		if abs(total_recoil_applied_x) < 0.001:
			recoil_target_x = 0.0
			recoil_current_x = 0.0
			total_recoil_applied_x = 0.0
		if abs(total_recoil_applied_y) < 0.001:
			recoil_target_y = 0.0
			recoil_current_y = 0.0
			total_recoil_applied_y = 0.0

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

	# Add recoil to target
	var recoil_multiplier = 0.7 if is_aiming else 1.0
	var kick_vertical = RECOIL_VERTICAL * recoil_multiplier
	var kick_horizontal = randf_range(RECOIL_HORIZONTAL_MIN, RECOIL_HORIZONTAL_MAX) * recoil_multiplier

	recoil_target_x += kick_vertical
	recoil_target_y += kick_horizontal

	# Show muzzle flash briefly
	if muzzle_flash:
		muzzle_flash.visible = true
		await get_tree().create_timer(0.1).timeout
		if muzzle_flash:
			muzzle_flash.visible = false

	# Raycast for hit detection
	raycast.force_raycast_update()
	if raycast.is_colliding():
		var hit_point = raycast.get_collision_point()
		var hit_normal = raycast.get_collision_normal()
		var collider = raycast.get_collider()

		# TODO: Apply damage to collider if it has health
		print("Sniper Hit: ", collider.name, " at ", hit_point)
