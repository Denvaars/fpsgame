extends Node3D

const WEAPON_NAME = "Glock-18"
const DAMAGE = 20.0
const FIRE_RATE = 0.15
const MAX_AMMO = 17
const RELOAD_TIME = 1.5
const SHOOT_RANGE = 1000.0

const ADS_FOV = 65.0
const HIP_POSITION = Vector3(0.25, -0.15, -0.3)
const ADS_POSITION = Vector3(0, -0.1, -0.25)
const ADS_TRANSITION_SPEED = 20.0

const RECOIL_AMOUNT = 0.03
const RECOIL_RECOVERY_SPEED = 10.0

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
var recoil_rotation = 0.0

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

	var target_position = ADS_POSITION if is_aiming else HIP_POSITION
	position = position.lerp(target_position, ADS_TRANSITION_SPEED * delta)

	var target_fov = ADS_FOV if is_aiming else null
	if target_fov != null and camera is Camera3D:
		var player = camera.get_parent()
		if player and player.has_method("get_base_fov"):
			var base_fov = player.get_base_fov()
			camera.fov = lerp(camera.fov, target_fov if is_aiming else base_fov, ADS_TRANSITION_SPEED * delta)

	# Handle shooting
	if Input.is_action_pressed("shoot") and can_shoot and not is_reloading:
		shoot()

	# Recoil recovery
	if recoil_rotation > 0:
		recoil_rotation = lerp(recoil_rotation, 0.0, RECOIL_RECOVERY_SPEED * delta)
		camera.rotation.x -= recoil_rotation * delta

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

	# Apply recoil
	recoil_rotation = RECOIL_AMOUNT
	camera.rotation.x += RECOIL_AMOUNT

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
