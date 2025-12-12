extends CharacterBody3D

const SPEED = 4.0
const SPRINT_SPEED = 7.0
const TACTICAL_SPRINT_SPEED = 8.0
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
const STAMINA_REGEN_RATE = 50.0
const STAMINA_REGEN_DELAY = 3.0
const MIN_SPRINT_STAMINA = 10.0

@onready var camera = $Camera3D
@onready var collision_shape = $CollisionShape3D
@onready var stamina_bar = $Camera3D/UI/StaminaBar
@onready var pickup_area = $PickupArea
@onready var inventory_panel = $Camera3D/UI/InventoryPanel
@onready var crosshair = $Camera3D/UI/Crosshair
@onready var crosshair_top = $Camera3D/UI/Crosshair/Top
@onready var crosshair_bottom = $Camera3D/UI/Crosshair/Bottom
@onready var crosshair_left = $Camera3D/UI/Crosshair/Left
@onready var crosshair_right = $Camera3D/UI/Crosshair/Right
@onready var pickup_raycast = $Camera3D/PickupRaycast
@onready var weapons = []
@onready var current_weapon_index = 0

var nearby_weapons = []
var weapon_pickup_scene = preload("res://weapon_pickup.tscn")
var inventory_open = false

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

	# Connect pickup area signals
	pickup_area.body_entered.connect(_on_pickup_area_entered)
	pickup_area.body_exited.connect(_on_pickup_area_exited)

	# Connect inventory drop buttons
	inventory_panel.get_node("VBoxContainer/Primary1/DropButton").pressed.connect(_on_drop_slot_0)
	inventory_panel.get_node("VBoxContainer/Primary2/DropButton").pressed.connect(_on_drop_slot_1)
	inventory_panel.get_node("VBoxContainer/Secondary/DropButton").pressed.connect(_on_drop_slot_2)

	# Show first weapon
	switch_weapon(0)

func _input(event):
	if event is InputEventMouseMotion and not inventory_open:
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

	# Drop weapon
	if event.is_action_pressed("drop_weapon"):
		drop_current_weapon()

	# Pickup weapon
	if event.is_action_pressed("pickup_weapon"):
		pickup_nearest_weapon()

	# Toggle inventory
	if event.is_action_pressed("toggle_inventory"):
		toggle_inventory()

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
		# Check if current weapon is reloading
		var is_reloading = false
		if weapons[current_weapon_index] != null:
			var current_weapon = weapons[current_weapon_index]
			if current_weapon.get("is_reloading") != null:
				is_reloading = current_weapon.is_reloading

		# Can only tactical sprint if not reloading
		if stamina >= MIN_SPRINT_STAMINA and can_tactical_sprint and not is_reloading:
			is_tactical_sprinting = true
		else:
			is_tactical_sprinting = false
			if is_reloading:
				# Allow normal sprint while reloading, but not tactical sprint
				pass
			else:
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

	# Update crosshair based on weapon spread
	if crosshair_top and crosshair_bottom and crosshair_left and crosshair_right:
		var gap = 2.0  # Base gap from center
		var line_length = 8.0  # Length of each line

		# Get current weapon's total spread (including movement) and scale it for visibility
		if weapons[current_weapon_index] != null:
			var current_weapon = weapons[current_weapon_index]
			if current_weapon.has_method("get_total_spread"):
				var weapon_spread = current_weapon.get_total_spread()
				# Scale spread to pixels (spread is in radians, multiply by large factor for visibility)
				gap += weapon_spread * 500.0  # Adjust multiplier to taste

		# Update crosshair line positions with smooth interpolation
		var current_top_gap = -crosshair_top.offset_bottom
		var new_gap = lerp(current_top_gap, gap, 20.0 * delta)

		# Top line
		crosshair_top.offset_top = -(new_gap + line_length)
		crosshair_top.offset_bottom = -new_gap

		# Bottom line
		crosshair_bottom.offset_top = new_gap
		crosshair_bottom.offset_bottom = new_gap + line_length

		# Left line
		crosshair_left.offset_left = -(new_gap + line_length)
		crosshair_left.offset_right = -new_gap

		# Right line
		crosshair_right.offset_left = new_gap
		crosshair_right.offset_right = new_gap + line_length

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
				# Check if there's a ceiling - if so, stay crouched
				if check_ceiling():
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

