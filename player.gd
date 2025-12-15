##############################################################################
# Player Controller
#
# This script handles all player functionality including:
# - Movement state machine (grounded, airborne, sliding, prone, etc.)
# - Ability system (movement abilities and tactical abilities)
# - Weapon management (switching, picking up, dropping)
# - Stamina system
# - Dynamic crosshair and HUD
##############################################################################

extends CharacterBody3D

#region MOVEMENT CONSTANTS
# Base movement speeds
const SPEED = 4.0
const SPRINT_SPEED = 7.0
const TACTICAL_SPRINT_SPEED = 8.0
const CROUCH_SPEED = 2.5
const PRONE_SPEED = 1.5

# Physics constants
const JUMP_VELOCITY = 6.0
const GRAVITY = 20.0
const FALL_GRAVITY_MULTIPLIER = 1.5
const ACCELERATION = 10.0
const DECELERATION = 15.0
const AIR_CONTROL = 0.15

# Jump fatigue system
const JUMP_FATIGUE_THRESHOLD = 2
const JUMP_FATIGUE_PENALTY = 0.3
const JUMP_RECOVERY_TIME = 0.8
#endregion

#region STANCE CONSTANTS
# Player height and camera position for different stances
const NORMAL_HEIGHT = 2.0
const CROUCH_HEIGHT = 1.0
const PRONE_HEIGHT = 0.7
const NORMAL_CAMERA_Y = 0.6
const CROUCH_CAMERA_Y = 0.1
const PRONE_CAMERA_Y = -0.2

# Stance transition speeds
const CROUCH_TRANSITION_SPEED = 10.0
const PRONE_TRANSITION_SPEED = 3.0
#endregion

#region SPECIAL MOVEMENT CONSTANTS
# Dolphin dive (sprint + prone while running)
const DIVE_FORWARD_SPEED = 8.0
const DIVE_UP_SPEED = 5.0

# Sliding (crouch while sprinting fast)
const SLIDE_SPEED_THRESHOLD = 6.0
const SLIDE_FRICTION = 4.0
const SLIDE_FOV = 95.0
#endregion

#region CAMERA CONSTANTS
# Field of view for different movement states
const NORMAL_FOV = 75.0
const SPRINT_FOV = 85.0
const TACTICAL_SPRINT_FOV = 100.0
const FOV_TRANSITION_SPEED = 5.0
const MOUSE_SENSITIVITY = 0.003
#endregion

#region STAMINA CONSTANTS
const MAX_STAMINA = 100.0
const STAMINA_DRAIN_RATE = 25.0
const STAMINA_REGEN_RATE = 50.0
const STAMINA_REGEN_DELAY = 3.0
const MIN_SPRINT_STAMINA = 10.0
#endregion

#region ABILITY CONSTANTS
# Movement abilities (activated with jump in air)
const DASH_SPEED = 15.0
const DASH_DURATION = 0.2
const DASH_COOLDOWN = 3.0
const DOUBLE_JUMP_HEIGHT = 7.5  # Higher than normal jump (6.0)
const DOUBLE_JUMP_REDIRECT_STRENGTH = 6.0  # Horizontal velocity boost

# Tactical abilities (activated with Q key)
# Stim - Fast heal and speed
const STIM_ACTIVATION_TIME = 0.1  # Time to activate stim
const STIM_DURATION = 3.0  # How long stim lasts
const STIM_SPEED_MULTIPLIER = 1.35  # 35% speed increase
const STIM_SLIDE_FRICTION_MULTIPLIER = 0.5  # Half friction = longer slides
const STIM_HEAL_RATE = 20.0  # Health healed per second while stimmed
const STIM_COOLDOWN = 10.0  # Cooldown after use

# Phase - Invulnerability and speed (Wraith-style)
const PHASE_ACTIVATION_TIME = 1.0  # Time to activate phase
const PHASE_DURATION = 4.0  # How long phase lasts
const PHASE_DEACTIVATION_TIME = 0.5  # Time to exit phase (vulnerable but can't shoot)
const PHASE_SPEED_MULTIPLIER = 1.1  # 10% speed increase
const PHASE_COOLDOWN = 15.0  # Cooldown after use
const PHASE_TRANSPARENCY = 0.3  # How transparent (0.0 = invisible, 1.0 = opaque)
#endregion

#region HEALTH CONSTANTS
const MAX_HEALTH = 100.0
const MAX_SHIELD = 100.0
const SHIELD_REGEN_DELAY = 3.0  # Time after taking damage before shield starts regenerating
const SHIELD_REGEN_RATE = 20.0  # Shield points per second
const DEATH_HEIGHT = -50.0  # Y position below which player dies
#endregion

#region ENUMS
# Movement state machine
enum MovementState {
	GROUNDED,      # Normal walking/running on ground
	AIRBORNE,      # Jumping or falling
	SLIDING,       # Sliding on ground (crouch while fast)
	CROUCHING,     # Crouched position
	PRONE,         # Lying down
	DIVING,        # Dolphin dive in progress (sprint + prone)
	DASHING        # Ability dash in progress
}

# Selected abilities
enum Ability { NONE, DOUBLE_JUMP, DASH }
enum TacticalAbility { NONE, STIM, PHASE }
#endregion

#region NODE REFERENCES
@onready var camera = $Camera3D
@onready var collision_shape = $CollisionShape3D
@onready var health_bar = $Camera3D/UI/HealthBar
@onready var shield_bar = $Camera3D/UI/ShieldBar
@onready var stamina_bar = $Camera3D/UI/StaminaBar
@onready var pickup_area = $PickupArea
@onready var inventory_panel = $Camera3D/UI/InventoryPanel
@onready var ability_menu = $Camera3D/UI/AbilityMenu
@onready var ability_cooldown_label = $Camera3D/UI/WeaponHUD/AbilityCooldown
@onready var tactical_cooldown_label = $Camera3D/UI/WeaponHUD/TacticalCooldown
@onready var stim_indicator = $Camera3D/UI/SpeedBoostIndicator  # Renamed from SpeedBoostIndicator
@onready var crosshair = $Camera3D/UI/Crosshair
@onready var crosshair_center = $Camera3D/UI/Crosshair/Center
@onready var crosshair_top = $Camera3D/UI/Crosshair/Top
@onready var crosshair_bottom = $Camera3D/UI/Crosshair/Bottom
@onready var crosshair_left = $Camera3D/UI/Crosshair/Left
@onready var crosshair_right = $Camera3D/UI/Crosshair/Right
@onready var pickup_raycast = $Camera3D/PickupRaycast
@onready var weapon_table_menu = $Camera3D/UI/WeaponTableMenu

# Hitmarker (4 diagonal lines forming an X)
var hitmarker_top_right: ColorRect = null
var hitmarker_bottom_right: ColorRect = null
var hitmarker_top_left: ColorRect = null
var hitmarker_bottom_left: ColorRect = null
var hitmarker_timer: float = 0.0
const HITMARKER_DURATION = 0.1
const HITMARKER_LINE_LENGTH = 10.0
const HITMARKER_LINE_WIDTH = 2.0
const HITMARKER_OFFSET = 8.0  # Distance from center

# Hitmarker audio (local only)
var hitmarker_sound: AudioStreamPlayer = null
var shield_break_sound: AudioStreamPlayer = null
var kill_sound: AudioStreamPlayer = null
#endregion

#region STATE VARIABLES
# Movement state machine
var movement_state = MovementState.GROUNDED
var is_sprinting = false
var is_tactical_sprinting = false
var can_tactical_sprint = true

# Stamina system
var stamina = MAX_STAMINA
var time_since_sprint = 0.0

# Jump system
var consecutive_jumps = 0
var time_since_last_jump = 0.0

# Dash ability state (when DASHING)
var dash_timer = 0.0
var dash_direction = Vector3.ZERO
var dash_cooldown_timer = 0.0

# Ability tracking
var ability_used = false  # Has ability been used this jump?
#endregion

#region ABILITY SYSTEM VARIABLES
var selected_ability = Ability.NONE
var selected_tactical = TacticalAbility.NONE
var movement_ability_selected = false
var tactical_ability_selected = false
var abilities_selected = false

# Stim ability state
var stim_activating = false  # Is stim being activated?
var stim_activation_timer = 0.0  # Countdown for activation
var stim_active = false  # Is stim currently active?
var stim_timer = 0.0  # How long stim has been active
var stim_cooldown = 0.0  # Cooldown timer
var stim_healing = true  # Is stim currently healing? (stops if damaged)

# Phase ability state
var phase_activating = false  # Is phase being activated?
var phase_activation_timer = 0.0  # Countdown for activation
var phase_active = false  # Is phase currently active?
var phase_timer = 0.0  # How long phase has been active
var phase_deactivating = false  # Is phase being deactivated?
var phase_deactivation_timer = 0.0  # Countdown for deactivation
var phase_cooldown = 0.0  # Cooldown timer
#endregion

#region WEAPON SYSTEM VARIABLES
var weapons = []  # Array of 3 weapon slots: [Primary, Secondary, Sidearm]
var current_weapon_index = 0
var nearby_weapons = []
var weapon_pickup_scene = preload("res://weapon_pickup.tscn")
var inventory_open = false
var weapon_table_open = false  # Track if weapon table menu is open
#endregion

#region HEALTH SYSTEM VARIABLES
var current_health = MAX_HEALTH
var current_shield = MAX_SHIELD
var time_since_damage = 0.0  # Time since last damage taken
var is_dead = false  # Is player currently dead
var respawn_timer = 0.0  # Time until respawn
const RESPAWN_TIME = 5.0  # Seconds until respawn
#endregion

