extends Node3D

const WEAPON_NAME = "Knife"
const DAMAGE = 75.0
const ATTACK_RATE = 0.5
const MELEE_RANGE = 2.0

const HOLD_POSITION = Vector3(0.2, -0.3, -0.4)
const ATTACK_POSITION = Vector3(0.1, -0.15, -0.2)
const ATTACK_SPEED = 25.0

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

	time_since_attack += delta

	# Handle attack
	if Input.is_action_just_pressed("shoot") and can_attack:
		attack()

	# Attack animation
	var target_position = ATTACK_POSITION if is_attacking else HOLD_POSITION
	position = position.lerp(target_position, ATTACK_SPEED * delta)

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

		# TODO: Apply damage to collider if it has health
		print("Melee Hit: ", collider.name, " at ", hit_point)

	# Return to hold position
	await get_tree().create_timer(0.15).timeout
	is_attacking = false