func drop_current_weapon():
	# Can't drop knife (melee)
	if current_weapon_index == 3:
		return

	# Can't drop if no weapon equipped
	if weapons[current_weapon_index] == null:
		return

	var current_weapon = weapons[current_weapon_index]

	# Get weapon type and ammo
	var weapon_type = ""
	var ammo = 0

	if current_weapon.has_method("get"):
		weapon_type = get_weapon_type_from_name(current_weapon.name)
		if current_weapon.get("current_ammo") != null:
			ammo = current_weapon.current_ammo

	# Create weapon pickup in world
	var pickup = weapon_pickup_scene.instantiate()
	get_parent().add_child(pickup)

	# Get camera look direction
	var look_direction = -camera.global_transform.basis.z

	# Position it in front of camera
	pickup.global_position = camera.global_position + look_direction * 2.0
	pickup.set_weapon_data(weapon_type, ammo)

	# Add velocity based on look direction
	pickup.linear_velocity = look_direction * 8.0

	# Remove weapon from inventory
	current_weapon.queue_free()
	weapons[current_weapon_index] = null

	# Switch to next available weapon
	find_next_available_weapon()

	# Update inventory if open
	if inventory_open:
		update_inventory_ui()

func pickup_nearest_weapon():
	# Check if looking directly at a weapon pickup
	if not pickup_raycast.is_colliding():
		return

	var collider = pickup_raycast.get_collider()
	if not collider or not (collider.is_in_group("weapon_pickup") or collider.has_method("get_weapon_type")):
		return

	var pickup_weapon = collider
	var weapon_type = pickup_weapon.get_weapon_type()
	var ammo = pickup_weapon.get_ammo()

	# Determine which slot to put it in
	var slot = get_slot_for_weapon_type(weapon_type)

	# If slot already has a weapon, swap them
	if weapons[slot] != null:
		var current_weapon = weapons[slot]
		var current_weapon_type = get_weapon_type_from_name(current_weapon.name)
		var current_ammo = 0
		if current_weapon.get("current_ammo") != null:
			current_ammo = current_weapon.current_ammo

		# Update the pickup to have the old weapon's data
		pickup_weapon.set_weapon_data(current_weapon_type, current_ammo)

		# Remove old weapon from inventory
		current_weapon.queue_free()
		weapons[slot] = null
	else:
		# No weapon in slot, just remove the pickup
		pickup_weapon.queue_free()
		if pickup_weapon in nearby_weapons:
			nearby_weapons.erase(pickup_weapon)

	# Create new weapon instance
	create_weapon_in_slot(slot, weapon_type, ammo)

	# Switch to picked up weapon
	switch_weapon(slot)

	# Update inventory if open
	if inventory_open:
		update_inventory_ui()

func get_weapon_type_from_name(weapon_name: String) -> String:
	if "Weapon" in weapon_name:
		return "ak47"
	elif "AR15" in weapon_name:
		return "ar15"
	elif "Shotgun" in weapon_name:
		return "shotgun"
	elif "SMG" in weapon_name:
		return "smg"
	elif "Sniper" in weapon_name:
		return "sniper"
	elif "Pistol" in weapon_name:
		return "pistol"
	elif "Knife" in weapon_name:
		return "knife"
	return "ak47"

func get_slot_for_weapon_type(weapon_type: String) -> int:
	# Primary weapons (AK-47, AR-15, Shotgun, SMG, Sniper) go to slot 0 or 1
	if weapon_type in ["ak47", "ar15", "shotgun", "smg", "sniper"]:
		# Try slot 0 first, then slot 1
		if weapons[0] == null:
			return 0
		else:
			return 1
	elif weapon_type == "pistol":
		return 2
	elif weapon_type == "knife":
		return 3
	return 0

func drop_weapon_in_slot(slot: int):
	if weapons[slot] == null:
		return

	var weapon = weapons[slot]
	var weapon_type = get_weapon_type_from_name(weapon.name)
	var ammo = 0
	if weapon.get("current_ammo") != null:
		ammo = weapon.current_ammo

	# Create pickup
	var pickup = weapon_pickup_scene.instantiate()
	get_parent().add_child(pickup)

	# Get camera look direction
	var look_direction = -camera.global_transform.basis.z
	pickup.global_position = camera.global_position + look_direction * 2.0
	pickup.set_weapon_data(weapon_type, ammo)
	pickup.linear_velocity = look_direction * 8.0

	# Remove weapon
	weapon.queue_free()
	weapons[slot] = null

	# Update inventory if open
	if inventory_open:
		update_inventory_ui()