#region MULTIPLAYER VARIABLES
var is_local_player = false  # Is this the player controlled by this client?
var network_stance_height = NORMAL_HEIGHT  # Synced stance height for remote players
var network_weapon_index = 0  # Synced weapon index for remote players

# Position synchronization
var position_buffer = []  # Buffer of received network positions [{pos, rot, timestamp}]
const POSITION_SYNC_RATE = 0.05  # Send position updates every 50ms (20 times per second)
var position_sync_timer = 0.0
const INTERPOLATION_DELAY = 0.05  # Interpolate 50ms behind to smooth network jitter (1x sync rate)
const SNAP_THRESHOLD = 2.0  # If position differs by more than this, snap immediately
var network_time = 0.0  # Track time for interpolation
#endregion

##############################################################################
# INITIALIZATION
##############################################################################

func _ready():
	print("=== PLAYER READY ===")
	print("Player name: ", name)
	print("Multiplayer authority: ", get_multiplayer_authority())
	print("My ID: ", multiplayer.get_unique_id())

	# Add to players group for easy lookup
	add_to_group("players")

	# Check if this player is controlled by this client
	is_local_player = is_multiplayer_authority()

	print("Is local player: ", is_local_player)

	# Only capture mouse and show UI for local player
	if is_local_player:
		print("Setting up LOCAL player")
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		# Hide own player mesh (first-person view)
		$PlayerMesh.visible = false
	else:
		print("Setting up REMOTE player")
		# Disable camera for remote players
		camera.current = false
		# Hide UI for remote players
		$Camera3D/UI.visible = false

	# Initialize weapon slots: [Primary, Secondary, Sidearm]
	for i in range(3):
		weapons.append(null)

	# Populate weapons from scene children
	_initialize_weapons()

	# Connect signals
	_connect_signals()

	# Load abilities from loadout (only for local player)
	if is_local_player:
		_load_abilities_from_loadout()

	# Hide ability selection menu (now using loadout system)
	ability_menu.visible = false

	stim_indicator.visible = false

	# Create hitmarker UI (only for local player)
	if is_local_player:
		_create_hitmarker()
		_create_hitmarker_audio()

	# Initialize health UI
	_update_health_ui()
	_style_health_bars()

	# Show first weapon
	switch_weapon(0)

func _initialize_weapons():
	"""Initialize weapons based on loadout"""
	# Only local player should initialize weapons from loadout
	if not is_local_player:
		# Remote players just scan existing weapons
		_scan_existing_weapons()
		return

	# Get loadout from LoadoutManager
	var loadout = LoadoutManager.get_loadout()

	# Create weapons for each slot based on loadout
	for slot in range(1, 4):
		var weapon_name = loadout.weapons.get("slot_%d" % slot, "Pistol")
		_create_weapon_for_slot(slot - 1, weapon_name)

func _scan_existing_weapons():
	"""Scan camera children for weapon nodes (for remote players)"""
	var weapon_nodes = camera.get_children()
	for weapon in weapon_nodes:
		match weapon.name:
			"AR15":     weapons[0] = weapon
			"Shotgun":  weapons[1] = weapon
			"Pistol":   weapons[2] = weapon
			"AK47":     weapons[0] = weapon
			"M4A1":     weapons[0] = weapon
			"SCAR":     weapons[0] = weapon
			"G36":      weapons[0] = weapon
			"SMG":      weapons[1] = weapon
			"Sniper":   weapons[2] = weapon

func _create_weapon_for_slot(slot: int, weapon_name: String):
	"""Create a weapon instance for a specific slot"""
	var weapon_scene_path = _get_weapon_scene_path(weapon_name)

	if weapon_scene_path.is_empty():
		print("Warning: No scene found for weapon: ", weapon_name)
		return

	# Check if weapon already exists in camera
	var existing_weapon = camera.get_node_or_null(weapon_name.replace(" ", "").replace("-", ""))

	if existing_weapon:
		weapons[slot] = existing_weapon
		existing_weapon.visible = false
	else:
		# Load weapon scene
		var weapon_scene = load(weapon_scene_path)
		if weapon_scene:
			var weapon_instance = weapon_scene.instantiate()
			camera.add_child(weapon_instance)
			weapons[slot] = weapon_instance
			weapon_instance.visible = false

func _get_weapon_scene_path(weapon_name: String) -> String:
	"""Get the scene file path for a weapon"""
	match weapon_name:
		"AR-15": return "res://ar15.tscn"
		"AK-47": return "res://ak47.tscn"
		"M4A1": return "res://m4a1.tscn"
		"FN SCAR": return "res://scar.tscn"
		"G36": return "res://g36.tscn"
		"Shotgun": return "res://shotgun.tscn"
		"SMG": return "res://smg.tscn"
		"Sniper Rifle": return "res://sniper.tscn"
		"Pistol": return "res://pistol.tscn"
		"Knife": return "res://knife.tscn"
		_: return ""

func _load_abilities_from_loadout():
	"""Load and apply abilities from LoadoutManager"""
	var loadout = LoadoutManager.get_loadout()

	# Load movement ability
	var movement_ability = loadout.get("movement_ability", "None")
	match movement_ability:
		"Double Jump":
			selected_ability = Ability.DOUBLE_JUMP
		"Dash":
			selected_ability = Ability.DASH
		_:
			selected_ability = Ability.NONE

	# Load tactical ability
	var tactical_ability = loadout.get("tactical_ability", "None")
	match tactical_ability:
		"Stim", "Speed Boost":  # Handle both old and new names
			selected_tactical = TacticalAbility.STIM
		"Phase":
			selected_tactical = TacticalAbility.PHASE
		_:
			selected_tactical = TacticalAbility.NONE

	# Mark abilities as selected (no menu needed)
	movement_ability_selected = true
	tactical_ability_selected = true
	abilities_selected = true

func _connect_signals():
	"""Connect all UI and area signals"""
	# Pickup area signals
	pickup_area.body_entered.connect(_on_pickup_area_entered)
	pickup_area.body_exited.connect(_on_pickup_area_exited)

	# Inventory drop buttons
	inventory_panel.get_node("VBoxContainer/Primary1/DropButton").pressed.connect(_on_drop_slot_0)
	inventory_panel.get_node("VBoxContainer/Primary2/DropButton").pressed.connect(_on_drop_slot_1)
	inventory_panel.get_node("VBoxContainer/Secondary/DropButton").pressed.connect(_on_drop_slot_2)

	# Movement ability buttons
	ability_menu.get_node("VBoxContainer/NoneButton").pressed.connect(_on_ability_selected.bind(Ability.NONE))
	ability_menu.get_node("VBoxContainer/DoubleJumpButton").pressed.connect(_on_ability_selected.bind(Ability.DOUBLE_JUMP))
	ability_menu.get_node("VBoxContainer/DashButton").pressed.connect(_on_ability_selected.bind(Ability.DASH))

	# Tactical ability buttons
	ability_menu.get_node("VBoxContainer/TacticalNoneButton").pressed.connect(_on_tactical_selected.bind(TacticalAbility.NONE))
	ability_menu.get_node("VBoxContainer/SpeedBoostButton").pressed.connect(_on_tactical_selected.bind(TacticalAbility.STIM))

	# Weapon table menu buttons - organized by tabs
	# Assault Rifles tab
	weapon_table_menu.get_node("VBoxContainer/TabContainer/Assault Rifles/VBoxContainer/AR15Button").pressed.connect(_on_weapon_table_select.bind("ar15"))
	weapon_table_menu.get_node("VBoxContainer/TabContainer/Assault Rifles/VBoxContainer/AK47Button").pressed.connect(_on_weapon_table_select.bind("ak47"))
	weapon_table_menu.get_node("VBoxContainer/TabContainer/Assault Rifles/VBoxContainer/M4A1Button").pressed.connect(_on_weapon_table_select.bind("m4a1"))
	weapon_table_menu.get_node("VBoxContainer/TabContainer/Assault Rifles/VBoxContainer/SCARButton").pressed.connect(_on_weapon_table_select.bind("scar"))
	weapon_table_menu.get_node("VBoxContainer/TabContainer/Assault Rifles/VBoxContainer/G36Button").pressed.connect(_on_weapon_table_select.bind("g36"))

	# SMGs tab
	weapon_table_menu.get_node("VBoxContainer/TabContainer/SMGs/VBoxContainer/SMGButton").pressed.connect(_on_weapon_table_select.bind("smg"))

	# Shotguns tab
	weapon_table_menu.get_node("VBoxContainer/TabContainer/Shotguns/VBoxContainer/ShotgunButton").pressed.connect(_on_weapon_table_select.bind("shotgun"))

	# Snipers tab
	weapon_table_menu.get_node("VBoxContainer/TabContainer/Snipers/VBoxContainer/SniperButton").pressed.connect(_on_weapon_table_select.bind("sniper"))

	# Pistols tab
	weapon_table_menu.get_node("VBoxContainer/TabContainer/Pistols/VBoxContainer/PistolButton").pressed.connect(_on_weapon_table_select.bind("pistol"))

	# Close button
	weapon_table_menu.get_node("VBoxContainer/CloseButton").pressed.connect(_close_weapon_table_menu)

##############################################################################
# INPUT HANDLING
##############################################################################

