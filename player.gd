extends CharacterBody3D

const SPEED = 5.0
const SPRINT_SPEED = 7.0
const TACTICAL_SPRINT_SPEED = 9.0
const CROUCH_SPEED = 2.5
const JUMP_VELOCITY = 6.0
const GRAVITY = 20.0
const FALL_GRAVITY_MULTIPLIER = 1.5
const JUMP_FATIGUE_THRESHOLD = 2
const JUMP_FATIGUE_PENALTY = 0.3
const JUMP_RECOVERY_TIME = 0.8
const MOUSE_SENSITIVITY = 0.003
const ACCELERATION = 10.0
const DECELERATION = 15.0
const AIR_CONTROL = 0.15

const NORMAL_HEIGHT = 2.0
const CROUCH_HEIGHT = 1.0
const PRONE_HEIGHT = 0.7
const NORMAL_CAMERA_Y = 0.6
const CROUCH_CAMERA_Y = 0.1
const PRONE_CAMERA_Y = -0.2
const CROUCH_TRANSITION_SPEED = 10.0
const PRONE_TRANSITION_SPEED = 3.0
const PRONE_SPEED = 1.5

const DIVE_FORWARD_SPEED = 8.0
const DIVE_UP_SPEED = 5.0

const SLIDE_SPEED_THRESHOLD = 6.0
const SLIDE_FRICTION = 4.0
const SLIDE_FOV = 95.0

const NORMAL_FOV = 75.0
const SPRINT_FOV = 85.0
const TACTICAL_SPRINT_FOV = 100.0
const FOV_TRANSITION_SPEED = 5.0

const MAX_STAMINA = 100.0
const STAMINA_DRAIN_RATE = 25.0
const STAMINA_REGEN_RATE = 25.0
const STAMINA_REGEN_DELAY = 1.0
const MIN_SPRINT_STAMINA = 10.0

@onready var camera = $Camera3D
@onready var collision_shape = $CollisionShape3D
@onready var stamina_bar = $Camera3D/UI/StaminaBar
@onready var weapons = []
@onready var current_weapon_index = 0

var is_crouching = false
var is_prone = false
var is_sliding = false
var is_diving = false
var is_sprinting = false
var is_tactical_sprinting = false
var can_tactical_sprint = true
var stamina = MAX_STAMINA
var time_since_sprint = 0.0
var consecutive_jumps = 0
var time_since_last_jump = 0.0

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# Initialize weapons array (will be populated from scene)
	# Weapon slots: 0 = Primary 1, 1 = Primary 2, 2 = Secondary, 3 = Melee
	for i in range(4):
		weapons.append(null)

	# Get weapon nodes from camera
	var weapon_nodes = camera.get_children()
	for weapon in weapon_nodes:
		if weapon.name == "Weapon":  # AK in slot 0
			weapons[0] = weapon
		elif weapon.name == "Weapon2":  # Second AK in slot 1
			weapons[1] = weapon
		elif weapon.name == "Pistol":  # Pistol in slot 2
			weapons[2] = weapon
		elif weapon.name == "Knife":  # Knife in slot 3
			weapons[3] = weapon

	# Show first weapon
	switch_weapon(0)

func _input(event):
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		camera.rotation.x = clamp(camera.rotation.x, -PI/2, PI/2)

	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# Weapon switching
	if event.is_action_pressed("weapon_1"):
		switch_weapon(0)
	elif event.is_action_pressed("weapon_2"):
		switch_weapon(1)
	elif event.is_action_pressed("weapon_3"):
		switch_weapon(2)
	elif event.is_action_pressed("weapon_4"):
		switch_weapon(3)