func create_weapon_in_slot(slot: int, weapon_type: String, ammo: int):
	var weapon_scene
	var weapon_name = ""

	if weapon_type == "ak47":
		weapon_scene = load("res://weapon.tscn")
		weapon_name = "Weapon" if slot == 0 else "Weapon2"
	elif weapon_type == "ar15":
		weapon_scene = load("res://ar15.tscn")
		weapon_name = "AR15"
	elif weapon_type == "shotgun":
		weapon_scene = load("res://shotgun.tscn")
		weapon_name = "Shotgun"
	elif weapon_type == "smg":
		weapon_scene = load("res://smg.tscn")
		weapon_name = "SMG"
	elif weapon_type == "sniper":
		weapon_scene = load("res://sniper.tscn")
		weapon_name = "Sniper"
	elif weapon_type == "pistol":
		weapon_scene = load("res://pistol.tscn")
		weapon_name = "Pistol"
	elif weapon_type == "knife":
		weapon_scene = load("res://knife.tscn")
		weapon_name = "Knife"

	if weapon_scene:
		var weapon = weapon_scene.instantiate()
		weapon.name = weapon_name
		camera.add_child(weapon)
		if weapon.get("current_ammo") != null:
			weapon.current_ammo = ammo
		weapons[slot] = weapon

func find_next_available_weapon():
	# Try to find next available weapon
	for i in range(4):
		if weapons[i] != null:
			switch_weapon(i)
			return

	# No weapons available
	current_weapon_index = -1

func _on_pickup_area_entered(body):
	if body.is_in_group("weapon_pickup") or body.has_method("get_weapon_type"):
		nearby_weapons.append(body)

func _on_pickup_area_exited(body):
	if body in nearby_weapons:
		nearby_weapons.erase(body)

func toggle_inventory():
	inventory_open = !inventory_open
	inventory_panel.visible = inventory_open

	# Toggle mouse mode
	if inventory_open:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		update_inventory_ui()
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func update_inventory_ui():
	# Update Primary 1
	var primary1_label = inventory_panel.get_node("VBoxContainer/Primary1/WeaponName")
	if weapons[0] != null:
		var weapon_name = weapons[0].get("WEAPON_NAME") if weapons[0].get("WEAPON_NAME") != null else "Unknown"
		var ammo = ""
		if weapons[0].get("current_ammo") != null and weapons[0].get("MAX_AMMO") != null:
			ammo = " (" + str(weapons[0].current_ammo) + "/" + str(weapons[0].MAX_AMMO) + ")"
		primary1_label.text = weapon_name + ammo
	else:
		primary1_label.text = "Empty"

	# Update Primary 2
	var primary2_label = inventory_panel.get_node("VBoxContainer/Primary2/WeaponName")
	if weapons[1] != null:
		var weapon_name = weapons[1].get("WEAPON_NAME") if weapons[1].get("WEAPON_NAME") != null else "Unknown"
		var ammo = ""
		if weapons[1].get("current_ammo") != null and weapons[1].get("MAX_AMMO") != null:
			ammo = " (" + str(weapons[1].current_ammo) + "/" + str(weapons[1].MAX_AMMO) + ")"
		primary2_label.text = weapon_name + ammo
	else:
		primary2_label.text = "Empty"

	# Update Secondary
	var secondary_label = inventory_panel.get_node("VBoxContainer/Secondary/WeaponName")
	if weapons[2] != null:
		var weapon_name = weapons[2].get("WEAPON_NAME") if weapons[2].get("WEAPON_NAME") != null else "Unknown"
		var ammo = ""
		if weapons[2].get("current_ammo") != null and weapons[2].get("MAX_AMMO") != null:
			ammo = " (" + str(weapons[2].current_ammo) + "/" + str(weapons[2].MAX_AMMO) + ")"
		secondary_label.text = weapon_name + ammo
	else:
		secondary_label.text = "Empty"

	# Update Melee
	var melee_label = inventory_panel.get_node("VBoxContainer/Melee/WeaponName")
	if weapons[3] != null:
		var weapon_name = weapons[3].get("WEAPON_NAME") if weapons[3].get("WEAPON_NAME") != null else "Unknown"
		melee_label.text = weapon_name
	else:
		melee_label.text = "Empty"

func _on_drop_slot_0():
	if weapons[0] != null:
		drop_weapon_in_slot(0)

func _on_drop_slot_1():
	if weapons[1] != null:
		drop_weapon_in_slot(1)

func _on_drop_slot_2():
	if weapons[2] != null:
		drop_weapon_in_slot(2)