func _input(event):
	# Only process input for local player
	if not is_local_player:
		return

	# Mouse look (only when not in inventory or weapon table menu)
	if event is InputEventMouseMotion and not inventory_open and not weapon_table_open:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		camera.rotation.x = clamp(camera.rotation.x, -PI/2, PI/2)

	# ESC to close weapon table menu
	if event.is_action_pressed("ui_cancel"):
		if weapon_table_open:
			_close_weapon_table_menu()
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# F5 to restart game (for testing)
	if event is InputEventKey and event.pressed and event.keycode == KEY_F5:
		print("Restarting game...")
		get_tree().change_scene_to_file("res://network_menu.tscn")

	# Weapon switching
	if event.is_action_pressed("weapon_1"): switch_weapon(0)
	elif event.is_action_pressed("weapon_2"): switch_weapon(1)
	elif event.is_action_pressed("weapon_3"): switch_weapon(2)

	# Weapon management
	if event.is_action_pressed("drop_weapon"): drop_current_weapon()
	if event.is_action_pressed("pickup_weapon"): pickup_nearest_weapon()

	# UI toggles
	if event.is_action_pressed("toggle_inventory"): toggle_inventory()

	# Tactical ability
	if event.is_action_pressed("tactical_ability"):
		use_tactical_ability()

	# Debug: Test damage system (K key)
	if event is InputEventKey and event.pressed and event.keycode == KEY_K:
		take_damage(25.0)  # Test with 25 damage

##############################################################################
# PHYSICS & MOVEMENT STATE MACHINE
##############################################################################

func _process(delta):
	"""Handle visual updates and network time"""
	# Update network time for all players
	network_time += delta

	if not is_local_player:
		# Update remote player visual stance
		_update_remote_player_visuals(delta)

func _physics_process(delta):
	# Handle death
	if is_dead:
		if is_local_player:
			_handle_respawn_timer(delta)
		return

	# Each client processes their own player's movement locally (for responsiveness)
	if is_local_player:
		_process_player_movement(delta)

		# Broadcast position to all other clients periodically
		position_sync_timer += delta
		if position_sync_timer >= POSITION_SYNC_RATE:
			position_sync_timer = 0.0
			# Each client broadcasts their player's position to everyone
			_sync_position.rpc(global_position, rotation.y, velocity)
	else:
		# Remote players: interpolate to synced position
		_interpolate_to_server_position(delta)

func _process_player_movement(delta):
	"""Core movement processing"""
	# Update timers
	_update_timers(delta)

	# Update hitmarker fade (local player only)
	if is_local_player:
		_update_hitmarker(delta)

	# Apply gravity
	_apply_gravity(delta)

	# Update movement state machine
	_update_movement_state(delta)

	# Handle sprint and stamina
	_handle_sprint_and_stamina(delta)

	# Handle camera FOV (local player only)
	if is_local_player:
		_update_camera_fov(delta)

	# Process movement
	_process_movement(delta)

	# Update stance
	_update_stance(delta)

	# Apply movement
	move_and_slide()

	# Update ability cooldowns
	_update_ability_cooldowns(delta)

	# Update HUD (local player only)
	if is_local_player:
		_update_hud(delta)

	# Check if fell off map
	if global_position.y < DEATH_HEIGHT:
		if not is_dead:
			_on_player_death()

func _update_timers(delta):
	"""Update all time-based counters"""
	time_since_last_jump += delta

	# Reset jump fatigue after recovery time
	if time_since_last_jump >= JUMP_RECOVERY_TIME:
		consecutive_jumps = 0

	# Update dash timer if dashing
	if movement_state == MovementState.DASHING:
		dash_timer += delta

	# Update damage timer and regenerate shield
	time_since_damage += delta
	if time_since_damage >= SHIELD_REGEN_DELAY and current_shield < MAX_SHIELD:
		recharge_shield(SHIELD_REGEN_RATE * delta)

func _apply_gravity(delta):
	"""Apply gravity when not on ground, with fall multiplier"""
	if not is_on_floor():
		var applied_gravity = GRAVITY
		# Apply extra gravity when falling for better feel
		if velocity.y < 0:
			applied_gravity *= FALL_GRAVITY_MULTIPLIER
		velocity.y -= applied_gravity * delta

func _update_movement_state(delta):
	"""
	Movement state machine - determines current movement state based on
	conditions and handles state transitions
	"""
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var horizontal_speed = Vector3(velocity.x, 0, velocity.z).length()

	# State transitions (priority order matters!)

	# 1. DASHING state (highest priority - overrides everything)
	if movement_state == MovementState.DASHING:
		if dash_timer >= DASH_DURATION:
			# Dash complete, transition to airborne
			dash_timer = 0.0
			movement_state = MovementState.AIRBORNE
		# Stay in DASHING state until duration ends
		return

	# 2. DIVING state (dolphin dive in progress)
	if movement_state == MovementState.DIVING:
		if is_on_floor():
			# Land from dive, go prone
			movement_state = MovementState.PRONE
		# Stay in DIVING state until we land
		return

	# 3. AIRBORNE state (in the air)
	if not is_on_floor():
		# Reset ability when landing
		if movement_state != MovementState.AIRBORNE:
			movement_state = MovementState.AIRBORNE

		# Handle jump and ability activation
		_handle_jump_and_abilities()
		return

	# Reset ability flag when grounded
	ability_used = false

	# 4. SLIDING state (fast crouch slide)
	if movement_state == MovementState.SLIDING:
		# Check if we should exit slide
		if horizontal_speed < SLIDE_SPEED_THRESHOLD:
			# Transition based on crouch input
			if Input.is_action_pressed("crouch"):
				movement_state = MovementState.CROUCHING
			elif _check_ceiling():
				movement_state = MovementState.CROUCHING  # Forced crouch
			else:
				movement_state = MovementState.GROUNDED
		elif Input.is_action_just_pressed("jump"):
			# Jump out of slide
			movement_state = MovementState.GROUNDED
		return

	# 5. PRONE state (lying down)
	if movement_state == MovementState.PRONE:
		# Exit prone
		if Input.is_action_just_pressed("prone"):
			if _check_ceiling():
				movement_state = MovementState.CROUCHING
			else:
				movement_state = MovementState.GROUNDED
		return

	# 6. CROUCHING state
	if movement_state == MovementState.CROUCHING:
		# Release crouch (if no ceiling)
		if not Input.is_action_pressed("crouch") and not _check_ceiling():
			movement_state = MovementState.GROUNDED
		return

	# 7. GROUNDED state - handle transitions to other states

	# Check for dolphin dive (sprint + prone)
	if Input.is_action_just_pressed("prone"):
		if is_sprinting:
			_initiate_dolphin_dive()
			return
		else:
			movement_state = MovementState.PRONE
			return

	# Check for slide (fast crouch)
	if Input.is_action_just_pressed("crouch"):
		if horizontal_speed >= SLIDE_SPEED_THRESHOLD:
			movement_state = MovementState.SLIDING
		else:
			movement_state = MovementState.CROUCHING
		return

	# Check for jump (bunny hopping - hold space to keep jumping)
	if Input.is_action_pressed("jump"):
		_perform_ground_jump()
		return

	# Default to grounded
	if movement_state != MovementState.GROUNDED:
		movement_state = MovementState.GROUNDED

func _handle_jump_and_abilities():
	"""Handle jump input while airborne to activate movement abilities"""
	if not Input.is_action_just_pressed("jump"):
		return

	# Don't allow ability if already used
	if ability_used:
		return

	# Activate selected ability
	if selected_ability == Ability.DOUBLE_JUMP:
		_activate_double_jump()
	elif selected_ability == Ability.DASH:
		_activate_dash()

func _perform_ground_jump():
	"""Perform a normal jump from the ground"""
	# Can't jump while prone or diving
	if movement_state == MovementState.PRONE or movement_state == MovementState.DIVING:
		return

	# Exit slide when jumping
	if movement_state == MovementState.SLIDING:
		movement_state = MovementState.GROUNDED

	# Calculate jump height with fatigue
	var fatigue_multiplier = 1.0
	if consecutive_jumps >= JUMP_FATIGUE_THRESHOLD:
		var excess_jumps = consecutive_jumps - JUMP_FATIGUE_THRESHOLD
		fatigue_multiplier = max(0.3, 1.0 - (excess_jumps * JUMP_FATIGUE_PENALTY))

	# Apply jump
	velocity.y = JUMP_VELOCITY * fatigue_multiplier
	consecutive_jumps += 1
	time_since_last_jump = 0.0
	movement_state = MovementState.AIRBORNE

func _activate_double_jump():
	"""Activate double jump ability with directional control"""
	# Apply upward velocity
	velocity.y = DOUBLE_JUMP_HEIGHT

	# Add horizontal velocity based on input
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input_dir.length() > 0:
		var redirect_dir = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		velocity.x += redirect_dir.x * DOUBLE_JUMP_REDIRECT_STRENGTH
		velocity.z += redirect_dir.z * DOUBLE_JUMP_REDIRECT_STRENGTH

	ability_used = true

func _activate_dash():
	"""Activate dash ability in movement direction"""
	# Check cooldown
	if dash_cooldown_timer > 0.0:
		return

	# Get movement direction
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input_dir.length() == 0:
		return  # Need to be moving to dash

	# Calculate dash direction in world space
	var dash_dir = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	# Enter DASHING state
	movement_state = MovementState.DASHING
	dash_timer = 0.0
	dash_direction = dash_dir
	dash_cooldown_timer = DASH_COOLDOWN
	ability_used = true