func _physics_process(delta):
	if not is_on_floor():
		var applied_gravity = GRAVITY
		if velocity.y < 0:
			applied_gravity *= FALL_GRAVITY_MULTIPLIER
		velocity.y -= applied_gravity * delta

	# Handle landing from dolphin dive
	if is_diving and is_on_floor():
		is_diving = false
		is_prone = true
		is_crouching = false

	handle_crouch(delta)

	var wants_to_sprint = Input.is_action_pressed("sprint") and Input.is_action_pressed("move_forward") and not is_crouching and not is_sliding and not is_prone and not is_diving and is_on_floor()

	if Input.is_action_just_pressed("sprint"):
		can_tactical_sprint = true

	if wants_to_sprint:
		is_sprinting = true
		if stamina >= MIN_SPRINT_STAMINA and can_tactical_sprint:
			is_tactical_sprinting = true
		else:
			is_tactical_sprinting = false
			can_tactical_sprint = false
	else:
		is_sprinting = false
		is_tactical_sprinting = false
		can_tactical_sprint = true

	if is_tactical_sprinting:
		stamina = max(0, stamina - STAMINA_DRAIN_RATE * delta)
		time_since_sprint = 0.0
		if stamina < MIN_SPRINT_STAMINA:
			can_tactical_sprint = false
	else:
		time_since_sprint += delta
		if time_since_sprint >= STAMINA_REGEN_DELAY:
			stamina = min(MAX_STAMINA, stamina + STAMINA_REGEN_RATE * delta)
			if stamina >= MAX_STAMINA:
				can_tactical_sprint = true

	stamina_bar.value = stamina

	var target_fov = NORMAL_FOV
	if is_tactical_sprinting:
		target_fov = TACTICAL_SPRINT_FOV
	elif is_sliding:
		target_fov = SLIDE_FOV
	elif is_sprinting:
		target_fov = SPRINT_FOV
	camera.fov = lerp(camera.fov, target_fov, FOV_TRANSITION_SPEED * delta)

	time_since_last_jump += delta
	if time_since_last_jump >= JUMP_RECOVERY_TIME:
		consecutive_jumps = 0

	if Input.is_action_pressed("jump") and is_on_floor() and not is_crouching and not is_prone and not is_diving:
		if is_sliding:
			is_sliding = false

		var fatigue_multiplier = 1.0
		if consecutive_jumps >= JUMP_FATIGUE_THRESHOLD:
			var excess_jumps = consecutive_jumps - JUMP_FATIGUE_THRESHOLD
			fatigue_multiplier = max(0.3, 1.0 - (excess_jumps * JUMP_FATIGUE_PENALTY))

		velocity.y = JUMP_VELOCITY * fatigue_multiplier
		consecutive_jumps += 1
		time_since_last_jump = 0.0

	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")

	if is_sliding:
		var slide_vel = Vector3(velocity.x, 0, velocity.z)
		var slide_speed = slide_vel.length()
		if slide_speed > 0:
			var slide_dir = slide_vel.normalized()
			var new_speed = max(0, slide_speed - SLIDE_FRICTION * delta)
			velocity.x = slide_dir.x * new_speed
			velocity.z = slide_dir.z * new_speed
	else:
		var current_speed = SPEED
		if is_prone:
			current_speed = PRONE_SPEED
		elif is_crouching:
			current_speed = CROUCH_SPEED
		elif is_tactical_sprinting:
			current_speed = TACTICAL_SPRINT_SPEED
		elif is_sprinting:
			current_speed = SPRINT_SPEED
		var accel = ACCELERATION if is_on_floor() else ACCELERATION * AIR_CONTROL
		var friction = DECELERATION if is_on_floor() else DECELERATION * AIR_CONTROL

		var current_vel = Vector3(velocity.x, 0, velocity.z)
		var friction_amount = friction * delta

		if input_dir.length() > 0:
			var wish_dir = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
			var target_vel = wish_dir * current_speed

			var new_vel = current_vel.lerp(target_vel, accel * delta)
			velocity.x = new_vel.x
			velocity.z = new_vel.z
		else:
			current_vel = current_vel.move_toward(Vector3.ZERO, friction_amount)
			velocity.x = current_vel.x
			velocity.z = current_vel.z

	move_and_slide()

func handle_crouch(delta):
	var horizontal_speed = Vector3(velocity.x, 0, velocity.z).length()

	if Input.is_action_just_pressed("prone") and is_on_floor() and not is_sliding:
		if is_prone:
			is_prone = false
			if not check_ceiling():
				is_crouching = false
			else:
				is_crouching = true
		elif is_sprinting:
			# Dolphin dive
			is_diving = true
			is_sprinting = false
			is_tactical_sprinting = false
			var dive_direction = -transform.basis.z
			velocity.x = dive_direction.x * DIVE_FORWARD_SPEED
			velocity.z = dive_direction.z * DIVE_FORWARD_SPEED
			velocity.y = DIVE_UP_SPEED
		else:
			is_prone = true
			is_crouching = false

	if Input.is_action_just_pressed("crouch") and is_on_floor() and not is_prone:
		if horizontal_speed >= SLIDE_SPEED_THRESHOLD:
			is_sliding = true
			is_crouching = false
		else:
			is_crouching = true
			is_sliding = false

	if is_sliding:
		if horizontal_speed < SLIDE_SPEED_THRESHOLD:
			is_sliding = false
			if Input.is_action_pressed("crouch"):
				is_crouching = true
			else:
				is_crouching = false

	if Input.is_action_just_released("crouch") and not is_sliding and not is_prone:
		if not check_ceiling():
			is_crouching = false

	if is_crouching and not is_sliding and not is_prone and not Input.is_action_pressed("crouch"):
		if not check_ceiling():
			is_crouching = false

	var target_height = NORMAL_HEIGHT
	var target_camera_y = NORMAL_CAMERA_Y
	if is_prone or is_diving:
		target_height = PRONE_HEIGHT
		target_camera_y = PRONE_CAMERA_Y
	elif is_crouching or is_sliding:
		target_height = CROUCH_HEIGHT
		target_camera_y = CROUCH_CAMERA_Y

	var shape = collision_shape.shape as CapsuleShape3D
	var transition_speed = CROUCH_TRANSITION_SPEED
	if shape:
		if abs(shape.height - PRONE_HEIGHT) < 0.3 or abs(target_height - PRONE_HEIGHT) < 0.1:
			transition_speed = PRONE_TRANSITION_SPEED
		shape.height = lerp(shape.height, target_height, transition_speed * delta)

	camera.position.y = lerp(camera.position.y, target_camera_y, transition_speed * delta)

func check_ceiling() -> bool:
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.UP * NORMAL_HEIGHT)
	query.exclude = [self]
	var result = space_state.intersect_ray(query)
	return result.size() > 0

func get_base_fov() -> float:
	if is_tactical_sprinting:
		return TACTICAL_SPRINT_FOV
	elif is_sliding:
		return SLIDE_FOV
	elif is_sprinting:
		return SPRINT_FOV
	else:
		return NORMAL_FOV

func switch_weapon(weapon_index: int):
	# Check if weapon exists in that slot
	if weapon_index < 0 or weapon_index >= weapons.size():
		return

	if weapons[weapon_index] == null:
		return

	# Hide current weapon
	if current_weapon_index >= 0 and current_weapon_index < weapons.size():
		if weapons[current_weapon_index] != null:
			weapons[current_weapon_index].visible = false

	# Show new weapon
	current_weapon_index = weapon_index
	weapons[current_weapon_index].visible = true