func _initiate_dolphin_dive():
	"""Start a dolphin dive (sprint + prone while running)"""
	movement_state = MovementState.DIVING
	is_sprinting = false
	is_tactical_sprinting = false

	# Apply forward and upward velocity
	var dive_direction = -transform.basis.z
	velocity.x = dive_direction.x * DIVE_FORWARD_SPEED
	velocity.z = dive_direction.z * DIVE_FORWARD_SPEED
	velocity.y = DIVE_UP_SPEED

func _handle_sprint_and_stamina(delta):
	"""
	Handle sprint input and stamina system
	Sprint has 3 states: normal walk, sprint, tactical sprint
	"""
	# Check if player wants to sprint
	var wants_to_sprint = (
		Input.is_action_pressed("sprint") and
		Input.is_action_pressed("move_forward") and
		movement_state == MovementState.GROUNDED  # Can only sprint when grounded
	)

	# Reset tactical sprint ability when sprint is first pressed
	if Input.is_action_just_pressed("sprint"):
		can_tactical_sprint = true

	# Update sprint state
	if wants_to_sprint:
		is_sprinting = true

		# Check if weapon is reloading (blocks tactical sprint)
		var is_reloading = false
		if weapons[current_weapon_index] != null:
			var current_weapon = weapons[current_weapon_index]
			if current_weapon.get("is_reloading") != null:
				is_reloading = current_weapon.is_reloading

		# Tactical sprint requires stamina and not reloading
		if stamina >= MIN_SPRINT_STAMINA and can_tactical_sprint and not is_reloading:
			is_tactical_sprinting = true
		else:
			is_tactical_sprinting = false
			if not is_reloading:
				can_tactical_sprint = false
	else:
		is_sprinting = false
		is_tactical_sprinting = false
		can_tactical_sprint = true

	# Stamina drain and regen
	if is_tactical_sprinting:
		# Drain stamina
		stamina = max(0, stamina - STAMINA_DRAIN_RATE * delta)
		time_since_sprint = 0.0

		# Check if stamina depleted
		if stamina < MIN_SPRINT_STAMINA:
			can_tactical_sprint = false
	else:
		# Regenerate stamina after delay
		time_since_sprint += delta
		if time_since_sprint >= STAMINA_REGEN_DELAY:
			stamina = min(MAX_STAMINA, stamina + STAMINA_REGEN_RATE * delta)
			if stamina >= MAX_STAMINA:
				can_tactical_sprint = true

	# Update stamina bar
	stamina_bar.value = stamina

func _update_camera_fov(delta):
	"""Update camera field of view based on movement state"""
	var target_fov = NORMAL_FOV

	# Priority order for FOV
	if is_tactical_sprinting:
		target_fov = TACTICAL_SPRINT_FOV
	elif movement_state == MovementState.SLIDING:
		target_fov = SLIDE_FOV
	elif is_sprinting:
		target_fov = SPRINT_FOV

	# Smooth transition
	camera.fov = lerp(camera.fov, target_fov, FOV_TRANSITION_SPEED * delta)

func _process_movement(delta):
	"""
	Process horizontal movement based on current state
	Handles acceleration, deceleration, and state-specific movement
	"""
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")

	# DASHING state - override with dash velocity
	if movement_state == MovementState.DASHING:
		velocity.x = dash_direction.x * DASH_SPEED
		velocity.z = dash_direction.z * DASH_SPEED
		return

	# SLIDING state - apply friction
	if movement_state == MovementState.SLIDING:
		var slide_vel = Vector3(velocity.x, 0, velocity.z)
		var slide_speed = slide_vel.length()

		if slide_speed > 0:
			var slide_dir = slide_vel.normalized()
			var friction = SLIDE_FRICTION

			# Reduce friction during stim (longer slides)
			if stim_active:
				friction *= STIM_SLIDE_FRICTION_MULTIPLIER

			var new_speed = max(0, slide_speed - friction * delta)
			velocity.x = slide_dir.x * new_speed
			velocity.z = slide_dir.z * new_speed
		return

	# All other states - normal movement with acceleration

	# Determine target speed based on state
	var current_speed = _get_movement_speed()

	# Apply stim speed multiplier
	if stim_active:
		current_speed *= STIM_SPEED_MULTIPLIER

	# Apply phase speed multiplier
	if phase_active:
		current_speed *= PHASE_SPEED_MULTIPLIER

	# Air control (reduced acceleration/deceleration in air)
	var accel = ACCELERATION if is_on_floor() else ACCELERATION * AIR_CONTROL
	var friction = DECELERATION if is_on_floor() else DECELERATION * AIR_CONTROL

	# Current horizontal velocity
	var current_vel = Vector3(velocity.x, 0, velocity.z)

	# Apply movement or friction
	if input_dir.length() > 0:
		# Accelerate toward target velocity
		var wish_dir = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		var target_vel = wish_dir * current_speed
		var new_vel = current_vel.lerp(target_vel, accel * delta)
		velocity.x = new_vel.x
		velocity.z = new_vel.z
	else:
		# Decelerate to zero
		current_vel = current_vel.move_toward(Vector3.ZERO, friction * delta)
		velocity.x = current_vel.x
		velocity.z = current_vel.z

func _get_movement_speed() -> float:
	"""Get current movement speed based on state"""
	match movement_state:
		MovementState.PRONE:
			return PRONE_SPEED
		MovementState.CROUCHING:
			return CROUCH_SPEED
		_:
			# GROUNDED or AIRBORNE
			if is_tactical_sprinting:
				return TACTICAL_SPRINT_SPEED
			elif is_sprinting:
				return SPRINT_SPEED
			else:
				return SPEED

func _update_stance(delta):
	"""
	Update player collision height and camera position based on movement state
	Smoothly transitions between standing, crouching, and prone
	"""
	var target_height = NORMAL_HEIGHT
	var target_camera_y = NORMAL_CAMERA_Y

	# Determine target based on state
	match movement_state:
		MovementState.PRONE, MovementState.DIVING:
			target_height = PRONE_HEIGHT
			target_camera_y = PRONE_CAMERA_Y
		MovementState.CROUCHING, MovementState.SLIDING:
			target_height = CROUCH_HEIGHT
			target_camera_y = CROUCH_CAMERA_Y

	# Get collision shape
	var shape = collision_shape.shape as CapsuleShape3D
	if not shape:
		return

	# Use slower transition speed for prone
	var transition_speed = CROUCH_TRANSITION_SPEED
	if abs(shape.height - PRONE_HEIGHT) < 0.3 or abs(target_height - PRONE_HEIGHT) < 0.1:
		transition_speed = PRONE_TRANSITION_SPEED

	# For local player: update collision and camera
	if is_local_player:
		# Smoothly transition collision shape
		var old_height = shape.height
		shape.height = lerp(shape.height, target_height, transition_speed * delta)
		camera.position.y = lerp(camera.position.y, target_camera_y, transition_speed * delta)

		# Tell other players about stance changes
		if abs(old_height - shape.height) > 0.01:
			_sync_stance.rpc(shape.height)
	else:
		# For remote players: update visual mesh only
		var mesh = $PlayerMesh.mesh as CapsuleMesh
		if mesh:
			mesh.height = lerp(mesh.height, network_stance_height, transition_speed * delta)

func _check_ceiling() -> bool:
	"""Check if there's a ceiling above preventing standing up"""
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(
		global_position,
		global_position + Vector3.UP * NORMAL_HEIGHT
	)
	query.exclude = [self]
	var result = space_state.intersect_ray(query)
	return result.size() > 0

func _update_remote_player_visuals(delta):
	"""Update visual representation of remote players"""
	# Update stance height for remote player mesh
	var mesh = $PlayerMesh.mesh as CapsuleMesh
	if mesh:
		var transition_speed = CROUCH_TRANSITION_SPEED
		if abs(mesh.height - PRONE_HEIGHT) < 0.3 or abs(network_stance_height - PRONE_HEIGHT) < 0.1:
			transition_speed = PRONE_TRANSITION_SPEED
		mesh.height = lerp(mesh.height, network_stance_height, transition_speed * delta)

##############################################################################
# ABILITY SYSTEM
##############################################################################

func _update_ability_cooldowns(delta):
	"""Update cooldown timers for all abilities"""
	# Dash cooldown
	if dash_cooldown_timer > 0.0:
		dash_cooldown_timer = max(0.0, dash_cooldown_timer - delta)

	# Stim cooldown
	if stim_cooldown > 0.0:
		stim_cooldown = max(0.0, stim_cooldown - delta)

	# Stim activation (countdown before activating)
	if stim_activating:
		stim_activation_timer -= delta
		if stim_activation_timer <= 0.0:
			# Activation complete - activate stim
			stim_activating = false
			stim_active = true
			stim_timer = STIM_DURATION
			stim_healing = true

	# Stim duration and effects
	if stim_active:
		stim_timer = max(0.0, stim_timer - delta)

		# Heal health if not interrupted by damage
		if stim_healing and current_health < MAX_HEALTH:
			heal(STIM_HEAL_RATE * delta)

		# Check if stim expired
		if stim_timer == 0.0:
			stim_active = false
			stim_healing = false
			stim_cooldown = STIM_COOLDOWN

	# Update stim indicator
	stim_indicator.visible = stim_active or stim_activating

	# Phase cooldown
	if phase_cooldown > 0.0:
		phase_cooldown = max(0.0, phase_cooldown - delta)

	# Phase activation (countdown before activating)
	if phase_activating:
		phase_activation_timer -= delta
		if phase_activation_timer <= 0.0:
			# Activation complete - activate phase
			phase_activating = false
			phase_active = true
			phase_timer = PHASE_DURATION
			_set_phase_visual(true)
			# Sync to other players
			_sync_phase_active.rpc(true)

	# Phase duration
	if phase_active:
		phase_timer = max(0.0, phase_timer - delta)

		# Check if phase expired - enter deactivation
		if phase_timer == 0.0:
			phase_active = false
			phase_deactivating = true
			phase_deactivation_timer = PHASE_DEACTIVATION_TIME
			_set_phase_visual(false)  # Become visible
			# Sync to other players
			_sync_phase_deactivate.rpc()

	# Phase deactivation (vulnerable but can't shoot)
	if phase_deactivating:
		phase_deactivation_timer = max(0.0, phase_deactivation_timer - delta)

		# Check if deactivation complete
		if phase_deactivation_timer == 0.0:
			phase_deactivating = false
			phase_cooldown = PHASE_COOLDOWN
			# Sync to other players
			_sync_phase_end.rpc()

func use_tactical_ability():
	"""Activate the selected tactical ability (Q key)"""
	if selected_tactical == TacticalAbility.STIM:
		# Check cooldown and not already activating/active
		if stim_cooldown <= 0.0 and not stim_activating and not stim_active:
			# Start activation sequence
			stim_activating = true
			stim_activation_timer = STIM_ACTIVATION_TIME
			# Sync to other players
			_sync_stim_start.rpc()

	elif selected_tactical == TacticalAbility.PHASE:
		# Check cooldown and not already activating/active
		if phase_cooldown <= 0.0 and not phase_activating and not phase_active:
			# Start activation sequence
			phase_activating = true
			phase_activation_timer = PHASE_ACTIVATION_TIME
			# Sync to other players
			_sync_phase_start.rpc()

func _on_ability_selected(ability: Ability):
	"""Called when player selects a movement ability from the menu"""
	selected_ability = ability
	movement_ability_selected = true
	print("Selected movement ability: ", Ability.keys()[ability])
	_check_abilities_complete()

func _on_tactical_selected(tactical: TacticalAbility):
	"""Called when player selects a tactical ability from the menu"""
	selected_tactical = tactical
	tactical_ability_selected = true
	print("Selected tactical ability: ", TacticalAbility.keys()[tactical])
	_check_abilities_complete()

func _check_abilities_complete():
	"""Close ability menu when both abilities have been selected"""
	if movement_ability_selected and tactical_ability_selected:
		if not abilities_selected:
			abilities_selected = true
			ability_menu.visible = false
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _set_phase_visual(enabled: bool):
	"""Set visual transparency for phase ability"""
	# Set transparency for remote players (mesh)
	var mesh_instance = $PlayerMesh
	if mesh_instance:
		var material = mesh_instance.get_active_material(0)
		if not material:
			# Create a new material if one doesn't exist
			material = StandardMaterial3D.new()
			mesh_instance.set_surface_override_material(0, material)

		if enabled:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.albedo_color.a = PHASE_TRANSPARENCY
		else:
			material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			material.albedo_color.a = 1.0

func can_use_weapons() -> bool:
	"""Check if player can currently use weapons"""
	# Can't shoot while phasing (activating, active, or deactivating)
	if phase_activating or phase_active or phase_deactivating:
		return false
	return true

##############################################################################
# HUD & UI
##############################################################################

func _update_hud(delta):
	"""Update all HUD elements"""
	_update_ability_hud()
	_update_crosshair(delta)

func _update_ability_hud():
	"""Update ability cooldown labels"""
	# Movement ability HUD
	if ability_cooldown_label:
		if selected_ability == Ability.DASH:
			if dash_cooldown_timer > 0.0:
				ability_cooldown_label.text = "Dash: %.1fs" % dash_cooldown_timer
			else:
				ability_cooldown_label.text = "Dash: Ready"
		elif selected_ability == Ability.DOUBLE_JUMP:
			if ability_used:
				ability_cooldown_label.text = "Double Jump: Used"
			else:
				ability_cooldown_label.text = "Double Jump: Ready"
		else:
			ability_cooldown_label.text = ""

	# Tactical ability HUD
	if tactical_cooldown_label:
		if selected_tactical == TacticalAbility.STIM:
			if stim_activating:
				tactical_cooldown_label.text = "Stim: Activating..."
			elif stim_active:
				tactical_cooldown_label.text = "Stim: Active (%.1fs)" % stim_timer
			elif stim_cooldown > 0.0:
				tactical_cooldown_label.text = "Stim: %.1fs" % stim_cooldown
			else:
				tactical_cooldown_label.text = "Stim: Ready"
		elif selected_tactical == TacticalAbility.PHASE:
			if phase_activating:
				tactical_cooldown_label.text = "Phase: Activating... (%.1fs)" % phase_activation_timer
			elif phase_active:
				tactical_cooldown_label.text = "Phase: Active (%.1fs)" % phase_timer
			elif phase_deactivating:
				tactical_cooldown_label.text = "Phase: Deactivating... (%.1fs)" % phase_deactivation_timer
			elif phase_cooldown > 0.0:
				tactical_cooldown_label.text = "Phase: %.1fs" % phase_cooldown
			else:
				tactical_cooldown_label.text = "Phase: Ready"
		else:
			tactical_cooldown_label.text = ""

func _update_crosshair(delta):
	"""Update dynamic crosshair based on weapon spread"""
	if not crosshair_top or not crosshair_bottom or not crosshair_left or not crosshair_right or not crosshair_center:
		return

	# Show only dot when aiming down sights
	if weapons[current_weapon_index] != null:
		var current_weapon = weapons[current_weapon_index]
		if current_weapon.get("is_aiming") == true:
			# Hide the four lines, show only the center dot
			crosshair_top.visible = false
			crosshair_bottom.visible = false
			crosshair_left.visible = false
			crosshair_right.visible = false
			crosshair_center.visible = true
			return
		else:
			# Show the four lines, hide the center dot
			crosshair_top.visible = true
			crosshair_bottom.visible = true
			crosshair_left.visible = true
			crosshair_right.visible = true
			crosshair_center.visible = false

	var gap = 2.0  # Base gap from center
	var line_length = 8.0  # Length of each line

	# Get current weapon's spread and add to gap
	if weapons[current_weapon_index] != null:
		var current_weapon = weapons[current_weapon_index]
		if current_weapon.has_method("get_total_spread"):
			var weapon_spread = current_weapon.get_total_spread()
			# Scale spread to pixels (multiply by factor for visibility)
			gap += weapon_spread * 500.0

	# Smooth transition
	var current_gap = -crosshair_top.offset_bottom
	var new_gap = lerp(current_gap, gap, 20.0 * delta)

	# Update crosshair line positions
	crosshair_top.offset_top = -(new_gap + line_length)
	crosshair_top.offset_bottom = -new_gap

	crosshair_bottom.offset_top = new_gap
	crosshair_bottom.offset_bottom = new_gap + line_length

	crosshair_left.offset_left = -(new_gap + line_length)
	crosshair_left.offset_right = -new_gap

	crosshair_right.offset_left = new_gap
	crosshair_right.offset_right = new_gap + line_length

func get_base_fov() -> float:
	"""Get base FOV for weapon ADS system"""
	if is_tactical_sprinting:
		return TACTICAL_SPRINT_FOV
	elif movement_state == MovementState.SLIDING:
		return SLIDE_FOV
	elif is_sprinting:
		return SPRINT_FOV
	else:
		return NORMAL_FOV

func toggle_inventory():
	"""Toggle inventory panel visibility"""
	inventory_open = !inventory_open
	inventory_panel.visible = inventory_open

	# Toggle mouse mode
	if inventory_open:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_update_inventory_ui()
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _update_inventory_ui():
	"""Update inventory panel with current weapon info"""
	# Update Primary 1 slot
	var primary1_label = inventory_panel.get_node("VBoxContainer/Primary1/WeaponName")
	_update_weapon_slot_ui(primary1_label, 0)

	# Update Primary 2 slot
	var primary2_label = inventory_panel.get_node("VBoxContainer/Primary2/WeaponName")
	_update_weapon_slot_ui(primary2_label, 1)

	# Update Secondary slot
	var secondary_label = inventory_panel.get_node("VBoxContainer/Secondary/WeaponName")
	_update_weapon_slot_ui(secondary_label, 2)

func _update_weapon_slot_ui(label: Label, slot: int):
	"""Helper to update a weapon slot UI label"""
	if weapons[slot] != null:
		var weapon_name = weapons[slot].get("WEAPON_NAME") if weapons[slot].get("WEAPON_NAME") != null else "Unknown"
		var ammo = ""
		if weapons[slot].get("current_ammo") != null and weapons[slot].get("MAX_AMMO") != null:
			ammo = " (%d/%d)" % [weapons[slot].current_ammo, weapons[slot].MAX_AMMO]
		label.text = weapon_name + ammo
	else:
		label.text = "Empty"

##############################################################################
# WEAPON MANAGEMENT
##############################################################################

func switch_weapon(weapon_index: int):
	"""Switch to weapon in specified slot"""
	# Validate slot
	if weapon_index < 0 or weapon_index >= weapons.size():
		return

	# Check if weapon exists in slot
	if weapons[weapon_index] == null:
		return

	# Hide current weapon
	if current_weapon_index >= 0 and current_weapon_index < weapons.size():
		if weapons[current_weapon_index] != null:
			weapons[current_weapon_index].visible = false

	# Show new weapon
	current_weapon_index = weapon_index
	weapons[current_weapon_index].visible = true

	# Tell other players about weapon switch (only for local player)
	if is_local_player:
		_sync_weapon_switch.rpc(weapon_index)

func drop_current_weapon():
	"""Drop currently equipped weapon into the world"""
	# Can't drop if no weapon equipped
	if weapons[current_weapon_index] == null:
		return

	var current_weapon = weapons[current_weapon_index]

	# Get weapon data
	var weapon_type = get_weapon_type_from_name(current_weapon.name)
	var ammo = 0
	if current_weapon.get("current_ammo") != null:
		ammo = current_weapon.current_ammo

	# Create pickup in world
	var pickup = weapon_pickup_scene.instantiate()
	get_parent().add_child(pickup)

	# Position in front of camera
	var look_direction = -camera.global_transform.basis.z
	pickup.global_position = camera.global_position + look_direction * 2.0
	pickup.set_weapon_data(weapon_type, ammo)
	pickup.linear_velocity = look_direction * 8.0

	# Remove weapon from inventory
	current_weapon.queue_free()
	weapons[current_weapon_index] = null

	# Switch to next available weapon
	_find_next_available_weapon()

	# Update UI if open
	if inventory_open:
		_update_inventory_ui()

func pickup_nearest_weapon():
	"""Pick up weapon that player is looking at"""
	# Check if raycast is hitting a weapon pickup
	if not pickup_raycast.is_colliding():
		return

	var collider = pickup_raycast.get_collider()
	if not collider or not (collider.is_in_group("weapon_pickup") or collider.has_method("get_weapon_type")):
		return

	var pickup_weapon = collider
	var weapon_type = pickup_weapon.get_weapon_type()
	var ammo = pickup_weapon.get_ammo()

	# Determine which slot to put it in
	var slot = _get_slot_for_weapon_type(weapon_type)

	# If slot already has a weapon, swap them
	if weapons[slot] != null:
		var current_weapon = weapons[slot]
		var current_weapon_type = get_weapon_type_from_name(current_weapon.name)
		var current_ammo = 0
		if current_weapon.get("current_ammo") != null:
			current_ammo = current_weapon.current_ammo

		# Update pickup with old weapon
		pickup_weapon.set_weapon_data(current_weapon_type, current_ammo)

		# Remove old weapon
		current_weapon.queue_free()
		weapons[slot] = null
	else:
		# No weapon in slot, remove pickup
		pickup_weapon.queue_free()
		if pickup_weapon in nearby_weapons:
			nearby_weapons.erase(pickup_weapon)

	# Create new weapon in slot
	_create_weapon_in_slot(slot, weapon_type, ammo)

	# Switch to picked up weapon
	switch_weapon(slot)

	# Update UI if open
	if inventory_open:
		_update_inventory_ui()

func drop_weapon_in_slot(slot: int):
	"""Drop weapon from specific inventory slot"""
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

	# Position and throw
	var look_direction = -camera.global_transform.basis.z
	pickup.global_position = camera.global_position + look_direction * 2.0
	pickup.set_weapon_data(weapon_type, ammo)
	pickup.linear_velocity = look_direction * 8.0

	# Remove weapon
	weapon.queue_free()
	weapons[slot] = null

	# Update UI if open
	if inventory_open:
		_update_inventory_ui()

func get_weapon_type_from_name(weapon_name: String) -> String:
	"""Convert weapon node name to weapon type string"""
	if "AR15" in weapon_name: return "ar15"
	elif "AK47" in weapon_name: return "ak47"
	elif "M4A1" in weapon_name: return "m4a1"
	elif "SCAR" in weapon_name: return "scar"
	elif "G36" in weapon_name: return "g36"
	elif "Shotgun" in weapon_name: return "shotgun"
	elif "SMG" in weapon_name: return "smg"
	elif "Sniper" in weapon_name: return "sniper"
	elif "Pistol" in weapon_name: return "pistol"
	elif "Knife" in weapon_name: return "knife"
	return "ar15"

func _get_slot_for_weapon_type(weapon_type: String) -> int:
	"""Determine which inventory slot a weapon type should go in"""
	# Primary weapons go to slot 0 or 1
	if weapon_type in ["ar15", "ak47", "m4a1", "scar", "g36", "shotgun", "smg", "sniper"]:
		return 0 if weapons[0] == null else 1
	elif weapon_type == "pistol":
		return 2
	return 0

func _create_weapon_in_slot(slot: int, weapon_type: String, ammo: int):
	"""Create a weapon instance and add to inventory slot"""
	var weapon_scene
	var weapon_name = ""

	# Map weapon type to scene and name
	match weapon_type:
		"ar15":
			weapon_scene = load("res://ar15.tscn")
			weapon_name = "AR15"
		"ak47":
			weapon_scene = load("res://ak47.tscn")
			weapon_name = "AK47"
		"m4a1":
			weapon_scene = load("res://m4a1.tscn")
			weapon_name = "M4A1"
		"scar":
			weapon_scene = load("res://scar.tscn")
			weapon_name = "SCAR"
		"g36":
			weapon_scene = load("res://g36.tscn")
			weapon_name = "G36"
		"shotgun":
			weapon_scene = load("res://shotgun.tscn")
			weapon_name = "Shotgun"
		"smg":
			weapon_scene = load("res://smg.tscn")
			weapon_name = "SMG"
		"sniper":
			weapon_scene = load("res://sniper.tscn")
			weapon_name = "Sniper"
		"pistol":
			weapon_scene = load("res://pistol.tscn")
			weapon_name = "Pistol"
		"knife":
			weapon_scene = load("res://knife.tscn")
			weapon_name = "Knife"

	# Instantiate and add to camera
	if weapon_scene:
		var weapon = weapon_scene.instantiate()
		weapon.name = weapon_name
		camera.add_child(weapon)
		if weapon.get("current_ammo") != null:
			weapon.current_ammo = ammo
		weapons[slot] = weapon

func _find_next_available_weapon():
	"""Find and switch to next available weapon after dropping current"""
	for i in range(3):
		if weapons[i] != null:
			switch_weapon(i)
			return

	# No weapons available
	current_weapon_index = -1

##############################################################################
# SIGNAL CALLBACKS
##############################################################################

func _on_pickup_area_entered(body):
	"""Called when a weapon pickup enters the pickup area"""
	if body.is_in_group("weapon_pickup") or body.has_method("get_weapon_type"):
		nearby_weapons.append(body)

func _on_pickup_area_exited(body):
	"""Called when a weapon pickup exits the pickup area"""
	if body in nearby_weapons:
		nearby_weapons.erase(body)

func _on_drop_slot_0():
	"""Drop weapon from primary slot 1"""
	if weapons[0] != null:
		drop_weapon_in_slot(0)

func _on_drop_slot_1():
	"""Drop weapon from primary slot 2"""
	if weapons[1] != null:
		drop_weapon_in_slot(1)

func _on_drop_slot_2():
	"""Drop weapon from secondary slot"""
	if weapons[2] != null:
		drop_weapon_in_slot(2)

##############################################################################
# WEAPON TABLE SYSTEM
##############################################################################

func open_weapon_table_menu():
	"""Open the weapon table menu - called by weapon table when player interacts"""
	weapon_table_open = true
	weapon_table_menu.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _close_weapon_table_menu():
	"""Close the weapon table menu"""
	weapon_table_open = false
	weapon_table_menu.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _on_weapon_table_select(weapon_type: String):
	"""Handle weapon selection from table"""
	# Determine which slot this weapon goes in
	var slot = _get_slot_for_weapon_type(weapon_type)

	# Remove existing weapon in that slot
	if weapons[slot] != null:
		weapons[slot].queue_free()
		weapons[slot] = null

	# Create new weapon with full ammo
	var max_ammo = _get_max_ammo_for_weapon(weapon_type)
	_create_weapon_in_slot(slot, weapon_type, max_ammo)

	# Switch to the new weapon
	switch_weapon(slot)

	# Close menu
	_close_weapon_table_menu()

func _get_max_ammo_for_weapon(weapon_type: String) -> int:
	"""Get the maximum ammo for a weapon type"""
	match weapon_type:
		"ar15": return 30
		"ak47": return 30
		"m4a1": return 30
		"scar": return 30
		"g36": return 30
		"shotgun": return 8
		"smg": return 30
		"sniper": return 5
		"pistol": return 15
		_: return 30

##############################################################################
# HEALTH SYSTEM
##############################################################################

func take_damage(amount: float):
	"""Apply damage to player - depletes shield first, then health"""
	if amount <= 0:
		return

	# Immune to damage while phasing (but NOT during deactivation)
	if phase_active:
		return

	# Reset damage timer for shield regeneration
	time_since_damage = 0.0

	# Interrupt stim healing (but keep other stim effects)
	if stim_active:
		stim_healing = false

	# Cancel stim activation if damaged during activation
	if stim_activating:
		stim_activating = false
		stim_activation_timer = 0.0
		# Sync cancellation to other players
		if is_local_player:
			_sync_stim_cancel.rpc()

	# Cancel phase activation if damaged during activation
	if phase_activating:
		phase_activating = false
		phase_activation_timer = 0.0
		# Sync cancellation to other players
		if is_local_player:
			_sync_phase_cancel.rpc()

	# Apply damage to shield first
	if current_shield > 0:
		var shield_damage = min(amount, current_shield)
		current_shield -= shield_damage
		amount -= shield_damage

	# Apply remaining damage to health
	if amount > 0:
		current_health -= amount
		current_health = max(0, current_health)

	# Update UI
	_update_health_ui()

	# Check for death
	if current_health <= 0:
		_on_player_death()

func heal(amount: float):
	"""Heal player health"""
	current_health = min(current_health + amount, MAX_HEALTH)
	_update_health_ui()

func recharge_shield(amount: float):
	"""Recharge shield"""
	current_shield = min(current_shield + amount, MAX_SHIELD)
	_update_health_ui()

func _update_health_ui():
	"""Update health and shield bars"""
	if health_bar:
		health_bar.value = (current_health / MAX_HEALTH) * 100.0
	if shield_bar:
		shield_bar.value = (current_shield / MAX_SHIELD) * 100.0

func _style_health_bars():
	"""Apply visual styling to health and shield bars"""
	# Create StyleBoxFlat for health bar (red)
	var health_style = StyleBoxFlat.new()
	health_style.bg_color = Color(0.8, 0.1, 0.1)  # Red
	health_bar.add_theme_stylebox_override("fill", health_style)

	# Create StyleBoxFlat for shield bar (cyan/blue)
	var shield_style = StyleBoxFlat.new()
	shield_style.bg_color = Color(0.2, 0.6, 1.0)  # Cyan blue
	shield_bar.add_theme_stylebox_override("fill", shield_style)

func _create_hitmarker():
	"""Create the hitmarker UI element - 4 diagonal lines forming an X"""
	var ui = $Camera3D/UI

	# Helper to create a diagonal line
	var create_line = func(offset_x: float, offset_y: float, rotation: float) -> ColorRect:
		var line = ColorRect.new()
		line.color = Color(1, 1, 1, 0)  # Start invisible
		line.size = Vector2(HITMARKER_LINE_LENGTH, HITMARKER_LINE_WIDTH)
		line.anchor_left = 0.5
		line.anchor_right = 0.5
		line.anchor_top = 0.5
		line.anchor_bottom = 0.5
		# Set pivot to center of the line for proper rotation
		line.pivot_offset = Vector2(HITMARKER_LINE_LENGTH / 2, HITMARKER_LINE_WIDTH / 2)
		line.position = Vector2(offset_x - HITMARKER_LINE_LENGTH / 2, offset_y - HITMARKER_LINE_WIDTH / 2)
		line.rotation_degrees = rotation
		ui.add_child(line)
		return line

	# Create 4 lines forming an X
	# Top-right diagonal (goes from center to upper-right)
	hitmarker_top_right = create_line.call(HITMARKER_OFFSET, -HITMARKER_OFFSET, -45)

	# Bottom-right diagonal (goes from center to lower-right)
	hitmarker_bottom_right = create_line.call(HITMARKER_OFFSET, HITMARKER_OFFSET, 45)

	# Top-left diagonal (goes from center to upper-left)
	hitmarker_top_left = create_line.call(-HITMARKER_OFFSET, -HITMARKER_OFFSET, 45)

	# Bottom-left diagonal (goes from center to lower-left)
	hitmarker_bottom_left = create_line.call(-HITMARKER_OFFSET, HITMARKER_OFFSET, -45)

func _create_hitmarker_audio():
	"""Create audio players for hitmarker sounds (local only)"""
	# Regular hit sound
	hitmarker_sound = AudioStreamPlayer.new()
	hitmarker_sound.stream = load("res://sounds/hit_marker.wav")
	hitmarker_sound.bus = "Master"
	add_child(hitmarker_sound)

	# Shield break sound
	shield_break_sound = AudioStreamPlayer.new()
	shield_break_sound.stream = load("res://sounds/shield_break.wav")
	shield_break_sound.bus = "Master"
	add_child(shield_break_sound)

	# Kill sound
	kill_sound = AudioStreamPlayer.new()
	kill_sound.stream = load("res://sounds/kill.wav")
	kill_sound.bus = "Master"
	add_child(kill_sound)

func show_hitmarker(hit_type: String):
	"""Show hitmarker with color based on damage type"""
	print(">>> show_hitmarker called with type: ", hit_type)
	print("    hitmarker_top_right exists: ", hitmarker_top_right != null)
	print("    is_local_player: ", is_local_player)

	if not hitmarker_top_right or not is_local_player:
		print("    SKIP: Missing hitmarker or not local player")
		return

	# Set color based on hit_type
	var hit_color: Color
	match hit_type:
		"shield_break":  # Shield broke (blue + shield break sound)
			hit_color = Color(0.3, 0.7, 1.0, 1.0)
			if shield_break_sound:
				shield_break_sound.play()
		"shield":  # Hit shield (not breaking) (blue + regular sound)
			hit_color = Color(0.3, 0.7, 1.0, 1.0)
			if hitmarker_sound:
				hitmarker_sound.play()
		"health":  # Hit health directly (white + regular sound)
			hit_color = Color(1.0, 1.0, 1.0, 1.0)
			if hitmarker_sound:
				hitmarker_sound.play()
		"kill":    # Kill (red + kill sound)
			hit_color = Color(1.0, 0.2, 0.2, 1.0)
			if kill_sound:
				kill_sound.play()
		_:
			hit_color = Color(1.0, 1.0, 1.0, 1.0)
			if hitmarker_sound:
				hitmarker_sound.play()

	# Apply color to all 4 lines
	hitmarker_top_right.color = hit_color
	hitmarker_bottom_right.color = hit_color
	hitmarker_top_left.color = hit_color
	hitmarker_bottom_left.color = hit_color

	# Reset timer
	hitmarker_timer = HITMARKER_DURATION

	print("    Hitmarker displayed! Color: ", hit_color, " Timer: ", hitmarker_timer)

func _update_hitmarker(delta):
	"""Hide hitmarker after duration expires"""
	if not hitmarker_top_right:
		return

	if hitmarker_timer > 0:
		hitmarker_timer -= delta
		# Instantly hide when timer expires
		if hitmarker_timer <= 0:
			hitmarker_top_right.color.a = 0
			hitmarker_bottom_right.color.a = 0
			hitmarker_top_left.color.a = 0
			hitmarker_bottom_left.color.a = 0

func _on_player_death():
	"""Handle player death"""
	print("Player died!")
	is_dead = true
	respawn_timer = RESPAWN_TIME

	# Hide player mesh and disable collision
	$PlayerMesh.visible = false
	collision_shape.disabled = true

	# Hide all weapons
	for weapon in weapons:
		if weapon != null:
			weapon.visible = false

	# Tell other players we died
	if is_local_player:
		_sync_death.rpc()

func _handle_respawn_timer(delta):
	"""Handle respawn countdown and trigger respawn"""
	if not is_local_player:
		return  # Only local player handles their own respawn timer

	respawn_timer -= delta
	if respawn_timer <= 0.0:
		_respawn()

func _respawn():
	"""Respawn the player at a spawn point"""
	# Reset health and shield
	current_health = MAX_HEALTH
	current_shield = MAX_SHIELD
	is_dead = false
	respawn_timer = 0.0

	# Re-enable collision and show mesh
	collision_shape.disabled = false
	if not is_local_player:
		$PlayerMesh.visible = true

	# Show current weapon
	if weapons[current_weapon_index] != null:
		weapons[current_weapon_index].visible = true

	# Get spawn points from the level
	var spawn_points = get_tree().get_nodes_in_group("spawn_points")
	if spawn_points.size() > 0:
		var spawn_point = spawn_points[randi() % spawn_points.size()]
		global_position = spawn_point.global_position
	else:
		# Fallback if no spawn points found
		global_position = Vector3(0, 2, 0)

	# Reset velocity
	velocity = Vector3.ZERO

	# Update health UI
	_update_health_ui()

	# Tell other players we respawned
	if is_local_player:
		_sync_respawn.rpc(global_position)

##############################################################################
# MULTIPLAYER SYNCHRONIZATION
##############################################################################

@rpc("any_peer", "call_local", "unreliable")
func _sync_stance(height: float):
	"""Receive stance height from other players"""
	network_stance_height = height

@rpc("any_peer", "call_local", "reliable")
func _sync_weapon_switch(weapon_index: int):
	"""Receive weapon switch from other players"""
	# Only update for remote players
	if is_local_player:
		return

	# Validate slot
	if weapon_index < 0 or weapon_index >= weapons.size():
		return

	# Check if weapon exists in slot
	if weapons[weapon_index] == null:
		return

	# Hide current weapon
	if network_weapon_index >= 0 and network_weapon_index < weapons.size():
		if weapons[network_weapon_index] != null:
			weapons[network_weapon_index].visible = false

	# Show new weapon
	network_weapon_index = weapon_index
	weapons[network_weapon_index].visible = true

@rpc("any_peer", "call_local", "reliable")
func _sync_death():
	"""Receive death notification from other players"""
	# Only update for remote players
	if is_local_player:
		return

	is_dead = true
	$PlayerMesh.visible = false
	collision_shape.disabled = true

	# Hide all weapons
	for weapon in weapons:
		if weapon != null:
			weapon.visible = false

@rpc("any_peer", "call_local", "reliable")
func _sync_respawn(spawn_position: Vector3):
	"""Receive respawn notification from other players"""
	# Only update for remote players
	if is_local_player:
		return

	is_dead = false
	global_position = spawn_position
	collision_shape.disabled = false
	$PlayerMesh.visible = true

	# Show current weapon
	if weapons[network_weapon_index] != null:
		weapons[network_weapon_index].visible = true

@rpc("any_peer", "call_local", "reliable")
func receive_damage(damage: float):
	"""Receive damage from another player via RPC"""
	# Only apply damage on the local player (the victim)
	if is_local_player:
		take_damage(damage)
		print("Received ", damage, " damage from another player")

@rpc("any_peer", "call_local", "reliable")
func receive_damage_with_feedback(damage: float, shooter_id: int):
	"""Receive damage and send feedback for accurate hitmarkers"""
	# Only process on the victim's client
	if not is_local_player:
		return

	# Get health/shield BEFORE damage
	var shield_before = current_shield
	var health_before = current_health
	var total_before = shield_before + health_before

	# Apply damage
	take_damage(damage)

	# Determine hit type based on what actually happened
	var hit_type = "health"

	if total_before <= damage:
		hit_type = "kill"  # Killed them
	elif shield_before > 0 and damage >= shield_before:
		hit_type = "shield_break"  # Broke their shield
	elif shield_before > 0:
		hit_type = "shield"  # Hit shield but didn't break it
	else:
		hit_type = "health"  # Hit health directly

	# Send feedback back to server
	_send_damage_feedback.rpc_id(1, shooter_id, hit_type)

@rpc("any_peer", "call_local", "reliable")
func _send_damage_feedback(shooter_id: int, hit_type: String):
	"""Victim sends damage feedback to server, server forwards to shooter"""
	# Only process on server
	if not multiplayer.is_server():
		return

	print("Server received damage feedback: '", hit_type, "' for shooter ", shooter_id)

	# Find the shooter's player instance by their network authority
	var players = get_tree().get_nodes_in_group("players")
	for player in players:
		if player.get_multiplayer_authority() == shooter_id:
			# Found the shooter's player instance - send hitmarker to them
			player._receive_hit_confirmation.rpc_id(shooter_id, hit_type)
			print("Sent hitmarker to shooter's player instance: ", player.name)
			return

	print("ERROR: Could not find shooter's player instance for peer ", shooter_id)

@rpc("any_peer", "call_local", "reliable")
func request_hit_validation(target_path: NodePath, damage: float, shooter_id: int):
	"""Client requests server to validate and apply damage"""
	print("=== HIT VALIDATION REQUEST ===")
	print("  Server? ", multiplayer.is_server())
	print("  Target path: ", target_path)
	print("  Damage: ", damage)
	print("  Shooter ID: ", shooter_id)

	# Only process on server
	if not multiplayer.is_server():
		print("  SKIP: Not server")
		return

	# Get the target node (use absolute path from root)
	var target = get_tree().root.get_node_or_null(target_path)
	print("  Target found: ", target != null)
	if target == null or not target.has_method("take_damage"):
		print("  FAIL: Target not found or no take_damage method")
		return

	# Validate target is not dead
	if target.get("is_dead") != null and target.is_dead:
		print("  FAIL: Target is already dead")
		return

	# Get target's current health/shield before damage
	var current_shield = 0
	var current_health = 0
	if target.get("current_shield") != null:
		current_shield = target.current_shield
	if target.get("current_health") != null:
		current_health = target.current_health

	# Check if target is a player or a static target
	var is_player = target.get("is_local_player") != null

	if is_player:
		# For players: send damage with feedback request
		# Victim will calculate accurate hitmarker and send it back
		target.receive_damage_with_feedback.rpc(damage, shooter_id)
		print("Server sent damage to player, waiting for feedback")
	else:
		# For targets: calculate hitmarker server-side (targets have synced health)
		var hit_type = "health"  # Default
		var total_health = current_health + current_shield

		if total_health <= damage:
			hit_type = "kill"  # Red for kill
		elif current_shield > 0 and damage >= current_shield:
			hit_type = "shield_break"  # Shield break sound + blue
		elif current_shield > 0:
			hit_type = "shield"  # Regular hit sound + blue
		else:
			hit_type = "health"  # Regular hit sound + white

		# Apply damage to target via RPC
		target.receive_damage.rpc(damage)

		# Find the shooter's player instance and send hitmarker
		print("Server sending hitmarker '", hit_type, "' to shooter ", shooter_id)
		var players = get_tree().get_nodes_in_group("players")
		for player in players:
			if player.get_multiplayer_authority() == shooter_id:
				player._receive_hit_confirmation.rpc_id(shooter_id, hit_type)
				print("Sent hitmarker to shooter's player instance: ", player.name)
				return

@rpc("authority", "call_local", "reliable")
func _receive_hit_confirmation(hit_type: String):
	"""Receive hit confirmation from server and show hitmarker"""
	print("Client received hitmarker confirmation: ", hit_type, " (is_local_player: ", is_local_player, ")")
	if is_local_player and has_method("show_hitmarker"):
		print("Showing hitmarker: ", hit_type)
		show_hitmarker(hit_type)
	else:
		print("Not showing hitmarker - not local player or no show_hitmarker method")

@rpc("any_peer", "call_local", "reliable")
func _sync_stim_start():
	"""Sync stim activation to other players"""
	# Only update for remote players
	if is_local_player:
		return

	stim_activating = true
	stim_activation_timer = STIM_ACTIVATION_TIME

@rpc("any_peer", "call_local", "reliable")
func _sync_stim_cancel():
	"""Sync stim cancellation to other players"""
	# Only update for remote players
	if is_local_player:
		return

	stim_activating = false
	stim_activation_timer = 0.0

@rpc("any_peer", "call_local", "reliable")
func _sync_phase_start():
	"""Sync phase activation to other players"""
	# Only update for remote players
	if is_local_player:
		return

	phase_activating = true
	phase_activation_timer = PHASE_ACTIVATION_TIME

@rpc("any_peer", "call_local", "reliable")
func _sync_phase_cancel():
	"""Sync phase cancellation to other players"""
	# Only update for remote players
	if is_local_player:
		return

	phase_activating = false
	phase_activation_timer = 0.0

@rpc("any_peer", "call_local", "reliable")
func _sync_phase_active(active: bool):
	"""Sync phase active state to other players"""
	# Only update for remote players
	if is_local_player:
		return

	if active:
		phase_active = true
		phase_timer = PHASE_DURATION
		_set_phase_visual(true)
	else:
		phase_active = false
		_set_phase_visual(false)

@rpc("any_peer", "call_local", "reliable")
func _sync_phase_deactivate():
	"""Sync phase deactivation to other players"""
	# Only update for remote players
	if is_local_player:
		return

	phase_active = false
	phase_deactivating = true
	phase_deactivation_timer = PHASE_DEACTIVATION_TIME
	_set_phase_visual(false)

@rpc("any_peer", "call_local", "reliable")
func _sync_phase_end():
	"""Sync phase end to other players"""
	# Only update for remote players
	if is_local_player:
		return

	phase_deactivating = false

##############################################################################
# POSITION INTERPOLATION
##############################################################################

func _interpolate_to_server_position(delta):
	"""Smooth buffered interpolation for remote players"""
	# Need at least 2 positions to interpolate
	if position_buffer.size() < 2:
		return

	# Calculate render time (current time minus interpolation delay)
	var render_time = network_time - INTERPOLATION_DELAY

	# Find the two positions to interpolate between
	var from_pos = null
	var to_pos = null

	for i in range(position_buffer.size() - 1):
		var pos0 = position_buffer[i]
		var pos1 = position_buffer[i + 1]

		# Check if render_time falls between these two positions
		if pos0["timestamp"] <= render_time and render_time <= pos1["timestamp"]:
			from_pos = pos0
			to_pos = pos1
			break

	# If we didn't find a bracket, use the two most recent positions
	if from_pos == null:
		if render_time < position_buffer[0]["timestamp"]:
			# We're too far ahead, snap to first position
			global_position = position_buffer[0]["pos"]
			rotation.y = position_buffer[0]["rot"]
			return
		else:
			# Use the two most recent positions
			from_pos = position_buffer[position_buffer.size() - 2]
			to_pos = position_buffer[position_buffer.size() - 1]

	# Calculate interpolation factor
	var time_diff = to_pos["timestamp"] - from_pos["timestamp"]
	var t = 0.0
	if time_diff > 0:
		t = (render_time - from_pos["timestamp"]) / time_diff
		t = clamp(t, 0.0, 1.0)

	# Interpolate position and rotation
	var target_pos = from_pos["pos"].lerp(to_pos["pos"], t)
	var target_rot = lerp_angle(from_pos["rot"], to_pos["rot"], t)

	# Check if we need to snap due to large difference
	var distance = global_position.distance_to(target_pos)
	if distance > SNAP_THRESHOLD:
		global_position = target_pos
		rotation.y = target_rot
	else:
		global_position = target_pos
		rotation.y = target_rot

	# Clean up old positions (keep only last 10)
	while position_buffer.size() > 10:
		position_buffer.pop_front()

@rpc("any_peer", "unreliable_ordered")
func _sync_position(pos: Vector3, rot: float, vel: Vector3):
	"""Receive position update from other clients"""
	# Don't process our own position updates
	if is_local_player:
		return

	# Add position to buffer with timestamp
	position_buffer.append({
		"pos": pos,
		"rot": rot,
		"timestamp": network_time
	})

	# Keep buffer from growing too large
	if position_buffer.size() > 10:
		position_buffer.pop_front()
