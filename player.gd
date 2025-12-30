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
const SPRINT_SPEED = 6.5
const TACTICAL_SPRINT_SPEED = 7.5
const CROUCH_SPEED = 2.5
const PRONE_SPEED = 1.5

# Physics constants
const JUMP_VELOCITY = 6.0
const GRAVITY = 20.0
const FALL_GRAVITY_MULTIPLIER = 1.5
const ACCELERATION = 15.0
const DECELERATION = 20.0
const AIR_CONTROL = 0.25

# Jump fatigue system
const JUMP_FATIGUE_THRESHOLD = 2
const JUMP_FATIGUE_PENALTY = 0.3
const JUMP_RECOVERY_TIME = 0.8

# Coyote time - grace period for jumping after leaving platform
const COYOTE_TIME = 0.15  # 150ms window to jump after leaving ground
const MANTLE_COYOTE_TIME = 0.2  # 200ms window to mantle after leaving range
const MANTLE_COOLDOWN = 0.5  # Cooldown after completing a mantle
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
var mouse_sensitivity = 0.003  # Set from SettingsManager in _ready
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
const JETPACK_UPWARD_FORCE = 15.0  # Upward acceleration while jetpacking
const JETPACK_MAX_SPEED = 3.5  # Maximum upward velocity (m/s)
const JETPACK_STAMINA_DRAIN_RATE = STAMINA_DRAIN_RATE * (2.0 / 3.0)  # 2/3 of sprint drain rate

# Tactical abilities (activated with Q key)
# Stim - Fast heal and speed
const STIM_ACTIVATION_TIME = 0.1  # Time to activate stim
const STIM_DURATION = 3.0  # How long stim lasts
const STIM_SPEED_MULTIPLIER = 1.35  # 35% speed increase
const STIM_SLIDE_FRICTION_MULTIPLIER = 0.5  # Half friction = longer slides
const STIM_HEAL_RATE = 75.0  # Health healed per second while stimmed
const STIM_COOLDOWN = 10.0  # Cooldown after use

# Phase - Invulnerability and speed (Wraith-style)
const PHASE_ACTIVATION_TIME = 1.0  # Time to activate phase
const PHASE_DURATION = 4.0  # How long phase lasts
const PHASE_DEACTIVATION_TIME = 0.5  # Time to exit phase (vulnerable but can't shoot)
const PHASE_SPEED_MULTIPLIER = 1.1  # 10% speed increase
const PHASE_COOLDOWN = 15.0  # Cooldown after use
const PHASE_TRANSPARENCY = 0.3  # How transparent (0.0 = invisible, 1.0 = opaque)

# Lethal abilities (activated with E key)
# Grenade - Explosive damage
const GRENADE_COOLDOWN = 10.0  # Cooldown after use
const GRENADE_THROW_FORCE = 20.0  # How hard to throw the grenade

# Molotov - Fire area damage
const MOLOTOV_COOLDOWN = 12.0  # Cooldown after use
const MOLOTOV_THROW_FORCE = 18.0  # Throw force (lighter bottle)

# Sticky Grenade - Sticks to surfaces/players
const STICKY_GRENADE_COOLDOWN = 10.0  # Cooldown after use
const STICKY_GRENADE_THROW_FORCE = 25.0  # Throw force (similar to normal grenade)

# Throwing Knife - Fast direct damage projectile
const THROWING_KNIFE_COOLDOWN = 8.0  # Cooldown after use (instant recharge on pickup)
const THROWING_KNIFE_THROW_FORCE = 45.0  # Fast throw

# Tactical abilities - Flash Grenade
const FLASH_GRENADE_COOLDOWN = 15.0  # Cooldown after use
const FLASH_GRENADE_THROW_FORCE = 28.0  # Higher force (lighter grenade flies further)
#endregion

#region HEALTH CONSTANTS
const MAX_HEALTH = 100.0
const HEALTH_REGEN_DELAY = 3.0  # Time after taking damage before health starts regenerating
const HEALTH_REGEN_RATE = 75.0  # Health points per second
const DEATH_HEIGHT = -50.0  # Y position below which player dies

# Shield plate system
const SHIELD_PLATE_SIZE = 25.0  # Health per plate
const PLATE_HEAL_TIME = 0.5  # Time to heal one plate in seconds
const PLATE_HEAL_DELAY = 0.75  # Delay between finishing one plate and starting the next
#endregion

#region FALL DAMAGE CONSTANTS
const FALL_DAMAGE_THRESHOLD = 15.0  # Velocity threshold before fall damage starts (m/s)
const FALL_DAMAGE_MULTIPLIER = 2.5  # Damage = (velocity - threshold) * multiplier
const FALL_MOVEMENT_PENALTY_DURATION = 2.0  # How long movement penalty lasts (seconds)
const FALL_MOVEMENT_PENALTY_MULTIPLIER = 0.7  # Movement speed multiplier while penalized (30% slower)

# Camera landing effect
const FALL_CAMERA_ROTATION_MIN = 0.1  # Minimum camera tilt on landing (radians, ~3 degrees)
const FALL_CAMERA_ROTATION_MAX = 0.5  # Maximum camera tilt on landing (radians, ~20 degrees)
const FALL_CAMERA_TILT_SPEED = 5.0  # How fast camera tilts down and recovers (higher = snappier)
const FALL_CAMERA_VELOCITY_SCALE = 30.0  # Velocity to reach max tilt (lower = more sensitive, higher = less sensitive)
const FALL_CAMERA_HOLD_TIME = 0.1  # How long to hold at max tilt before recovering (seconds)
#endregion

#region CLIMBING CONSTANTS
# Height thresholds for different climb behaviors
const CLIMB_AUTO_STEP_HEIGHT = 1.0      # Instant step-over
const CLIMB_FAST_MANTLE_HEIGHT = 2.0    # Automatic smooth mantle
const CLIMB_ASSISTED_MAX_HEIGHT = 4.0   # Max assisted climb height

# Climb detection
const CLIMB_CHEST_OFFSET = 0.6          # Raycast from chest height
const CLIMB_WALL_DETECT_RANGE = 0.8     # Forward range for wall detection
const CLIMB_LEDGE_SEARCH_HEIGHT = 5.0   # Max upward search for ledge
const CLIMB_FORWARD_ANGLE_THRESHOLD = 90.0  # Max degrees from forward (more forgiving)
const CLIMB_MIN_FORWARD_SPEED = 2.0     # Min speed to trigger climb

# Mantle movement
const MANTLE_SPEED = 7.5                # Speed of fast mantle (slower, more realistic)
const ASSISTED_CLIMB_SPEED = 4.0        # Speed of assisted climb (legacy, not used for optimistic climb)
const CLIMB_HORIZONTAL_OFFSET = 0.8     # How far forward to place player on ledge
const CLIMB_VERTICAL_OFFSET = 1.8       # Extra height above ledge to ensure player is on top
const CLIMB_INITIAL_SPEED = 2.5         # Initial climb speed (slightly slower)
const CLIMB_MAX_TIME = 1.5              # Maximum climb duration in seconds
const CLIMB_SLOWDOWN_TIME = 1.0         # Start slowing down after this many seconds

# Rejection physics
const CLIMB_REJECT_VERTICAL_IMPULSE = 4.0  # Increased for better bounce
const CLIMB_REJECT_BACKWARD_IMPULSE = 3.0

# Climb state tracking
const CLIMB_FORWARD_CHECK_INTERVAL = 0.1  # Check every 100ms

# Momentum and physics
const CLIMB_MOMENTUM_RETENTION = 0.95     # Keep 95% of horizontal velocity when starting climb
const CLIMB_FRICTION = 3.5                # How quickly horizontal velocity decays during climb (lower = more slippery)
const CLIMB_ACCELERATION = 20.0           # How quickly you accelerate upward when climbing
const CLIMB_DECEL_DISTANCE = 1.0          # Start slowing down when within this distance of max height
const MANTLE_RANGE_ABOVE_HEAD = 0.25      # Can mantle ledges up to this distance above head
#endregion

#region ARMOR VEST TYPES
enum ArmorVest {
	LIGHT,      # 3 plates (75 shield), 1.15x speed
	STANDARD,   # 4 plates (100 shield), 1.0x speed
	HEAVY       # 5 plates (125 shield), 0.85x speed
}

# Armor vest properties
const ARMOR_VEST_PLATES = {
	ArmorVest.LIGHT: 3,
	ArmorVest.STANDARD: 4,
	ArmorVest.HEAVY: 5
}

const ARMOR_VEST_SPEED_MULT = {
	ArmorVest.LIGHT: 1.15,
	ArmorVest.STANDARD: 1.0,
	ArmorVest.HEAVY: 0.85
}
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
	DASHING,       # Ability dash in progress
	MANTLING,      # Fast automatic mantle (1.0-2.0 units)
	CLIMBING       # Assisted climb (2.0-4.0 units)
}

# Climb type classification
enum ClimbType {
	NONE,
	AUTO_STEP,
	FAST_MANTLE,
	ASSISTED_CLIMB,
	REJECTED
}

# Selected abilities
enum Ability { NONE, DOUBLE_JUMP, DASH, JETPACK }
enum TacticalAbility { NONE, STIM, PHASE, FLASH_GRENADE }
enum LethalAbility { NONE, GRENADE, MOLOTOV, STICKY_GRENADE, THROWING_KNIFE }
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
@onready var lethal_cooldown_label = $Camera3D/UI/WeaponHUD/LethalCooldown
@onready var stim_indicator = $Camera3D/UI/SpeedBoostIndicator  # Renamed from SpeedBoostIndicator
@onready var crosshair = $Camera3D/UI/Crosshair
@onready var crosshair_center = $Camera3D/UI/Crosshair/Center
@onready var crosshair_top = $Camera3D/UI/Crosshair/Top
@onready var crosshair_bottom = $Camera3D/UI/Crosshair/Bottom
@onready var crosshair_left = $Camera3D/UI/Crosshair/Left
@onready var crosshair_right = $Camera3D/UI/Crosshair/Right
@onready var pickup_raycast = $Camera3D/PickupRaycast
@onready var climb_wall_raycast: RayCast3D = $Camera3D/ClimbWallRaycast
@onready var climb_ledge_raycast: RayCast3D = $Camera3D/ClimbLedgeRaycast
@onready var weapon_table_menu = $Camera3D/UI/WeaponTableMenu
@onready var pause_menu = $Camera3D/UI/PauseMenu

# Runtime UI (created in code)
var scoreboard: Control = null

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

# Damage Indicator
var damage_indicator: TextureRect = null
var damage_indicator_timer: float = 0.0
const DAMAGE_INDICATOR_DURATION = 0.5  # How long it stays visible
const DAMAGE_INDICATOR_SIZE = 64.0  # Size of the indicator in pixels

# Hitmarker audio (local only)
var hitmarker_sound: AudioStreamPlayer = null
var shield_break_sound: AudioStreamPlayer = null
var kill_sound: AudioStreamPlayer = null
var headshot_sound: AudioStreamPlayer = null
var mantle_sound: AudioStreamPlayer = null

# Low health vignette effect
var low_health_vignette: ColorRect = null
const LOW_HEALTH_THRESHOLD = 50.0  # Health level when vignette starts appearing

# Flash effect overlay
var flash_overlay: ColorRect = null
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
var time_since_grounded = 0.0  # Track time since we left the ground (for coyote time)

# Dash ability state (when DASHING)
var dash_timer = 0.0
var dash_direction = Vector3.ZERO
var dash_cooldown_timer = 0.0

# Jetpack ability state
var is_jetpacking = false
var jetpack_activated_this_jump = false  # Track if jetpack was started this air session

# Ability tracking
var ability_used = false  # Has ability been used this jump?

# Fall damage system
var was_in_air_last_frame = false
var fall_damage_penalty_timer = 0.0
var velocity_before_collision = Vector3.ZERO
var landing_camera_current = 0.0  # Current camera rotation offset (lerped)
var landing_camera_target = 0.0  # Target camera rotation offset
var landing_camera_hold_timer = 0.0  # Time to hold camera at max tilt before recovering

# Sprint camera shake
var sprint_shake_time = 0.0  # Accumulated time for shake calculation
var camera_base_position = Vector3.ZERO  # Store camera's base position
var camera_base_rotation = Vector3.ZERO  # Store camera's base rotation
const SPRINT_SHAKE_AMOUNT = 0.025 # How much to shake (very subtle)
const SPRINT_SHAKE_ROTATION = 0.035 # How much to rotate (in radians, ~0.86 degrees)
const SPRINT_SHAKE_SPEED = 12.0  # How fast the shake oscillates
#endregion

#region CLIMBING STATE VARIABLES
# Climb detection
var climb_check_timer = 0.0
var detected_climb_height = 0.0
var detected_ledge_position = Vector3.ZERO
var last_valid_ledge = Vector3.ZERO  # Store last detected ledge for coyote time
var time_since_ledge_in_range = 0.0  # Track time since ledge was in range

# Active climb state
var climb_in_progress = false
var climb_start_position = Vector3.ZERO
var climb_target_position = Vector3.ZERO
var climb_tween: Tween = null
var climb_requires_input = false
var climb_wall_normal = Vector3.ZERO  # Store wall normal for bounce-back direction
var climb_height_traveled = 0.0  # Track how high we've climbed
var climb_time = 0.0  # Track how long we've been climbing
var climb_start_rotation = 0.0  # Store rotation when climb started for look angle limiting
var climb_direction = Vector3.ZERO  # Store the forward direction when climb started
var mantle_ledge_position = Vector3.ZERO  # Store ledge position for dynamic mantle check
var mantle_phase = 0  # 0 = not mantling, 1 = moving up, 2 = moving forward
var time_since_last_mantle = MANTLE_COOLDOWN  # Track time since last mantle completed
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

# Flash grenade state (tactical)
var flash_grenade_cooldown = 0.0  # Cooldown timer for flash grenade
var is_cooking_flash_grenade = false  # Is player holding Q to cook flash grenade
var cooking_flash_grenade: RigidBody3D = null  # Reference to flash grenade being cooked
var flash_grenade_cook_time = 0.0  # How long the flash grenade has been cooking

# Status effects from tactical grenades
var is_slowed = false  # Is player currently slowed?
var slow_amount = 0.0  # How much to slow (0.0 = no slow, 1.0 = full slow)
var slow_timer = 0.0  # How long slow effect lasts
var is_flashed = false  # Is player currently flashed?
var flash_timer = 0.0  # How long flash effect lasts

# Lethal ability state
var selected_lethal = LethalAbility.NONE  # Loaded from loadout
var grenade_cooldown = 0.0  # Cooldown timer for grenade
var is_cooking_grenade = false  # Is player holding E to cook grenade
var cooking_grenade: RigidBody3D = null  # Reference to grenade being cooked
var grenade_cook_time = 0.0  # How long the grenade has been cooking
var molotov_cooldown = 0.0  # Cooldown timer for molotov
var is_cooking_molotov = false  # Is player holding E to cook molotov
var cooking_molotov: RigidBody3D = null  # Reference to molotov being cooked
var molotov_cook_time = 0.0  # How long the molotov has been cooking
var sticky_grenade_cooldown = 0.0  # Cooldown timer for sticky grenade
var is_cooking_sticky_grenade = false  # Is player holding E to prepare sticky grenade
var cooking_sticky_grenade: RigidBody3D = null  # Reference to sticky grenade being held
var throwing_knife_cooldown = 0.0  # Cooldown timer for throwing knife
var is_cooking_throwing_knife = false  # Is player holding E to prepare throwing knife
var cooking_throwing_knife: RigidBody3D = null  # Reference to throwing knife being held
#endregion

#region WEAPON SYSTEM VARIABLES
var weapons = []  # Array of 4 weapon slots: [Primary, Secondary, Sidearm, Melee]
var current_weapon_index = 0
var is_swapping_weapon = false  # Track if weapon swap is in progress
var weapon_anim_tween: Tween = null  # Track active weapon animation tween
var nearby_weapons = []
var weapon_pickup_scene = preload("res://weapon_pickup.tscn")
var inventory_open = false
var weapon_table_open = false  # Track if weapon table menu is open
var pause_menu_open = false  # Track if pause menu is open
#endregion

#region HEALTH SYSTEM VARIABLES
var current_health = MAX_HEALTH
var current_shield = 0.0  # Start with no shield
var max_shield = 100.0  # Max shield (determined by armor vest)
var current_armor_vest = ArmorVest.STANDARD  # Default armor vest

# Nameplate
var nameplate_scene = preload("res://nameplate.tscn")
var nameplate: Sprite3D = null

# Ping system
var ping_scene = preload("res://ping.tscn")
var ping_container: Control = null
var current_ping: Control = null  # Track the current active ping
var temporary_ping: Control = null  # Temporary ping shown during double-click window
var danger_pings: Array = []  # Track danger pings (up to 3)
var middle_mouse_click_time: float = 0.0  # For double-click detection
var waiting_for_double_click: bool = false  # Waiting to see if second click comes
const DOUBLE_CLICK_TIME: float = 0.3  # Max time between clicks for double-click

# Large map system
var large_map: LargeMap = null
var is_healing_plate = false  # Currently healing plates (continuous until interrupted)
var plate_heal_timer = 0.0  # Progress on current plate heal
var is_between_plates = false  # In delay period between plates
var between_plate_timer = 0.0  # Progress on delay between plates
var time_since_damage = 0.0  # Time since last damage taken
var is_dead = false  # Is player currently dead
var respawn_timer = 0.0  # Time until respawn

# Player stats (for scoreboard)
var kills: int = 0
var deaths: int = 0
var assists: int = 0
var damage_dealt: float = 0.0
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
	print("[PLAYER_READY] ========== Player _ready() called ==========")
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

		# Apply settings from SettingsManager
		if SettingsManager:
			camera.fov = SettingsManager.get_setting("fov")
			mouse_sensitivity = SettingsManager.get_setting("mouse_sensitivity")
			print("Settings applied: FOV=", camera.fov, ", Mouse Sensitivity=", mouse_sensitivity)

		# Hide own player mesh (first-person view)
		$PlayerMesh.visible = false

		# Create and add minimap
		_setup_minimap()

		# Create and add scoreboard
		_setup_scoreboard()

		# Create ping container
		_setup_ping_container()

		# Create and add large map
		_setup_large_map()
	else:
		print("Setting up REMOTE player")
		# Disable camera for remote players
		camera.current = false
		# Hide UI for remote players
		$Camera3D/UI.visible = false

	# Initialize weapon slots: [Primary, Secondary, Sidearm, Melee]
	for i in range(4):
		weapons.append(null)
	print("[PLAYER_READY] Initialized weapons array with 4 slots")

	# Populate weapons from scene children
	print("[PLAYER_READY] About to call _initialize_weapons()")
	_initialize_weapons()
	print("[PLAYER_READY] Returned from _initialize_weapons()")

	# Sync weapons to remote players (so they can see what we're holding)
	if is_local_player:
		var loadout = LoadoutManager.get_loadout()
		var weapon_list = []
		for slot in range(1, 5):
			var weapon_data = loadout.weapons.get("slot_%d" % slot, "Pistol")
			var weapon_name = ""
			if typeof(weapon_data) == TYPE_DICTIONARY:
				weapon_name = weapon_data.get("base_weapon", "Pistol")
			else:
				weapon_name = weapon_data
			weapon_list.append(weapon_name)
		_sync_loadout.rpc(weapon_list)

	# Connect signals
	_connect_signals()

	# Load abilities from loadout (only for local player)
	if is_local_player:
		_load_abilities_from_loadout()
		_apply_armor_vest_settings()

	# Hide ability selection menu (now using loadout system)
	ability_menu.visible = false

	stim_indicator.visible = false

	# Create hitmarker UI (only for local player)
	if is_local_player:
		_create_hitmarker()
		_create_damage_indicator()
		_create_hitmarker_audio()
		_create_low_health_vignette()
		_create_flash_overlay()

	# Initialize health UI
	_update_health_ui()
	_style_health_bars()

	# Store camera base position and rotation for shake effects (only for local player)
	if is_local_player:
		camera_base_position = camera.position
		camera_base_rotation = camera.rotation

	# Show first weapon (without animation)
	if weapons[0] != null:
		current_weapon_index = 0
		weapons[0].visible = true
		# Set to hip position immediately
		if weapons[0].get("HIP_POSITION") != null:
			weapons[0].position = weapons[0].HIP_POSITION
		weapons[0].rotation = Vector3.ZERO

	# Create nameplate for all players
	_create_player_nameplate()

func _initialize_weapons():
	"""Initialize weapons based on loadout"""
	print("[INIT_WEAPONS] ========== _initialize_weapons CALLED ==========")
	print("[INIT_WEAPONS] is_local_player: ", is_local_player)

	# Only local player should initialize weapons from loadout
	if not is_local_player:
		print("[INIT_WEAPONS] Not local player, scanning existing weapons")
		# Remote players just scan existing weapons
		_scan_existing_weapons()
		return

	print("[INIT_WEAPONS] Local player detected, initializing weapons from loadout")
	# Resize weapons array to accommodate 4 slots
	weapons.resize(4)
	print("[INIT_WEAPONS] Weapons array resized to 4")

	# Get loadout from LoadoutManager
	var loadout = LoadoutManager.get_loadout()
	print("[INIT_WEAPONS] Loadout retrieved, has ", loadout.weapons.size(), " weapon slots")

	# Create weapons for each slot based on loadout
	for slot in range(1, 5):
		print("[INIT_WEAPONS] Processing slot ", slot, " (loadout index)")
		var weapon_data = loadout.weapons.get("slot_%d" % slot, "Pistol")
		print("[INIT_WEAPONS] Weapon data for slot_", slot, ": ", weapon_data)
		var weapon_name = ""

		# Handle both old format (String) and new format (Dictionary)
		if typeof(weapon_data) == TYPE_DICTIONARY:
			weapon_name = weapon_data.get("base_weapon", "Pistol")
		else:
			weapon_name = weapon_data

		print("[INIT_WEAPONS] Weapon name: ", weapon_name, " for player slot ", slot - 1)
		_create_weapon_for_slot(slot - 1, weapon_name)
		print("[INIT_WEAPONS] Finished creating weapon for slot ", slot - 1)

	print("[INIT_WEAPONS] Weapon initialization complete. Total weapons: ", weapons.size())

func _scan_existing_weapons():
	"""Scan camera children for weapon nodes (for remote players)"""
	var weapon_nodes = camera.get_children()
	for weapon in weapon_nodes:
		match weapon.name:
			"AR15":     weapons[0] = weapon
			"AK47":     weapons[0] = weapon
			"M4A1":     weapons[0] = weapon
			"Pistol":   weapons[2] = weapon
			# Note: Modular weapons use BaseWeapon node name, not weapon-specific names

func _create_weapon_for_slot(slot: int, weapon_name: String):
	"""Create a weapon instance for a specific slot"""
	print("=== _create_weapon_for_slot called ===")
	print("  Slot: ", slot, " (player index)")
	print("  Weapon name: ", weapon_name)

	# Try to get weapon config with attachments from LoadoutManager
	# Note: player uses 0-indexed slots, LoadoutManager uses 1-indexed
	var weapon_config = LoadoutManager.get_weapon_config_for_slot(slot + 1)
	print("  Config retrieved: ", weapon_config != null)

	if weapon_config != null:
		# NEW SYSTEM: Use BaseWeapon with attachments
		print("  ✓ Using NEW BaseWeapon system for: ", weapon_name)
		var base_weapon_scene = load("res://base_weapon.tscn")

		if base_weapon_scene == null:
			print("  ✗ ERROR: Could not load base_weapon.tscn - falling back to legacy weapon")
			# Fall back to legacy system
			weapon_config = null
		else:
			print("  ✓ Loaded base_weapon.tscn")
			var base_weapon = base_weapon_scene.instantiate()
			print("  ✓ Instantiated BaseWeapon")
			base_weapon.initialize(weapon_config)
			print("  ✓ Initialized weapon config")
			camera.add_child(base_weapon)
			print("  ✓ Added to camera")
			weapons[slot] = base_weapon
			base_weapon.visible = false
			print("  ✓ Weapon ready in slot ", slot, " with ", weapon_config.equipped_attachments.size(), " attachments")
			return

	# LEGACY: Use old weapon scripts (backward compatible)
	print("  → Using LEGACY weapon system for: ", weapon_name)
	var weapon_scene_path = _get_weapon_scene_path(weapon_name)
	print("  Legacy scene path: ", weapon_scene_path)

	if weapon_scene_path.is_empty():
		print("  ✗ Warning: No scene found for weapon: ", weapon_name)
		print("  Weapon will not be loaded!")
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
	"""Get the scene file path for a weapon (legacy weapons only - modular weapons return empty string)"""
	match weapon_name:
		# All weapons are now modular and use BaseWeapon
		_: return ""  # All modular weapons return empty string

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
		"Jetpack":
			selected_ability = Ability.JETPACK
		_:
			selected_ability = Ability.NONE

	# Load tactical ability
	var tactical_ability = loadout.get("tactical_ability", "None")
	match tactical_ability:
		"Stim", "Speed Boost":  # Handle both old and new names
			selected_tactical = TacticalAbility.STIM
		"Phase":
			selected_tactical = TacticalAbility.PHASE
		"Flash Grenade":
			selected_tactical = TacticalAbility.FLASH_GRENADE
		_:
			selected_tactical = TacticalAbility.NONE

	# Load lethal ability
	var lethal_ability = loadout.get("lethal_ability", "Grenade")
	match lethal_ability:
		"Grenade":
			selected_lethal = LethalAbility.GRENADE
		"Molotov":
			selected_lethal = LethalAbility.MOLOTOV
		"Sticky Grenade":
			selected_lethal = LethalAbility.STICKY_GRENADE
		"Throwing Knife":
			selected_lethal = LethalAbility.THROWING_KNIFE
		_:
			selected_lethal = LethalAbility.NONE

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
	if ability_menu.has_node("VBoxContainer/JetpackButton"):
		ability_menu.get_node("VBoxContainer/JetpackButton").pressed.connect(_on_ability_selected.bind(Ability.JETPACK))

	# Tactical ability buttons
	ability_menu.get_node("VBoxContainer/TacticalNoneButton").pressed.connect(_on_tactical_selected.bind(TacticalAbility.NONE))
	ability_menu.get_node("VBoxContainer/SpeedBoostButton").pressed.connect(_on_tactical_selected.bind(TacticalAbility.STIM))

	# Weapon table menu buttons - organized by tabs
	# Assault Rifles tab
	weapon_table_menu.get_node("VBoxContainer/TabContainer/Assault Rifles/VBoxContainer/AK47Button").pressed.connect(_on_weapon_table_select.bind("ak47"))
	weapon_table_menu.get_node("VBoxContainer/TabContainer/Assault Rifles/VBoxContainer/M4A1Button").pressed.connect(_on_weapon_table_select.bind("m4a1"))
	# Removed: AR-15, SCAR, G36 (non-modular weapons)

	# SMGs tab - Removed non-modular SMG

	# Shotguns tab - Removed non-modular Shotgun

	# Snipers tab - Removed non-modular Sniper Rifle

	# Pistols tab
	weapon_table_menu.get_node("VBoxContainer/TabContainer/Pistols/VBoxContainer/PistolButton").pressed.connect(_on_weapon_table_select.bind("pistol"))

	# Close button
	weapon_table_menu.get_node("VBoxContainer/CloseButton").pressed.connect(_close_weapon_table_menu)

	# SERVER AUTHORITY: Connect to movement correction signal
	if is_local_player:
		MultiplayerManager.movement_correction_received.connect(_on_movement_correction)

##############################################################################
# INPUT HANDLING
##############################################################################

func _input(event):
	# Only process input for local player
	if not is_local_player:
		return

	# Block gameplay input when paused (except ESC)
	if pause_menu_open and not event.is_action_pressed("ui_cancel"):
		return

	# Block gameplay input when large map is open (except M and ESC)
	if large_map and large_map.is_open:
		# Allow M to close the map
		if event is InputEventKey and event.pressed and event.keycode == KEY_M:
			large_map.toggle()
			return
		# Allow ESC to close the map
		if event.is_action_pressed("ui_cancel"):
			large_map.toggle()
			return
		# Block all other input
		return

	# Mouse look (only when not in inventory, weapon table, or pause menu)
	if event is InputEventMouseMotion and not inventory_open and not weapon_table_open and not pause_menu_open:
		rotate_y(-event.relative.x * mouse_sensitivity)

		# Limit horizontal rotation when climbing (can only look ±90 degrees from start direction)
		if movement_state == MovementState.CLIMBING:
			var angle_from_start = wrapf(rotation.y - climb_start_rotation, -PI, PI)
			var max_angle = PI / 2.0  # 90 degrees left or right

			if angle_from_start > max_angle:
				rotation.y = climb_start_rotation + max_angle
			elif angle_from_start < -max_angle:
				rotation.y = climb_start_rotation - max_angle

		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, -PI/2, PI/2)

	# ESC to open/close pause menu or weapon table menu
	if event.is_action_pressed("ui_cancel"):
		if weapon_table_open:
			_close_weapon_table_menu()
		elif pause_menu_open:
			_close_pause_menu()
		else:
			_open_pause_menu()

	# T to toggle scoreboard
	if event is InputEventKey and event.pressed and event.keycode == KEY_T:
		if scoreboard:
			scoreboard.toggle()

	# Middle mouse button to ping (single or double click)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_MIDDLE:
		var current_time = Time.get_ticks_msec() / 1000.0
		var time_since_last_click = current_time - middle_mouse_click_time

		# Check for double-click
		if waiting_for_double_click and time_since_last_click <= DOUBLE_CLICK_TIME:
			# Double-click detected - remove temporary ping and create danger ping
			_remove_temporary_ping()
			_create_danger_ping()
			waiting_for_double_click = false
			middle_mouse_click_time = 0.0
		else:
			# First click - check if looking at existing ping to delete it, otherwise create temporary ping
			if current_ping and _is_looking_at_ping():
				# Delete the existing ping
				_remove_current_ping()
				_delete_ping_for_teammates.rpc()
			else:
				# Create temporary ping (don't modify current_ping)
				_create_temporary_ping()
				waiting_for_double_click = true
				middle_mouse_click_time = current_time

	# F5 to restart game (for testing)
	if event is InputEventKey and event.pressed and event.keycode == KEY_F5:
		print("Restarting game...")
		get_tree().change_scene_to_file("res://network_menu.tscn")

	# M to toggle large map
	if event is InputEventKey and event.pressed and event.keycode == KEY_M:
		if large_map:
			large_map.toggle()

	# Weapon switching
	if event.is_action_pressed("weapon_1"):
		print("[WEAPON SWITCH] Key 1 pressed - switching to slot 0")
		switch_weapon(0)
	elif event.is_action_pressed("weapon_2"):
		print("[WEAPON SWITCH] Key 2 pressed - switching to slot 1")
		switch_weapon(1)
	elif event.is_action_pressed("weapon_3"):
		print("[WEAPON SWITCH] Key 3 pressed - switching to slot 2")
		switch_weapon(2)
	elif event.is_action_pressed("weapon_4"):
		print("[WEAPON SWITCH] Key 4 pressed - switching to slot 3")
		switch_weapon(3)

	# Weapon management
	if event.is_action_pressed("drop_weapon"): drop_current_weapon()

	# Plate healing (V key)
	if event.is_action_pressed("heal_plate"):
		_start_plate_heal()
	if event.is_action_pressed("pickup_weapon"): pickup_nearest_weapon()

	# UI toggles
	if event.is_action_pressed("toggle_inventory"): toggle_inventory()

	# Tactical ability (Q key)
	# Flash Grenade uses cooking mechanic, other tacticals use instant activation
	if selected_tactical == TacticalAbility.FLASH_GRENADE:
		if event.is_action_pressed("tactical_ability"):
			_start_cooking_flash_grenade()
		elif event.is_action_released("tactical_ability"):
			_throw_cooked_flash_grenade()
	elif event.is_action_pressed("tactical_ability"):
		use_tactical_ability()

	# Lethal ability (E key) - Cook on press, throw on release
	if event is InputEventKey and event.keycode == KEY_E:
		if event.pressed:
			# Start cooking lethal based on selection
			if selected_lethal == LethalAbility.GRENADE:
				_start_cooking_grenade()
			elif selected_lethal == LethalAbility.MOLOTOV:
				_start_cooking_molotov()
			elif selected_lethal == LethalAbility.STICKY_GRENADE:
				_start_cooking_sticky_grenade()
			elif selected_lethal == LethalAbility.THROWING_KNIFE:
				_start_cooking_throwing_knife()
		else:
			# Release - throw the cooked lethal
			if selected_lethal == LethalAbility.GRENADE:
				_throw_cooked_grenade()
			elif selected_lethal == LethalAbility.MOLOTOV:
				_throw_cooked_molotov()
			elif selected_lethal == LethalAbility.STICKY_GRENADE:
				_throw_sticky_grenade()
			elif selected_lethal == LethalAbility.THROWING_KNIFE:
				_throw_throwing_knife()

	# Debug: Test damage system (K key)
	if event is InputEventKey and event.pressed and event.keycode == KEY_K:
		take_damage(10.0)  # Test with 25 damage

##############################################################################
# PHYSICS & MOVEMENT STATE MACHINE
##############################################################################

func _process(delta):
	"""Handle visual updates and network time"""
	# Update network time for all players
	network_time += delta

	# Convert temporary ping to normal after double-click window expires
	if is_local_player and waiting_for_double_click:
		var current_time = Time.get_ticks_msec() / 1000.0
		var time_since_click = current_time - middle_mouse_click_time
		if time_since_click > DOUBLE_CLICK_TIME:
			# No double-click, convert temporary ping to normal
			_finalize_temporary_ping()
			waiting_for_double_click = false

	if not is_local_player:
		# Update remote player visual stance
		_update_remote_player_visuals(delta)
	else:
		# Update nameplate visibility for local player
		_update_nameplate_visibility()

func _physics_process(delta):
	# Handle death
	if is_dead:
		if is_local_player:
			_handle_respawn_timer(delta)
		return

	# Each client processes their own player's movement locally (for responsiveness)
	if is_local_player:
		# Don't process movement if pause menu is open
		if pause_menu_open:
			return
		_process_player_movement(delta)

		# Broadcast position to all other clients periodically
		position_sync_timer += delta
		if position_sync_timer >= POSITION_SYNC_RATE:
			position_sync_timer = 0.0
			# Each client broadcasts their player's position to everyone
			_sync_position.rpc(global_position, rotation.y, velocity)

			# SERVER AUTHORITY: Send movement update to server for validation
			MultiplayerManager.client_send_move_update(global_position, velocity)
	else:
		# Remote players: interpolate to synced position
		_interpolate_to_server_position(delta)

func _process_player_movement(delta):
	"""Core movement processing"""
	# Check if movement is blocked by gunfight countdown
	var gunfight_manager = get_node_or_null("/root/NukeTown/GunfightManager")
	var movement_blocked = false
	if gunfight_manager and gunfight_manager.round_state == 1:  # 1 = STARTING state
		movement_blocked = true

	# Update timers
	_update_timers(delta)

	# Cancel plate healing if player tries to aim or shoot
	if is_healing_plate or is_between_plates:
		if Input.is_action_pressed("aim") or Input.is_action_pressed("fire"):
			_cancel_plate_heal()

	# Update hitmarker fade (local player only)
	if is_local_player:
		_update_hitmarker(delta)
		_update_damage_indicator(delta)
		_update_flash_overlay(delta)

	# Handle climbing system (but not if movement blocked)
	if not movement_blocked:
		_handle_climb_system(delta)

	# Apply gravity
	_apply_gravity(delta)

	# Update movement state machine (but not if movement blocked)
	if not movement_blocked:
		_update_movement_state(delta)

	# Handle sprint and stamina (but not if movement blocked)
	if not movement_blocked:
		_handle_sprint_and_stamina(delta)

	# Handle camera FOV (local player only)
	if is_local_player:
		_update_camera_fov(delta)
		_update_camera_rotation(delta)
		_update_sprint_camera_shake(delta)

	# Process movement (but not if movement blocked)
	if not movement_blocked:
		_process_movement(delta)
	else:
		# Stop all movement during countdown
		velocity.x = 0
		velocity.z = 0

	# Update stance
	_update_stance(delta)

	# Capture velocity before collision resolution (for fall damage)
	velocity_before_collision = velocity

	# Apply movement
	move_and_slide()

	# Handle fall damage detection
	_handle_fall_damage()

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
	time_since_last_mantle += delta

	# Reset jump fatigue after recovery time
	if time_since_last_jump >= JUMP_RECOVERY_TIME:
		consecutive_jumps = 0

	# Update coyote time - track time since leaving ground
	if is_on_floor():
		time_since_grounded = 0.0  # Reset while grounded
	else:
		time_since_grounded += delta  # Count up while airborne

	# Update dash timer if dashing
	if movement_state == MovementState.DASHING:
		dash_timer += delta

	# Update fall damage penalty timer
	if fall_damage_penalty_timer > 0:
		fall_damage_penalty_timer -= delta

	# Handle camera landing recovery
	if landing_camera_hold_timer > 0:
		landing_camera_hold_timer -= delta
		# Once hold timer expires, start returning camera to normal
		if landing_camera_hold_timer <= 0:
			landing_camera_target = 0.0

	# Update damage timer and regenerate health
	time_since_damage += delta
	if time_since_damage >= HEALTH_REGEN_DELAY and current_health < MAX_HEALTH:
		regenerate_health(HEALTH_REGEN_RATE * delta)

	# Update plate healing
	if is_healing_plate:
		_update_plate_heal(delta)

func _apply_gravity(delta):
	"""Apply gravity when not on ground, with fall multiplier"""
	if not is_on_floor():
		# Don't apply gravity while jetpacking
		if is_jetpacking:
			return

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

	# 2.5 CLIMBING state (assisted climb in progress)
	if movement_state == MovementState.CLIMBING:
		# Stay in climbing until tween completes or canceled
		return

	# 2.6 MANTLING state (fast mantle in progress)
	if movement_state == MovementState.MANTLING:
		# Stay in mantling until tween completes
		return

	# 3. AIRBORNE state (in the air)
	if not is_on_floor():
		# Reset ability when landing
		if movement_state != MovementState.AIRBORNE:
			movement_state = MovementState.AIRBORNE

		# Check for coyote time jump - allow jump shortly after leaving ground
		if Input.is_action_just_pressed("jump") and time_since_grounded <= COYOTE_TIME:
			_perform_ground_jump()
			return

		# Handle jump and ability activation
		_handle_jump_and_abilities()

		# Handle jetpack (hold space to fly)
		_handle_jetpack(delta)
		return

	# Reset ability flags when grounded
	ability_used = false
	jetpack_activated_this_jump = false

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

func _handle_jetpack(delta):
	"""Handle jetpack ability - press space in air to activate, hold to fly"""
	# Only activate if jetpack is selected ability
	if selected_ability != Ability.JETPACK:
		is_jetpacking = false
		jetpack_activated_this_jump = false
		return

	# Activate jetpack on fresh press (not held from ground)
	if Input.is_action_just_pressed("jump") and stamina > 0:
		jetpack_activated_this_jump = true

	# Continue jetpack while space is held and we have stamina
	if jetpack_activated_this_jump and Input.is_action_pressed("jump") and stamina > 0:
		is_jetpacking = true

		# Apply upward acceleration (counteracts falling, gradually builds upward speed)
		velocity.y += JETPACK_UPWARD_FORCE * delta

		# Cap upward velocity at maximum speed
		velocity.y = min(velocity.y, JETPACK_MAX_SPEED)

		# Consume stamina
		stamina = max(0, stamina - JETPACK_STAMINA_DRAIN_RATE * delta)

		# Mark ability as used (prevents switching to other abilities mid-air)
		ability_used = true
	else:
		is_jetpacking = false

func _handle_sprint_and_stamina(delta):
	"""
	Handle sprint input and stamina system
	Sprint has 3 states: normal walk, sprint, tactical sprint
	"""
	# Check if weapon is blocking sprint (e.g., charging melee attack)
	var weapon_blocks_sprint = false
	if weapons[current_weapon_index] != null:
		var current_weapon = weapons[current_weapon_index]
		if current_weapon.has_method("is_blocking_sprint"):
			weapon_blocks_sprint = current_weapon.is_blocking_sprint()

	# Check if player wants to sprint
	var wants_to_sprint = (
		Input.is_action_pressed("sprint") and
		Input.is_action_pressed("move_forward") and
		movement_state == MovementState.GROUNDED and  # Can only sprint when grounded
		not weapon_blocks_sprint  # Weapon can block sprinting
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

		# Tactical sprint requires stamina, not reloading, and not healing plates
		if stamina >= MIN_SPRINT_STAMINA and can_tactical_sprint and not is_reloading and not is_healing_plate:
			is_tactical_sprinting = true
		else:
			is_tactical_sprinting = false
			if not is_reloading and not is_healing_plate:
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
	elif is_jetpacking:
		# Reset regen timer while jetpacking (prevents regen during jetpack use)
		time_since_sprint = 0.0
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

func _update_camera_rotation(delta):
	"""Apply camera rotation effects like landing impact"""
	# Lerp current landing offset toward target (smooth movement)
	if landing_camera_target != 0.0 or landing_camera_current != 0.0:
		var prev_current = landing_camera_current
		landing_camera_current = lerp(landing_camera_current, landing_camera_target, FALL_CAMERA_TILT_SPEED * delta)

		# Apply the delta (same as recoil recovery system)
		var camera_step = landing_camera_current - prev_current
		camera.rotation.x += camera_step

		# Clamp to valid range
		camera.rotation.x = clamp(camera.rotation.x, -PI/2, PI/2)

		# Reset when close enough to target
		if abs(landing_camera_target - landing_camera_current) < 0.001:
			landing_camera_current = landing_camera_target

func _update_sprint_camera_shake(delta):
	"""Apply subtle camera shake when sprinting"""
	if is_sprinting and is_on_floor():
		# Accumulate time for oscillation
		sprint_shake_time += delta * SPRINT_SHAKE_SPEED

		# Calculate shake offset using sine waves (natural bobbing)
		var shake_x = sin(sprint_shake_time) * SPRINT_SHAKE_AMOUNT
		var shake_y = sin(sprint_shake_time * 2.0) * SPRINT_SHAKE_AMOUNT * 0.5  # Vertical bob at double frequency

		# Calculate rotation shake (head tilt)
		var shake_pitch = sin(sprint_shake_time * 2.0) * SPRINT_SHAKE_ROTATION * 0.3  # Subtle up/down nod

		# Apply shake to camera position and rotation (add to base)
		camera.position = camera_base_position + Vector3(shake_x, shake_y, 0)
		camera.rotation = camera_base_rotation + Vector3(shake_pitch, 0, 0)
	else:
		# Reset shake when not sprinting
		sprint_shake_time = 0.0
		camera.position = camera_base_position
		camera.rotation = camera_base_rotation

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

	# CLIMBING state - velocity-based movement, handled by climb system
	if movement_state == MovementState.CLIMBING:
		# Don't zero velocity - climb system controls it
		return

	# MANTLING state - dynamic mantle with feet-clearance check
	if movement_state == MovementState.MANTLING:
		_update_mantle()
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

	# Apply slow effect from tactical grenade
	if is_slowed:
		current_speed *= (1.0 - slow_amount)  # Reduce speed by slow amount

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
	var base_speed = 0.0

	match movement_state:
		MovementState.PRONE:
			base_speed = PRONE_SPEED
		MovementState.CROUCHING:
			base_speed = CROUCH_SPEED
		_:
			# GROUNDED or AIRBORNE
			if is_tactical_sprinting:
				base_speed = TACTICAL_SPRINT_SPEED
			elif is_sprinting:
				base_speed = SPRINT_SPEED
			else:
				base_speed = SPEED

	# Apply armor vest movement speed multiplier
	base_speed *= ARMOR_VEST_SPEED_MULT[current_armor_vest]

	# Apply weapon movement speed multiplier
	if current_weapon_index >= 0 and current_weapon_index < weapons.size():
		var current_weapon = weapons[current_weapon_index]
		if current_weapon:
			var current_stats = current_weapon.get("current_stats")
			if current_stats:
				# Check if aiming down sights
				var is_aiming = current_weapon.get("is_aiming")

				if is_aiming:
					# Apply ADS movement speed multiplier
					base_speed *= current_stats.ads_movement_speed_mult
				else:
					# Apply normal weapon movement speed multiplier
					base_speed *= current_stats.movement_speed_mult

	# Apply fall damage movement penalty
	if fall_damage_penalty_timer > 0:
		base_speed *= FALL_MOVEMENT_PENALTY_MULTIPLIER

	return base_speed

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

	# Grenade cooldown
	if grenade_cooldown > 0.0:
		grenade_cooldown = max(0.0, grenade_cooldown - delta)

	# Grenade cooking
	if is_cooking_grenade and cooking_grenade:
		grenade_cook_time += delta

		# Check if grenade should explode in hand (cooked too long)
		if grenade_cook_time >= 5.0:  # FUSE_TIME from grenade.gd
			print("[GRENADE] Grenade exploded in hand!")
			# Explode the grenade immediately
			cooking_grenade.fuse_timer = 0.0
			_throw_cooked_grenade()  # Still throw it but it explodes instantly

	# Molotov cooldown
	if molotov_cooldown > 0.0:
		molotov_cooldown = max(0.0, molotov_cooldown - delta)

	# Molotov cooking
	if is_cooking_molotov and cooking_molotov:
		molotov_cook_time += delta

	# Sticky grenade cooldown
	if sticky_grenade_cooldown > 0.0:
		sticky_grenade_cooldown = max(0.0, sticky_grenade_cooldown - delta)

	# Throwing knife cooldown
	if throwing_knife_cooldown > 0.0:
		throwing_knife_cooldown = max(0.0, throwing_knife_cooldown - delta)

	# Flash grenade cooldown
	if flash_grenade_cooldown > 0.0:
		flash_grenade_cooldown = max(0.0, flash_grenade_cooldown - delta)

	# Flash grenade cooking
	if is_cooking_flash_grenade and cooking_flash_grenade:
		flash_grenade_cook_time += delta

	# Slow effect timer
	if is_slowed:
		slow_timer -= delta
		if slow_timer <= 0.0:
			is_slowed = false
			slow_amount = 0.0
			print("[SLOW EFFECT] Slow expired")

	# Flash effect timer
	if is_flashed:
		flash_timer -= delta
		if flash_timer <= 0.0:
			is_flashed = false
			print("[FLASH EFFECT] Flash expired")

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

	elif selected_tactical == TacticalAbility.FLASH_GRENADE:
		# Flash grenade is thrown like lethal grenade (handled separately in input)
		pass

func _start_cooking_grenade():
	"""Start cooking a grenade (E key pressed)"""
	if not is_local_player:
		return

	# Check if already cooking or on cooldown
	if is_cooking_grenade or grenade_cooldown > 0.0:
		return

	# Check if grenade is selected
	if selected_lethal != LethalAbility.GRENADE:
		return

	print("[GRENADE] Started cooking grenade...")

	# Create grenade but keep it in hand
	var grenade_scene = preload("res://grenade.tscn")
	cooking_grenade = grenade_scene.instantiate()

	# Add grenade to player (keep it attached)
	add_child(cooking_grenade)

	# Position grenade in front of camera
	cooking_grenade.position = Vector3(0.3, -0.2, -0.5)  # Slightly to right and down

	# Disable grenade physics and collision while cooking
	cooking_grenade.freeze = true
	cooking_grenade.collision_layer = 0  # Don't collide with anything
	cooking_grenade.collision_mask = 0   # Don't detect collisions

	# Set who threw it
	cooking_grenade.set_thrower(get_multiplayer_authority())

	# Mark as cooking
	is_cooking_grenade = true
	grenade_cook_time = 0.0

func _throw_cooked_grenade():
	"""Throw the cooked grenade (E key released)"""
	if not is_local_player or not is_cooking_grenade or not cooking_grenade:
		return

	print("[GRENADE] Throwing grenade after cooking for ", grenade_cook_time, "s")

	# Position grenade in front of player (further out to avoid geometry)
	var throw_origin = camera.global_position + camera.global_transform.basis.z * -1.0

	# Throw grenade in camera direction
	var throw_direction = -camera.global_transform.basis.z
	var throw_velocity = throw_direction * GRENADE_THROW_FORCE

	# SERVER AUTHORITY: Request server to spawn the grenade
	# Pass the scene path, position, velocity, and cook time
	var grenade_scene_path = "res://grenade.tscn"
	var my_peer_id = multiplayer.get_unique_id()

	# Destroy local cooking grenade (was just for visual)
	cooking_grenade.queue_free()

	# Request server to spawn the actual grenade
	MultiplayerManager.request_spawn_grenade(
		grenade_scene_path,
		throw_origin,
		throw_velocity,
		my_peer_id
	)

	# NOTE: The cooked fuse time is lost in this simple implementation
	# TODO: Add cook_time parameter to server spawn system

	# Reset cooking state
	cooking_grenade = null
	is_cooking_grenade = false
	grenade_cook_time = 0.0

	# Start cooldown
	grenade_cooldown = GRENADE_COOLDOWN
	print("[GRENADE] Grenade thrown! Cooldown started.")

func _start_cooking_molotov():
	"""Start cooking a molotov (E key pressed)"""
	if not is_local_player:
		return

	# Check if already cooking or on cooldown
	if is_cooking_molotov or molotov_cooldown > 0.0:
		return

	# Check if molotov is selected
	if selected_lethal != LethalAbility.MOLOTOV:
		return

	print("[MOLOTOV] Started cooking molotov...")

	# Create molotov but keep it in hand
	var molotov_scene = preload("res://molotov.tscn")
	cooking_molotov = molotov_scene.instantiate()

	# Add molotov to player (keep it attached)
	add_child(cooking_molotov)

	# Position molotov in front of camera
	cooking_molotov.position = Vector3(0.3, -0.2, -0.5)  # Slightly to right and down

	# Disable molotov physics and collision while cooking
	cooking_molotov.freeze = true
	cooking_molotov.collision_layer = 0  # Don't collide with anything
	cooking_molotov.collision_mask = 0   # Don't detect collisions

	# Set who threw it
	cooking_molotov.set_thrower(get_multiplayer_authority())

	# Mark as cooking
	is_cooking_molotov = true
	molotov_cook_time = 0.0

func _throw_cooked_molotov():
	"""Throw the cooked molotov (E key released)"""
	if not is_local_player or not is_cooking_molotov or not cooking_molotov:
		return

	print("[MOLOTOV] Throwing molotov after cooking for ", molotov_cook_time, "s")

	# Position molotov in front of player (further out to avoid geometry)
	var throw_origin = camera.global_position + camera.global_transform.basis.z * -1.0

	# Throw molotov in camera direction
	var throw_direction = -camera.global_transform.basis.z
	var throw_velocity = throw_direction * MOLOTOV_THROW_FORCE

	# SERVER AUTHORITY: Request server to spawn the molotov
	var molotov_scene_path = "res://molotov.tscn"
	var my_peer_id = multiplayer.get_unique_id()

	# Destroy local cooking molotov (was just for visual)
	cooking_molotov.queue_free()

	# Request server to spawn the actual molotov
	MultiplayerManager.request_spawn_grenade(
		molotov_scene_path,
		throw_origin,
		throw_velocity,
		my_peer_id
	)

	# Reset cooking state
	cooking_molotov = null
	is_cooking_molotov = false
	molotov_cook_time = 0.0

	# Start cooldown
	molotov_cooldown = MOLOTOV_COOLDOWN
	print("[MOLOTOV] Molotov thrown! Cooldown started.")

func _start_cooking_sticky_grenade():
	"""Start cooking a sticky grenade (E key pressed)"""
	if not is_local_player:
		return

	# Check if already cooking or on cooldown
	if is_cooking_sticky_grenade or sticky_grenade_cooldown > 0.0:
		return

	# Check if sticky grenade is selected
	if selected_lethal != LethalAbility.STICKY_GRENADE:
		return

	print("[STICKY GRENADE] Preparing sticky grenade")

	# Create sticky grenade but keep it in hand
	var sticky_scene = preload("res://sticky_grenade.tscn")
	cooking_sticky_grenade = sticky_scene.instantiate()

	# Add sticky grenade to player (keep it attached)
	add_child(cooking_sticky_grenade)

	# Position sticky grenade in front of camera
	cooking_sticky_grenade.position = Vector3(0.3, -0.2, -0.5)  # Slightly to right and down

	# Disable sticky grenade physics and collision while cooking
	cooking_sticky_grenade.freeze = true
	cooking_sticky_grenade.collision_layer = 0  # Don't collide with anything
	cooking_sticky_grenade.collision_mask = 0   # Don't detect collisions

	# Set who threw it
	cooking_sticky_grenade.set_thrower(get_multiplayer_authority())

	# Mark as cooking
	is_cooking_sticky_grenade = true

func _throw_sticky_grenade():
	"""Throw the sticky grenade (E key released)"""
	if not is_local_player or not is_cooking_sticky_grenade or not cooking_sticky_grenade:
		return

	print("[STICKY GRENADE] Throwing sticky grenade")

	# Position sticky grenade in front of player (further out to avoid geometry)
	var throw_origin = camera.global_position + camera.global_transform.basis.z * -1.0

	# Throw sticky grenade in camera direction
	var throw_direction = -camera.global_transform.basis.z
	var throw_velocity = throw_direction * STICKY_GRENADE_THROW_FORCE

	# SERVER AUTHORITY: Request server to spawn the sticky grenade
	var sticky_scene_path = "res://sticky_grenade.tscn"
	var my_peer_id = multiplayer.get_unique_id()

	# Destroy local cooking sticky grenade (was just for visual)
	cooking_sticky_grenade.queue_free()

	# Request server to spawn the actual sticky grenade
	MultiplayerManager.request_spawn_grenade(
		sticky_scene_path,
		throw_origin,
		throw_velocity,
		my_peer_id
	)

	# Reset cooking state
	cooking_sticky_grenade = null
	is_cooking_sticky_grenade = false

	# Start cooldown
	sticky_grenade_cooldown = STICKY_GRENADE_COOLDOWN
	print("[STICKY GRENADE] Sticky grenade thrown! Cooldown started.")

func _start_cooking_throwing_knife():
	"""Start preparing a throwing knife (E key pressed)"""
	if not is_local_player:
		return

	# Check if already cooking or on cooldown
	if is_cooking_throwing_knife or throwing_knife_cooldown > 0.0:
		return

	# Check if throwing knife is selected
	if selected_lethal != LethalAbility.THROWING_KNIFE:
		return

	print("[THROWING KNIFE] Preparing throwing knife")

	# Create throwing knife but keep it in hand
	var knife_scene = preload("res://throwing_knife.tscn")
	cooking_throwing_knife = knife_scene.instantiate()

	# Add knife to player (keep it attached)
	add_child(cooking_throwing_knife)

	# Position knife in front of camera
	cooking_throwing_knife.position = Vector3(0.3, -0.15, -0.4)  # Slightly to right and down

	# Disable knife physics and collision while cooking
	cooking_throwing_knife.freeze = true
	cooking_throwing_knife.collision_layer = 0  # Don't collide with anything
	cooking_throwing_knife.collision_mask = 0   # Don't detect collisions

	# Set who threw it
	cooking_throwing_knife.set_thrower(get_multiplayer_authority(), self)

	# Mark as cooking
	is_cooking_throwing_knife = true

func _throw_throwing_knife():
	"""Throw the throwing knife (E key released)"""
	if not is_local_player or not is_cooking_throwing_knife or not cooking_throwing_knife:
		return

	print("[THROWING KNIFE] Throwing knife")

	# Position knife in front of player
	var throw_origin = camera.global_position + camera.global_transform.basis.z * -0.5

	# Throw knife in camera direction with high speed
	var throw_direction = -camera.global_transform.basis.z
	var throw_velocity = throw_direction * THROWING_KNIFE_THROW_FORCE

	# SERVER AUTHORITY: Request server to spawn the throwing knife
	var knife_scene_path = "res://throwing_knife.tscn"
	var my_peer_id = multiplayer.get_unique_id()

	# Destroy local cooking knife (was just for visual)
	cooking_throwing_knife.queue_free()

	# Request server to spawn the actual throwing knife
	MultiplayerManager.request_spawn_grenade(
		knife_scene_path,
		throw_origin,
		throw_velocity,
		my_peer_id
	)

	# Reset cooking state
	cooking_throwing_knife = null
	is_cooking_throwing_knife = false

	# Start cooldown
	throwing_knife_cooldown = THROWING_KNIFE_COOLDOWN
	print("[THROWING KNIFE] Knife thrown! Cooldown started.")

func _pickup_throwing_knife():
	"""Called by the knife when the thrower picks it up - instant recharge"""
	if not is_local_player:
		return

	print("[THROWING KNIFE] Knife picked up - instant recharge!")
	throwing_knife_cooldown = 0.0  # Reset cooldown instantly

func _start_cooking_flash_grenade():
	"""Start cooking a flash grenade (Q key pressed when Flash Grenade is selected)"""
	if not is_local_player:
		return

	# Check if already cooking or on cooldown
	if is_cooking_flash_grenade or flash_grenade_cooldown > 0.0:
		return

	# Check if flash grenade is selected
	if selected_tactical != TacticalAbility.FLASH_GRENADE:
		return

	print("[FLASH GRENADE] Started cooking flash grenade...")

	# Create flash grenade but keep it in hand
	var flash_grenade_scene = preload("res://tactical_grenade.tscn")
	cooking_flash_grenade = flash_grenade_scene.instantiate()

	# Add grenade to player (keep it attached)
	add_child(cooking_flash_grenade)

	# Position grenade in front of camera
	cooking_flash_grenade.position = Vector3(0.3, -0.2, -0.5)  # Slightly to right and down

	# Disable grenade physics and collision while cooking
	cooking_flash_grenade.freeze = true
	cooking_flash_grenade.collision_layer = 0  # Don't collide with anything
	cooking_flash_grenade.collision_mask = 0   # Don't detect collisions

	# Set who threw it
	cooking_flash_grenade.set_thrower(get_multiplayer_authority())

	# Mark as cooking
	is_cooking_flash_grenade = true
	flash_grenade_cook_time = 0.0

func _throw_cooked_flash_grenade():
	"""Throw the cooked flash grenade (Q key released)"""
	if not is_local_player or not is_cooking_flash_grenade or not cooking_flash_grenade:
		return

	print("[FLASH GRENADE] Throwing flash grenade after cooking for ", flash_grenade_cook_time, "s")

	# Position grenade in front of player (further out to avoid geometry)
	var throw_origin = camera.global_position + camera.global_transform.basis.z * -1.0

	# Throw grenade in camera direction
	var throw_direction = -camera.global_transform.basis.z
	var throw_velocity = throw_direction * FLASH_GRENADE_THROW_FORCE

	# SERVER AUTHORITY: Request server to spawn the flash grenade
	var flash_scene_path = "res://tactical_grenade.tscn"  # Flash uses tactical grenade scene
	var my_peer_id = multiplayer.get_unique_id()

	# Destroy local cooking flash grenade (was just for visual)
	cooking_flash_grenade.queue_free()

	# Request server to spawn the actual flash grenade
	MultiplayerManager.request_spawn_grenade(
		flash_scene_path,
		throw_origin,
		throw_velocity,
		my_peer_id
	)

	# Reset cooking state
	cooking_flash_grenade = null
	is_cooking_flash_grenade = false
	flash_grenade_cook_time = 0.0

	# Start cooldown
	flash_grenade_cooldown = FLASH_GRENADE_COOLDOWN
	print("[FLASH GRENADE] Flash grenade thrown! Cooldown started.")

func apply_slow_effect(slow_strength: float, duration: float):
	"""Apply slow effect from tactical grenade"""
	is_slowed = true
	slow_amount = slow_strength
	slow_timer = duration
	print("[SLOW EFFECT] Applied ", slow_strength * 100, "% slow for ", duration, "s")

func apply_flash_effect(duration: float):
	"""Apply flash effect from tactical grenade"""
	is_flashed = true
	flash_timer = duration
	print("[FLASH EFFECT] Flashed for ", duration, "s")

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
	# Can't shoot during assisted climb
	if movement_state == MovementState.CLIMBING:
		return false

	# Can't shoot while mantling
	if movement_state == MovementState.MANTLING:
		return false

	# Can't shoot while swapping weapons
	if is_swapping_weapon:
		return false

	# Can't shoot while phasing (activating, active, or deactivating)
	if phase_activating or phase_active or phase_deactivating:
		return false

	# Can't shoot while large map is open
	if large_map and large_map.is_open:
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
		elif selected_ability == Ability.JETPACK:
			if is_jetpacking:
				ability_cooldown_label.text = "Jetpack: Active (%.0f%%)" % ((stamina / MAX_STAMINA) * 100)
			elif stamina < MAX_STAMINA * 0.1:
				ability_cooldown_label.text = "Jetpack: Low Fuel"
			else:
				ability_cooldown_label.text = "Jetpack: Ready (%.0f%%)" % ((stamina / MAX_STAMINA) * 100)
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
		elif selected_tactical == TacticalAbility.FLASH_GRENADE:
			if is_cooking_flash_grenade:
				# Show cooking indicator
				tactical_cooldown_label.text = "Flash: READY TO THROW"
				tactical_cooldown_label.modulate = Color(0.8, 0.9, 1.0)  # Light blue
			elif flash_grenade_cooldown > 0.0:
				tactical_cooldown_label.text = "Flash Grenade (Q): %.1fs" % flash_grenade_cooldown
				tactical_cooldown_label.modulate = Color(1.0, 1.0, 1.0)  # White
			else:
				tactical_cooldown_label.text = "Flash Grenade (Q): Ready"
				tactical_cooldown_label.modulate = Color(1.0, 1.0, 1.0)  # White
		else:
			tactical_cooldown_label.text = ""

	# Lethal ability HUD
	if lethal_cooldown_label:
		if selected_lethal == LethalAbility.GRENADE:
			if is_cooking_grenade:
				# Show cooking timer (countdown to explosion)
				var time_remaining = 5.0 - grenade_cook_time
				lethal_cooldown_label.text = "COOKING: %.1fs" % time_remaining
				# Flash red when close to explosion
				if time_remaining < 1.0:
					lethal_cooldown_label.modulate = Color(1.0, 0.0, 0.0)  # Red warning
				else:
					lethal_cooldown_label.modulate = Color(1.0, 1.0, 1.0)  # White
			elif grenade_cooldown > 0.0:
				lethal_cooldown_label.text = "Grenade (E): %.1fs" % grenade_cooldown
				lethal_cooldown_label.modulate = Color(1.0, 1.0, 1.0)  # White
			else:
				lethal_cooldown_label.text = "Grenade (E): Ready"
				lethal_cooldown_label.modulate = Color(1.0, 1.0, 1.0)  # White
		elif selected_lethal == LethalAbility.MOLOTOV:
			if is_cooking_molotov:
				# Show cooking indicator
				lethal_cooldown_label.text = "Molotov: READY TO THROW"
				lethal_cooldown_label.modulate = Color(1.0, 0.5, 0.0)  # Orange
			elif molotov_cooldown > 0.0:
				lethal_cooldown_label.text = "Molotov (E): %.1fs" % molotov_cooldown
				lethal_cooldown_label.modulate = Color(1.0, 1.0, 1.0)  # White
			else:
				lethal_cooldown_label.text = "Molotov (E): Ready"
				lethal_cooldown_label.modulate = Color(1.0, 1.0, 1.0)  # White
		elif selected_lethal == LethalAbility.STICKY_GRENADE:
			if is_cooking_sticky_grenade:
				# Show ready to throw indicator
				lethal_cooldown_label.text = "Sticky Grenade: READY TO THROW"
				lethal_cooldown_label.modulate = Color(0.3, 0.6, 1.0)  # Blue
			elif sticky_grenade_cooldown > 0.0:
				lethal_cooldown_label.text = "Sticky Grenade (E): %.1fs" % sticky_grenade_cooldown
				lethal_cooldown_label.modulate = Color(1.0, 1.0, 1.0)  # White
			else:
				lethal_cooldown_label.text = "Sticky Grenade (E): Ready"
				lethal_cooldown_label.modulate = Color(1.0, 1.0, 1.0)  # White
		elif selected_lethal == LethalAbility.THROWING_KNIFE:
			if is_cooking_throwing_knife:
				# Show ready to throw indicator
				lethal_cooldown_label.text = "Throwing Knife: READY TO THROW"
				lethal_cooldown_label.modulate = Color(0.8, 0.8, 0.9)  # Silver
			elif throwing_knife_cooldown > 0.0:
				lethal_cooldown_label.text = "Throwing Knife (E): %.1fs" % throwing_knife_cooldown
				lethal_cooldown_label.modulate = Color(1.0, 1.0, 1.0)  # White
			else:
				lethal_cooldown_label.text = "Throwing Knife (E): Ready"
				lethal_cooldown_label.modulate = Color(1.0, 1.0, 1.0)  # White
		else:
			lethal_cooldown_label.text = ""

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
	print("[SWITCH_WEAPON] Attempting to switch to slot ", weapon_index)
	print("[SWITCH_WEAPON] Weapons array size: ", weapons.size())
	print("[SWITCH_WEAPON] Weapon at slot ", weapon_index, ": ", weapons[weapon_index] if weapon_index < weapons.size() else "OUT OF BOUNDS")

	# Can't switch while already swapping
	if is_swapping_weapon:
		print("[SWITCH_WEAPON] Already swapping, aborting")
		return

	# Cancel plate healing when switching weapons
	_cancel_plate_heal()

	# Validate slot
	if weapon_index < 0 or weapon_index >= weapons.size():
		print("[SWITCH_WEAPON] Invalid slot index: ", weapon_index, " (array size: ", weapons.size(), ")")
		return

	# Check if weapon exists in slot
	if weapons[weapon_index] == null:
		print("[SWITCH_WEAPON] No weapon in slot ", weapon_index)
		return

	# Same weapon - no need to switch
	if weapon_index == current_weapon_index:
		return

	is_swapping_weapon = true

	var old_weapon = null
	if current_weapon_index >= 0 and current_weapon_index < weapons.size():
		old_weapon = weapons[current_weapon_index]

	var new_weapon = weapons[weapon_index]

	# Get unequip time from old weapon
	var unequip_time = 0.3  # Default
	if old_weapon != null and old_weapon.get("current_stats") != null:
		unequip_time = old_weapon.current_stats.weapon_swap_speed * 0.5  # Unequip is half the swap time

	# Get equip time from new weapon
	var equip_time = 0.3  # Default
	if new_weapon.get("current_stats") != null:
		equip_time = new_weapon.current_stats.weapon_swap_speed * 0.5  # Equip is half the swap time

	# Start unequip animation on old weapon
	if old_weapon != null:
		_play_unequip_animation(old_weapon, unequip_time)

	# Wait for unequip, then equip new weapon
	await get_tree().create_timer(unequip_time).timeout

	# Hide old weapon
	if old_weapon != null:
		old_weapon.visible = false

	# Show and equip new weapon
	current_weapon_index = weapon_index
	new_weapon.visible = true
	_play_equip_animation(new_weapon, equip_time)

	# Tell other players about weapon switch (only for local player)
	if is_local_player:
		_sync_weapon_switch.rpc(weapon_index)

	# Wait for equip animation to finish
	await get_tree().create_timer(equip_time).timeout

	is_swapping_weapon = false

func _play_unequip_animation(weapon: Node3D, duration: float):
	"""Animate weapon going down and rotating away"""
	# Kill any existing weapon animation
	if weapon_anim_tween and weapon_anim_tween.is_valid():
		weapon_anim_tween.kill()

	# Store current transform
	var start_pos = weapon.position
	var start_rot = weapon.rotation

	weapon_anim_tween = create_tween()
	weapon_anim_tween.set_parallel(true)
	weapon_anim_tween.set_ease(Tween.EASE_IN)
	weapon_anim_tween.set_trans(Tween.TRANS_QUAD)

	# Move weapon down from current position
	weapon_anim_tween.tween_property(weapon, "position", start_pos + Vector3(0, -0.6, 0), duration)
	# Rotate weapon to point down (negative pitch = point down)
	weapon_anim_tween.tween_property(weapon, "rotation", start_rot + Vector3(deg_to_rad(-60), 0, 0), duration)

	# Hide weapon when animation completes
	weapon_anim_tween.finished.connect(func(): weapon.visible = false)

func _play_equip_animation(weapon: Node3D, duration: float):
	"""Animate weapon coming up from below"""
	# Kill any existing weapon animation
	if weapon_anim_tween and weapon_anim_tween.is_valid():
		weapon_anim_tween.kill()

	# Determine target position based on player state
	var target_position = Vector3(0.3, -0.2, -0.4)  # Default hip position
	var target_rotation = Vector3.ZERO  # Default neutral rotation

	# Check if sprinting - equip directly to sprint position
	if is_tactical_sprinting:
		# Equip to tactical sprint position
		if weapon.get("TAC_SPRINT_POSITION") != null:
			target_position = weapon.TAC_SPRINT_POSITION
		if weapon.get("TAC_SPRINT_ROTATION") != null:
			# Convert degrees to radians
			var rot_deg = weapon.TAC_SPRINT_ROTATION
			target_rotation = Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z))
	elif is_sprinting:
		# Equip to sprint position
		if weapon.get("SPRINT_POSITION") != null:
			target_position = weapon.SPRINT_POSITION
		if weapon.get("SPRINT_ROTATION") != null:
			# Convert degrees to radians
			var rot_deg = weapon.SPRINT_ROTATION
			target_rotation = Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z))
	else:
		# Normal equip to hip position
		if weapon.get("HIP_POSITION") != null:
			target_position = weapon.HIP_POSITION

	# Start position: below target position, pointing down
	weapon.position = target_position + Vector3(0, -0.6, 0)
	weapon.rotation = Vector3(deg_to_rad(-60), 0, 0)  # Pitched down 60 degrees

	weapon_anim_tween = create_tween()
	weapon_anim_tween.set_parallel(true)
	weapon_anim_tween.set_ease(Tween.EASE_OUT)
	weapon_anim_tween.set_trans(Tween.TRANS_QUAD)

	# Move to target position
	weapon_anim_tween.tween_property(weapon, "position", target_position, duration)
	# Rotate to target rotation
	weapon_anim_tween.tween_property(weapon, "rotation", target_rotation, duration)

func drop_current_weapon():
	"""Drop currently equipped weapon into the world"""
	# Can't drop if no weapon equipped
	if weapons[current_weapon_index] == null:
		return

	# Can't drop while swapping weapons (prevent spam)
	if is_swapping_weapon:
		return

	var current_weapon = weapons[current_weapon_index]

	# Get weapon type - prefer weapon_config.weapon_id over node name parsing
	var weapon_type = "ar15"  # Default fallback
	if current_weapon.get("weapon_config") != null and current_weapon.weapon_config != null:
		weapon_type = current_weapon.weapon_config.weapon_id
	else:
		weapon_type = get_weapon_type_from_name(current_weapon.name)

	var ammo = 0
	if current_weapon.get("current_ammo") != null:
		ammo = current_weapon.current_ammo

	# Get attachment config and cosmetics for modular weapons
	var attachments = {}
	var cosmetics = {}
	if current_weapon.get("weapon_config") != null:
		var config = current_weapon.weapon_config
		if config and config.equipped_attachments:
			attachments = config.equipped_attachments.duplicate()
		# Store material IDs
		if config:
			cosmetics["primary_material"] = config.primary_material
			cosmetics["secondary_material"] = config.secondary_material
			cosmetics["emissive_material"] = config.emissive_material

	# Position in front of camera
	var look_direction = -camera.global_transform.basis.z
	var drop_position = camera.global_position + look_direction * 2.0
	var drop_velocity = look_direction * 8.0

	# SERVER AUTHORITY: Request server to spawn the weapon pickup
	MultiplayerManager.request_spawn_weapon_pickup(
		weapon_type,
		drop_position,
		Vector3.ZERO,  # rotation
		drop_velocity,  # throw velocity
		ammo,
		attachments,
		cosmetics
	)

	# Remove weapon from inventory
	current_weapon.queue_free()
	weapons[current_weapon_index] = null

	# Switch to next available weapon
	_find_next_available_weapon()

	# Update UI if open
	if inventory_open:
		_update_inventory_ui()

func pickup_nearest_weapon():
	"""Pick up weapon that player is looking at - SERVER AUTHORITY"""
	# Only local player can pick up weapons
	if not is_local_player:
		return

	# Check if raycast is hitting a weapon pickup
	if not pickup_raycast.is_colliding():
		return

	var collider = pickup_raycast.get_collider()
	if not collider or not (collider.is_in_group("weapon_pickup") or collider.has_method("get_weapon_type")):
		return

	var pickup_weapon = collider
	var weapon_type = pickup_weapon.get_weapon_type()

	# Determine which slot to put it in
	var slot = _get_slot_for_weapon_type(weapon_type)

	# SERVER AUTHORITY: Request server to handle the pickup
	# Server will validate, handle weapon swapping, and tell us to add the weapon
	MultiplayerManager.request_weapon_pickup(pickup_weapon, slot)

	print("[PLAYER] Requested weapon pickup: ", weapon_type, " for slot ", slot)

func drop_weapon_in_slot(slot: int):
	"""Drop weapon from specific inventory slot"""
	if weapons[slot] == null:
		return

	var weapon = weapons[slot]
	var weapon_type = get_weapon_type_from_name(weapon.name)
	var ammo = 0
	if weapon.get("current_ammo") != null:
		ammo = weapon.current_ammo

	# Get attachment config and cosmetics for modular weapons
	var attachments = {}
	var cosmetics = {}
	if weapon.get("weapon_config") != null:
		var config = weapon.weapon_config
		if config and config.equipped_attachments:
			attachments = config.equipped_attachments.duplicate()
		# Store material colors
		if config:
			cosmetics["primary_material"] = config.primary_material
			cosmetics["secondary_material"] = config.secondary_material

	# Position and throw
	var look_direction = -camera.global_transform.basis.z
	var drop_position = camera.global_position + look_direction * 2.0
	var drop_velocity = look_direction * 8.0

	# SERVER AUTHORITY: Request server to spawn the weapon pickup
	MultiplayerManager.request_spawn_weapon_pickup(
		weapon_type,
		drop_position,
		Vector3.ZERO,  # rotation
		drop_velocity,  # throw velocity
		ammo,
		attachments,
		cosmetics
	)

	# Remove weapon
	weapon.queue_free()
	weapons[slot] = null

	# Update UI if open
	if inventory_open:
		_update_inventory_ui()

func get_weapon_type_from_name(weapon_name: String) -> String:
	"""Convert weapon node name to weapon type string"""
	if "TestAR" in weapon_name: return "test_ar15"
	elif "Striker" in weapon_name: return "striker"
	elif "Heavy Sniper" in weapon_name: return "heavy_sniper"
	elif "Scorpion" in weapon_name: return "scorpion"
	elif "Mac" in weapon_name: return "mac"
	elif "LMG" in weapon_name: return "lmg"
	elif "QBZ" in weapon_name: return "qbz"
	elif "AR15" in weapon_name: return "ar15"
	elif "AK47" in weapon_name: return "ak47"
	elif "M4A1" in weapon_name: return "m4a1"
	elif "Heavy Sniper" in weapon_name: return "heavy_sniper"  # Check before "Sniper"
	elif "Pump" in weapon_name: return "pump_shotgun"
	elif "Rapid Shotgun" in weapon_name: return "rapid_shotgun"
	elif "Striker" in weapon_name: return "striker"
	elif "SPR" in weapon_name: return "spr"
	elif "DMR" in weapon_name: return "dmr"
	elif "Revolver" in weapon_name: return "revolver"
	elif "Double Barrel" in weapon_name: return "double_barrel"
	elif "cappa" in weapon_name: return "cappa"
	elif "Deagle" in weapon_name: return "deagle"
	elif "Auto Pistol" in weapon_name: return "auto_pistol"
	elif "Burst Pistol" in weapon_name: return "burst_pistol"
	elif "Knife" in weapon_name: return "knife"
	return "ar15"

func has_weapon_in_slot(slot: int) -> bool:
	"""Check if player has a weapon in the specified slot"""
	if slot < 0 or slot >= weapons.size():
		return false
	return weapons[slot] != null

func get_weapon_in_slot_data(slot: int) -> Dictionary:
	"""Get weapon data from a slot for weapon swapping/dropping"""
	if slot < 0 or slot >= weapons.size() or weapons[slot] == null:
		return {}

	var weapon = weapons[slot]
	var weapon_type = get_weapon_type_from_name(weapon.name)
	var ammo = 0
	if weapon.get("current_ammo") != null:
		ammo = weapon.current_ammo

	var attachments = {}
	var cosmetics = {}
	if weapon.get("weapon_config") != null:
		var config = weapon.weapon_config
		if config and config.equipped_attachments:
			attachments = config.equipped_attachments.duplicate()
		if config:
			cosmetics["primary_material"] = config.primary_material
			cosmetics["secondary_material"] = config.secondary_material
			cosmetics["emissive_material"] = config.emissive_material

	return {
		"weapon_type": weapon_type,
		"ammo": ammo,
		"attachments": attachments,
		"cosmetics": cosmetics
	}

func add_weapon_to_slot(weapon_type: String, slot: int, ammo: int, attachments: Dictionary, cosmetics: Dictionary):
	"""Add a weapon to inventory slot (called by server after pickup)"""
	if slot < 0 or slot >= weapons.size():
		return

	# Remove old weapon if present
	if weapons[slot] != null:
		weapons[slot].queue_free()
		weapons[slot] = null

	# Create new weapon in slot
	_create_weapon_in_slot(slot, weapon_type, ammo, attachments, cosmetics)

	# Cancel camera landing effect (prevents camera drag when picking up)
	landing_camera_target = 0.0
	landing_camera_current = 0.0
	landing_camera_hold_timer = 0.0

	# Switch to picked up weapon
	switch_weapon(slot)

	# Update UI if open
	if inventory_open:
		_update_inventory_ui()

	print("[PLAYER] Added weapon to slot ", slot, ": ", weapon_type)

func _get_slot_for_weapon_type(weapon_type: String) -> int:
	"""Determine which inventory slot a weapon type should go in"""
	# Primary weapons go to slot 0 or 1 (all modular now)
	if weapon_type in [
		"test_ar15", "ar15", "ak47", "m4a1", "qbz", "lmg",  # ARs and Support
		"dmr", "spr", "heavy_sniper",  # Marksman/Sniper
		"pump_shotgun", "striker", "rapid_shotgun",  # Shotguns
		"scorpion", "mac"  # SMGs
		]:
		return 0 if weapons[0] == null else 1
	elif weapon_type in [
	"pistol", "revolver", "cappa", "double_barrel", 
	"deagle", "auto_pistol", "burst_pistol"
	]:
		return 2
	return 0

func _create_weapon_in_slot(slot: int, weapon_type: String, ammo: int, attachments: Dictionary = {}, cosmetics: Dictionary = {}):
	"""Create a weapon instance and add to inventory slot"""
	var weapon_scene
	var weapon_name = ""

	# Map weapon type to scene and name
	match weapon_type:
		"test_ar15":
			# Use modular BaseWeapon system
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "Test AR-15"
		"heavy_sniper":
			# Use modular BaseWeapon system
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "Heavy Sniper"
		"striker":
			# Use modular BaseWeapon system
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "Striker"
		"rapid_shotgun":
			# Use modular BaseWeapon system
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "Rapid Shotgun"
		"scorpion":
			# Use modular BaseWeapon system
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "Scorpion"
		"mac":
			# Use modular BaseWeapon system
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "Mac"
		"ar15":
			weapon_scene = load("res://ar15.tscn")
			weapon_name = "AR15"
		"ak47":
			weapon_scene = load("res://ak47.tscn")
			weapon_name = "AK47"
		"m4a1":
			# Use modular BaseWeapon system
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "M4A1"
		"pump_shotgun":
			# Use modular BaseWeapon system
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "Pump Shotgun"
		"spr":
			# Use modular BaseWeapon system
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "SPR"
		"dmr":
			# Use modular BaseWeapon system
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "DMR"
		"qbz":
			# Use modular BaseWeapon system
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "QBZ"
		"lmg":
			# Use modular BaseWeapon system
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "LMG"
		"dmr":
			# Use modular BaseWeapon system
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "DMR"
		"pistol":
			weapon_scene = load("res://pistol.tscn")
			weapon_name = "Pistol"
		"revolver":
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "Revolver"
		"double_barrel":
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "Double Barrel"
		"cappa":
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "cappa"
		"deagle":
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "Deagle"
		"auto_pistol":
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "Auto Pistol"
		"burst_pistol":
			weapon_scene = load("res://base_weapon.tscn")
			weapon_name = "Burst Pistol"
		"knife":
			weapon_scene = load("res://knife.tscn")
			weapon_name = "Knife"

	# Instantiate and add to camera
	if weapon_scene:
		var weapon = weapon_scene.instantiate()
		weapon.name = weapon_name

		# Initialize BaseWeapon with config if needed (for all modular weapons)
		# Only include weapons that actually use base_weapon.tscn
		var modular_weapons = ["test_ar15", "m4a1", "pump_shotgun", "spr", "qbz",
		"lmg", "dmr", "striker", "scorpion", "mac", "rapid_shotgun", "heavy_sniper",
		"revolver", "cappa", "double_barrel", "deagle", "auto_pistol", "burst_pistol"
		]
		if weapon_type in modular_weapons:
			var config = WeaponDefaults.create_default_config(weapon_name)
			# Apply saved attachments if any
			if not attachments.is_empty():
				config.equipped_attachments = attachments.duplicate()
			# Apply saved cosmetics (materials)
			if cosmetics.has("primary_material"):
				config.primary_material = cosmetics["primary_material"]
			if cosmetics.has("secondary_material"):
				config.secondary_material = cosmetics["secondary_material"]
			if cosmetics.has("emissive_material"):
				config.emissive_material = cosmetics["emissive_material"]
			weapon.initialize(config)

		camera.add_child(weapon)
		if weapon.get("current_ammo") != null:
			weapon.current_ammo = ammo
		weapons[slot] = weapon

func _find_next_available_weapon():
	"""Find and switch to next available weapon after dropping current"""
	# Check all 4 slots: [Primary, Secondary, Sidearm, Melee]
	for i in range(4):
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

func _open_pause_menu():
	"""Open the pause menu"""
	if not pause_menu:
		push_warning("PauseMenu not found! Please add pause_menu.tscn to Camera3D/UI in player.tscn")
		return
	pause_menu_open = true
	pause_menu.open_menu()

func _close_pause_menu():
	"""Close the pause menu"""
	if not pause_menu:
		return
	pause_menu_open = false
	pause_menu.close_menu()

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
	"""Get the maximum ammo for a weapon type (legacy function - modular weapons use WeaponStats)"""
	match weapon_type:
		"ar15": return 30
		"ak47": return 30
		"m4a1": return 30
		"pistol": return 15
		_: return 30  # Default for modular weapons

##############################################################################
# HEALTH SYSTEM
##############################################################################

func take_damage(amount: float, armor_mult: float = 1.0, health_mult: float = 1.0, attacker_position: Vector3 = Vector3.ZERO):
	"""Apply damage to player - depletes shield first, then health"""
	if amount <= 0:
		return

	# Immune to damage while phasing (but NOT during deactivation)
	if phase_active:
		return

	print("  [PLAYER] Taking damage:")
	print("    Base damage: ", amount)
	print("    Armor mult: ", armor_mult, "x")
	print("    Health mult: ", health_mult, "x")
	print("    Shield before: ", current_shield)
	print("    Health before: ", current_health)

	# Show damage indicator if attacker position provided
	if attacker_position != Vector3.ZERO and is_local_player:
		print("  [DAMAGE INDICATOR] Showing from take_damage, attacker at: ", attacker_position)
		_show_damage_indicator(attacker_position)

	# Reset damage timer for health regeneration
	time_since_damage = 0.0

	# Cancel plate healing when damaged
	_cancel_plate_heal()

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

	# Apply damage to shield first (with armor multiplier)
	if current_shield > 0:
		var shield_damage = min(amount, current_shield) * armor_mult
		current_shield -= shield_damage
		amount -= (shield_damage / armor_mult)  # Subtract the pre-multiplied amount
		print("    Shield damage dealt: ", shield_damage)

	# Apply remaining damage to health (with health multiplier)
	if amount > 0:
		var health_damage = amount * health_mult
		current_health -= health_damage
		print("    Health damage dealt: ", health_damage)

	print("    Shield after: ", current_shield)
	print("    Health after: ", current_health)
	current_health = max(0, current_health)

	# Update UI
	_update_health_ui()

	# Update nameplate
	update_nameplate()

	# Sync health/shield to all clients for nameplate updates
	_sync_health_shield.rpc(current_health, current_shield, max_shield)

	# Check for death
	if current_health <= 0:
		_on_player_death()

func _handle_fall_damage():
	"""Detect landing and apply fall damage based on velocity"""
	# Don't track fall damage during climbing/mantling
	if movement_state == MovementState.CLIMBING or movement_state == MovementState.MANTLING:
		was_in_air_last_frame = false
		return

	# Detect landing (was in air last frame, now on floor this frame)
	var just_landed = was_in_air_last_frame and is_on_floor()

	if just_landed:
		# Get vertical velocity magnitude from BEFORE collision (downward is negative)
		var fall_velocity = abs(velocity_before_collision.y)

		print("[FALL] Landed with velocity: ", fall_velocity, " m/s (threshold: ", FALL_DAMAGE_THRESHOLD, ")")

		# Apply camera landing rotation based on fall velocity
		# Scale from 0 to max based on velocity, with min as floor for noticeable falls
		# NEGATIVE value for downward tilt (camera.rotation.x negative = look down)
		var velocity_normalized = clamp(fall_velocity / FALL_CAMERA_VELOCITY_SCALE, 0.0, 1.0)
		var tilt_amount = velocity_normalized * FALL_CAMERA_ROTATION_MAX

		# Apply minimum tilt only if fall was noticeable (above 3 m/s)
		if fall_velocity > 3.0:
			tilt_amount = max(tilt_amount, FALL_CAMERA_ROTATION_MIN)

		landing_camera_target = -tilt_amount  # Negative for downward tilt
		landing_camera_current = 0.0  # Start from 0, will lerp to target
		landing_camera_hold_timer = FALL_CAMERA_HOLD_TIME  # Hold at max tilt briefly

		print("[FALL CAMERA] Velocity: ", fall_velocity, " m/s, Normalized: ", velocity_normalized, ", Tilt: ", tilt_amount, " rad (~", rad_to_deg(tilt_amount), " degrees)")

		# Check if velocity exceeds damage threshold
		if fall_velocity > FALL_DAMAGE_THRESHOLD:
			# Calculate fall damage
			var velocity_over_threshold = fall_velocity - FALL_DAMAGE_THRESHOLD
			var fall_damage = velocity_over_threshold * FALL_DAMAGE_MULTIPLIER

			# Apply damage directly to health (bypass shield)
			current_health -= fall_damage
			current_health = max(0, current_health)

			# Reset damage timer for health regeneration
			time_since_damage = 0.0

			# Apply movement penalty based on fall velocity
			# Higher falls = longer penalty (capped at 2x duration)
			var penalty_mult = (fall_velocity - FALL_DAMAGE_THRESHOLD) / FALL_DAMAGE_THRESHOLD
			fall_damage_penalty_timer = FALL_MOVEMENT_PENALTY_DURATION * min(penalty_mult, 2.0)

			# Update UI
			_update_health_ui()
			update_nameplate()

			print("[FALL DAMAGE] Landed at ", fall_velocity, " m/s")
			print("  Damage: ", fall_damage)
			print("  Movement penalty: ", fall_damage_penalty_timer, "s")

			# Check for death
			if current_health <= 0 and not is_dead:
				_on_player_death()

	# Update air state for next frame
	was_in_air_last_frame = not is_on_floor()

func heal(amount: float):
	"""Heal player health"""
	current_health = min(current_health + amount, MAX_HEALTH)
	_update_health_ui()
	update_nameplate()
	_sync_health_shield.rpc(current_health, current_shield, max_shield)

func regenerate_health(amount: float):
	"""Regenerate health over time"""
	current_health = min(current_health + amount, MAX_HEALTH)
	_update_health_ui()
	update_nameplate()
	_sync_health_shield.rpc(current_health, current_shield, max_shield)

func recharge_shield(amount: float):
	"""Recharge shield (for abilities/pickups)"""
	current_shield = min(current_shield + amount, max_shield)
	_update_health_ui()
	update_nameplate()
	_sync_health_shield.rpc(current_health, current_shield, max_shield)

func _update_health_ui():
	"""Update health and shield bars"""
	if health_bar:
		health_bar.value = (current_health / MAX_HEALTH) * 100.0
	if shield_bar:
		shield_bar.value = (current_shield / max_shield) * 100.0

	# Update low health vignette opacity
	if low_health_vignette and is_local_player:
		var opacity = 0.0
		if current_health < LOW_HEALTH_THRESHOLD:
			# Scale opacity from 0.0 (at 50 health) to 0.6 (at 0 health)
			# Inverted: lower health = higher opacity
			var health_ratio = current_health / LOW_HEALTH_THRESHOLD
			opacity = (1.0 - health_ratio) * 0.6  # Max opacity of 60%

		# Update shader parameter
		if low_health_vignette.material:
			low_health_vignette.material.set_shader_parameter("opacity", opacity)

##############################################################################
# PLATE HEALING SYSTEM
##############################################################################

func _start_plate_heal():
	"""Start continuous plate healing (heals until max or interrupted)"""
	# Can't heal if already at max shield
	if current_shield >= max_shield:
		print("[PLATE HEAL] Already at max shield")
		return

	# If already healing, ignore (can't restart)
	if is_healing_plate:
		print("[PLATE HEAL] Already healing")
		return

	# Start continuous healing
	is_healing_plate = true
	is_between_plates = false
	plate_heal_timer = 0.0
	between_plate_timer = 0.0

	# Unequip current weapon with animation
	if current_weapon_index >= 0 and current_weapon_index < weapons.size():
		var current_weapon = weapons[current_weapon_index]
		if current_weapon and current_weapon.get("current_stats") != null:
			var unequip_time = current_weapon.current_stats.weapon_swap_speed * 0.5
			_play_unequip_animation(current_weapon, unequip_time)

	print("[PLATE HEAL] Started continuous healing (", current_shield, " → ", max_shield, ")")

func _update_plate_heal(delta):
	"""Update plate healing progress (continuous with delays between plates)"""
	if is_between_plates:
		# In delay period between plates
		between_plate_timer += delta
		if between_plate_timer >= PLATE_HEAL_DELAY:
			# Delay finished - start next plate
			is_between_plates = false
			plate_heal_timer = 0.0
			print("[PLATE HEAL] Starting next plate (", current_shield, " → ", _get_next_plate_threshold(), ")")
	else:
		# Currently healing a plate
		plate_heal_timer += delta
		if plate_heal_timer >= PLATE_HEAL_TIME:
			# Current plate complete
			_complete_plate_heal()

func _complete_plate_heal():
	"""Complete current plate and check if more healing needed"""
	var next_threshold = _get_next_plate_threshold()
	current_shield = next_threshold
	_update_health_ui()
	print("[PLATE HEAL] Plate complete! Shield now: ", current_shield)

	# Check if at max shield
	if current_shield >= max_shield:
		# Fully healed - stop
		is_healing_plate = false
		is_between_plates = false
		plate_heal_timer = 0.0
		between_plate_timer = 0.0

		# Re-equip weapon with animation
		if current_weapon_index >= 0 and current_weapon_index < weapons.size():
			var current_weapon = weapons[current_weapon_index]
			if current_weapon:
				current_weapon.visible = true
				if current_weapon.get("current_stats") != null:
					var equip_time = current_weapon.current_stats.weapon_swap_speed * 0.5
					_play_equip_animation(current_weapon, equip_time)

		print("[PLATE HEAL] Fully healed!")
	else:
		# More plates to heal - enter delay period
		is_between_plates = true
		between_plate_timer = 0.0
		print("[PLATE HEAL] Entering delay before next plate...")

func _get_next_plate_threshold() -> float:
	"""Get the next plate threshold (multiples of 25)"""
	var current_plate = int(current_shield / SHIELD_PLATE_SIZE)
	var next_plate = current_plate + 1
	var next_threshold = next_plate * SHIELD_PLATE_SIZE
	return min(next_threshold, max_shield)

func _cancel_plate_heal():
	"""Cancel plate healing (when taking damage, aiming, shooting, or swapping weapons)"""
	if is_healing_plate or is_between_plates:
		is_healing_plate = false
		is_between_plates = false
		plate_heal_timer = 0.0
		between_plate_timer = 0.0

		# Re-equip weapon with animation
		if current_weapon_index >= 0 and current_weapon_index < weapons.size():
			var current_weapon = weapons[current_weapon_index]
			if current_weapon:
				current_weapon.visible = true
				if current_weapon.get("current_stats") != null:
					var equip_time = current_weapon.current_stats.weapon_swap_speed * 0.5
					_play_equip_animation(current_weapon, equip_time)

		print("[PLATE HEAL] Cancelled")

func _apply_armor_vest_settings():
	"""Apply armor vest settings from loadout"""
	# Get armor vest from LoadoutManager (default to STANDARD if not set)
	var armor_vest_name = LoadoutManager.current_loadout.get("armor_vest", "standard")

	# Convert string to enum
	match armor_vest_name:
		"light":
			current_armor_vest = ArmorVest.LIGHT
		"heavy":
			current_armor_vest = ArmorVest.HEAVY
		_:
			current_armor_vest = ArmorVest.STANDARD

	# Set max shield based on vest
	var num_plates = ARMOR_VEST_PLATES[current_armor_vest]
	max_shield = num_plates * SHIELD_PLATE_SIZE

	# Update plate separators if shield bar exists
	if is_local_player and shield_bar:
		_add_plate_separators()

	# Re-setup nameplate with new max shield
	if nameplate:
		var peer_id = get_multiplayer_authority()
		var player_name = nameplate.entity_name  # Keep existing name
		nameplate.setup(player_name, MAX_HEALTH, max_shield, peer_id)
		nameplate.update_bars(current_health, current_shield)

	# Sync health/shield to update nameplate on all clients
	_sync_health_shield.rpc(current_health, current_shield, max_shield)

	print("[ARMOR VEST] Applied ", armor_vest_name, " vest: ", num_plates, " plates (", max_shield, " max shield)")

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

	# Add plate separators to shield bar
	_add_plate_separators()

func _add_plate_separators():
	"""Add visual separators between shield plates"""
	# Clear existing separators if any
	for child in shield_bar.get_children():
		if child.name.begins_with("PlateSeparator"):
			child.queue_free()

	# Calculate number of separators needed (num_plates - 1)
	var num_plates = ARMOR_VEST_PLATES[current_armor_vest]
	var num_separators = num_plates - 1

	# Create separator lines
	for i in range(num_separators):
		var separator = ColorRect.new()
		separator.name = "PlateSeparator" + str(i)
		separator.color = Color(0.1, 0.1, 0.1, 0.8)  # Dark separator
		separator.mouse_filter = Control.MOUSE_FILTER_IGNORE  # Don't block mouse events

		# Position separator at plate boundaries (25%, 50%, 75% for 4 plates)
		var plate_percentage = (i + 1.0) / num_plates
		separator.anchor_left = plate_percentage
		separator.anchor_right = plate_percentage
		separator.anchor_top = 0.0
		separator.anchor_bottom = 1.0
		separator.offset_left = -1  # 2 pixel wide line (centered)
		separator.offset_right = 1

		shield_bar.add_child(separator)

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

func _create_damage_indicator():
	"""Create the damage indicator UI element - arrow pointing to attacker"""
	# Add to crosshair so it's automatically centered
	var crosshair_node = $Camera3D/UI/Crosshair

	# Create the damage indicator texture
	damage_indicator = TextureRect.new()
	damage_indicator.name = "DamageIndicator"

	# Load the texture (make sure damage_indicator.png exists in textures folder)
	var texture_path = "res://textures/damage_indicator.png"
	if ResourceLoader.exists(texture_path):
		damage_indicator.texture = load(texture_path)
		print("[DAMAGE INDICATOR] Texture loaded successfully from: ", texture_path)
	else:
		# Fallback: texture not found
		print("WARNING: damage_indicator.png not found at ", texture_path)
		print("Please add damage_indicator.png to the textures folder")
		damage_indicator.texture = null

	print("[DAMAGE INDICATOR] Created with size: ", DAMAGE_INDICATOR_SIZE)

	# Set size
	damage_indicator.size = Vector2(DAMAGE_INDICATOR_SIZE, DAMAGE_INDICATOR_SIZE)

	# Make texture expand to fill the size
	damage_indicator.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	damage_indicator.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	# Start invisible
	damage_indicator.modulate = Color(1, 1, 1, 0)

	# Add as child of crosshair first
	crosshair_node.add_child(damage_indicator)

	# Now center it on the crosshair (which is already centered)
	# Use anchors at center of crosshair
	damage_indicator.anchor_left = 0.5
	damage_indicator.anchor_right = 0.5
	damage_indicator.anchor_top = 0.5
	damage_indicator.anchor_bottom = 0.5

	# Set pivot to center for rotation (pivot is relative to top-left of control)
	damage_indicator.pivot_offset = damage_indicator.size / 2

	# Position so the center of the indicator is at the center of the crosshair
	# With anchors at 0.5, position (0,0) puts top-left at crosshair center
	# Offset by -half of ACTUAL size to center the indicator
	damage_indicator.position = -damage_indicator.size / 2

	print("[DAMAGE INDICATOR] Crosshair size: ", crosshair_node.size)
	print("[DAMAGE INDICATOR] Indicator position: ", damage_indicator.position)
	print("[DAMAGE INDICATOR] Indicator pivot: ", damage_indicator.pivot_offset)

func _find_player_by_authority(authority_id: int):
	"""Find a player node by their multiplayer authority ID"""
	var players = get_tree().get_nodes_in_group("players")
	for player in players:
		if player.get_multiplayer_authority() == authority_id:
			return player
	return null

func _show_damage_indicator(attacker_position: Vector3):
	"""Show damage indicator pointing towards the attacker"""
	if not damage_indicator:
		print("[DAMAGE INDICATOR] ERROR: damage_indicator is null!")
		return

	if not is_local_player:
		print("[DAMAGE INDICATOR] Not local player, skipping")
		return

	print("[DAMAGE INDICATOR] Called! Attacker pos: ", attacker_position, " Player pos: ", global_position)

	# Calculate direction from player to attacker in world space
	var direction_to_attacker = (attacker_position - global_position).normalized()
	print("[DAMAGE INDICATOR] Direction to attacker: ", direction_to_attacker)

	# Convert world direction to screen direction
	# Get the angle relative to where the player is looking (camera forward)
	var camera_forward = -camera.global_transform.basis.z
	var camera_right = camera.global_transform.basis.x

	# Project attacker direction onto the camera's forward/right plane
	var forward_dot = direction_to_attacker.dot(camera_forward)
	var right_dot = direction_to_attacker.dot(camera_right)

	# Calculate angle in screen space
	var angle_radians = atan2(right_dot, forward_dot)
	var angle_degrees = rad_to_deg(angle_radians) - 90

	print("[DAMAGE INDICATOR] Angle: ", angle_degrees, " degrees")

	# Rotate to point toward attacker (position is already centered via preset)
	damage_indicator.rotation_degrees = angle_degrees

	# Reset timer and show indicator
	damage_indicator_timer = DAMAGE_INDICATOR_DURATION
	damage_indicator.modulate = Color(1, 1, 1, 1)  # Fully visible
	damage_indicator.visible = true

	print("[DAMAGE INDICATOR] Visible: ", damage_indicator.visible, " Modulate: ", damage_indicator.modulate)
	print("[DAMAGE INDICATOR] Position: ", damage_indicator.position, " Size: ", damage_indicator.size)

func _update_damage_indicator(delta: float):
	"""Update and fade out the damage indicator"""
	if not damage_indicator or not is_local_player:
		return

	if damage_indicator_timer > 0:
		damage_indicator_timer -= delta

		# Fade out over time
		var alpha = damage_indicator_timer / DAMAGE_INDICATOR_DURATION
		damage_indicator.modulate = Color(1, 1, 1, alpha)

		# Hide completely when timer expires
		if damage_indicator_timer <= 0:
			damage_indicator.modulate = Color(1, 1, 1, 0)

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

	# Headshot sound
	headshot_sound = AudioStreamPlayer.new()
	headshot_sound.stream = load("res://sounds/headshot.wav")
	headshot_sound.bus = "Master"
	add_child(headshot_sound)

	# Mantle sound
	mantle_sound = AudioStreamPlayer.new()
	mantle_sound.stream = load("res://sounds/mantle.wav")
	mantle_sound.bus = "Master"
	add_child(mantle_sound)

func _create_low_health_vignette():
	"""Create red vignette overlay for low health warning"""
	var ui = $Camera3D/UI

	# Create full-screen ColorRect for vignette
	low_health_vignette = ColorRect.new()
	low_health_vignette.name = "LowHealthVignette"
	low_health_vignette.color = Color(1.0, 0.0, 0.0, 0.0)  # Red, start invisible
	low_health_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE  # Don't block mouse

	# Make it cover the full screen
	low_health_vignette.anchor_left = 0.0
	low_health_vignette.anchor_right = 1.0
	low_health_vignette.anchor_top = 0.0
	low_health_vignette.anchor_bottom = 1.0

	# Create radial gradient shader for vignette effect
	var shader = Shader.new()
	shader.code = """
shader_type canvas_item;

uniform float opacity : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	vec2 uv = UV - 0.5;  // Center coordinates
	float dist = length(uv);  // Distance from center

	// Vignette falloff (stronger at edges)
	float vignette = smoothstep(0.2, 0.8, dist);

	// Red color with vignette alpha
	COLOR = vec4(1.0, 0.0, 0.0, vignette * opacity);
}
"""

	var shader_material = ShaderMaterial.new()
	shader_material.shader = shader
	shader_material.set_shader_parameter("opacity", 0.0)

	low_health_vignette.material = shader_material

	ui.add_child(low_health_vignette)
	print("Created low health vignette overlay")

func _create_flash_overlay():
	"""Create white flash overlay for flash grenade effect"""
	var ui = $Camera3D/UI

	# Create full-screen ColorRect for flash
	flash_overlay = ColorRect.new()
	flash_overlay.name = "FlashOverlay"
	flash_overlay.color = Color(1.0, 1.0, 1.0, 0.0)  # White, start invisible
	flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE  # Don't block mouse

	# Make it cover the full screen
	flash_overlay.anchor_left = 0.0
	flash_overlay.anchor_right = 1.0
	flash_overlay.anchor_top = 0.0
	flash_overlay.anchor_bottom = 1.0

	ui.add_child(flash_overlay)
	print("Created flash overlay")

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

func _update_flash_overlay(delta):
	"""Update flash overlay opacity every frame"""
	if not flash_overlay:
		return

	var flash_opacity = 0.0
	if is_flashed and flash_timer > 0.0:
		var max_duration = 3.5  # MAX_FLASH_DURATION from tactical_grenade
		var normalized_timer = min(flash_timer / max_duration, 1.0)

		# Stay fully white for first 65% of duration, then fade during last 35%
		if normalized_timer > 0.35:
			# First 65% - full white
			flash_opacity = 1.0
		else:
			# Last 35% - fade from 1.0 to 0.0
			flash_opacity = normalized_timer / 0.35

		print("[FLASH OVERLAY] Timer: ", flash_timer, " Opacity: ", flash_opacity)

	flash_overlay.color.a = flash_opacity
	flash_overlay.visible = (flash_opacity > 0.0)

func _on_player_death():
	"""Handle player death"""
	print("Player died!")
	is_dead = true
	respawn_timer = RESPAWN_TIME
	deaths += 1  # Increment death count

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

	# Check if gunfight mode is active - if so, don't auto-respawn
	var gunfight_manager = get_node_or_null("/root/NukeTown/GunfightManager")
	if gunfight_manager and gunfight_manager.is_gunfight_mode():
		# In gunfight mode, players don't respawn until round ends
		return

	respawn_timer -= delta
	if respawn_timer <= 0.0:
		_respawn()

func _respawn():
	"""Respawn the player at a spawn point"""
	# Reset health and shield
	current_health = MAX_HEALTH
	current_shield = max_shield
	is_dead = false
	respawn_timer = 0.0

	# Reload loadout from LoadoutManager (applies any changes made in pause menu)
	if is_local_player:
		# Clear existing weapons
		for weapon in weapons:
			if weapon != null:
				weapon.queue_free()
		weapons.clear()
		for i in range(3):
			weapons.append(null)

		# Reload weapons from loadout
		_initialize_weapons()
		print("Loadout reloaded on respawn")

		# Show first weapon immediately (without animation)
		if weapons[0] != null:
			current_weapon_index = 0
			weapons[0].visible = true
			# Set to hip position immediately
			if weapons[0].get("HIP_POSITION") != null:
				weapons[0].position = weapons[0].HIP_POSITION
			weapons[0].rotation = Vector3.ZERO

	# Re-enable collision and show mesh
	collision_shape.disabled = false
	if not is_local_player:
		$PlayerMesh.visible = true

	# Show current weapon for remote players
	if not is_local_player and weapons[current_weapon_index] != null:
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

	# Sync health/shield to all clients
	_sync_health_shield.rpc(current_health, current_shield, max_shield)

	# Tell other players we respawned
	if is_local_player:
		_sync_respawn.rpc(global_position)

func gunfight_respawn(spawn_position: Vector3):
	"""Respawn player for gunfight mode at specific position"""
	# Reset health and shield
	current_health = MAX_HEALTH
	current_shield = max_shield
	is_dead = false
	respawn_timer = 0.0

	# Re-enable collision and show mesh
	collision_shape.disabled = false
	$PlayerMesh.visible = true

	# Show weapons
	for weapon in weapons:
		if weapon != null and is_instance_valid(weapon):
			weapon.visible = (weapon == weapons[current_weapon_index])

	# Teleport to spawn position
	global_position = spawn_position

	# Reset velocity
	velocity = Vector3.ZERO

	# Update health UI
	_update_health_ui()

	# Sync health/shield to all clients
	_sync_health_shield.rpc(current_health, current_shield, max_shield)

	print("[GUNFIGHT] Player ", get_multiplayer_authority(), " respawned at ", spawn_position)

##############################################################################
# MULTIPLAYER SYNCHRONIZATION
##############################################################################

@rpc("any_peer", "call_local", "unreliable")
func _sync_stance(height: float):
	"""Receive stance height from other players"""
	network_stance_height = height

@rpc("any_peer", "call_local", "reliable")
func _sync_loadout(weapon_list: Array):
	"""Sync weapon loadout from local player to remote clients"""
	# Only update for remote players
	if is_local_player:
		return

	print("[REMOTE PLAYER] Received loadout sync: ", weapon_list)

	# Resize weapons array
	weapons.resize(4)

	# Create weapons for each slot
	for i in range(weapon_list.size()):
		if i < 4:  # Only 4 weapon slots
			_create_weapon_for_slot(i, weapon_list[i])

	# Show the first weapon
	if weapons[0] != null:
		weapons[0].visible = true
		network_weapon_index = 0

	print("[REMOTE PLAYER] Loadout sync complete, weapons created")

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
func receive_damage(damage: float, armor_mult: float = 1.0, health_mult: float = 1.0):
	"""Receive damage from another player via RPC"""
	# Only apply damage on the local player (the victim)
	if is_local_player:
		take_damage(damage, armor_mult, health_mult)
		print("Received ", damage, " damage from another player (armor: ", armor_mult, "x, health: ", health_mult, "x)")

@rpc("any_peer", "call_local", "reliable")
func receive_damage_with_feedback(damage: float, shooter_id: int, armor_mult: float = 1.0, health_mult: float = 1.0, is_headshot: bool = false):
	"""Receive damage and send feedback for accurate hitmarkers"""
	# Only process on the victim's client
	if not is_local_player:
		return

	# Get health/shield BEFORE damage
	var shield_before = current_shield
	var health_before = current_health
	var total_before = shield_before + health_before

	# Apply damage
	take_damage(damage, armor_mult, health_mult)

	# Show damage indicator pointing to attacker
	print("[DAMAGE INDICATOR] receive_damage_with_feedback called, shooter_id: ", shooter_id)
	var attacker = _find_player_by_authority(shooter_id)
	print("[DAMAGE INDICATOR] Attacker found: ", attacker != null)
	if attacker:
		print("[DAMAGE INDICATOR] Attacker name: ", attacker.name, " Position: ", attacker.global_position)
		_show_damage_indicator(attacker.global_position)
	else:
		print("[DAMAGE INDICATOR] Could not find attacker with ID: ", shooter_id)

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
	_send_damage_feedback.rpc_id(1, shooter_id, hit_type, is_headshot, damage)

@rpc("any_peer", "call_local", "reliable")
func _send_damage_feedback(shooter_id: int, hit_type: String, is_headshot: bool = false, damage: float = 0.0):
	"""Victim sends damage feedback to server, server forwards to shooter"""
	# Only process on server
	if not multiplayer.is_server():
		return

	print("Server received damage feedback: '", hit_type, "' for shooter ", shooter_id, " (headshot: ", is_headshot, ", damage: ", damage, ")")

	# Find the shooter's player instance by their network authority
	var players = get_tree().get_nodes_in_group("players")
	for player in players:
		if player.get_multiplayer_authority() == shooter_id:
			# Found the shooter's player instance - send hitmarker to them
			player._receive_hit_confirmation.rpc_id(shooter_id, hit_type, is_headshot, damage)
			print("Sent hitmarker to shooter's player instance: ", player.name)
			return

	print("ERROR: Could not find shooter's player instance for peer ", shooter_id)

@rpc("any_peer", "call_local", "reliable")
func _receive_hit_confirmation(hit_type: String, is_headshot: bool = false, damage: float = 0.0):
	"""Shooter receives confirmation of hit and updates stats"""
	# Only process on the shooter's client
	if not is_local_player:
		return

	print("[STATS] Received hit confirmation: ", hit_type, " (damage: ", damage, ", headshot: ", is_headshot, ")")

	# Track stats
	if hit_type == "kill":
		kills += 1
		print("[STATS] Kills: ", kills)

	# Track damage dealt
	if damage > 0:
		damage_dealt += damage
		print("[STATS] Total damage: ", damage_dealt)

	# Show hitmarker
	if has_method("show_hitmarker"):
		show_hitmarker(hit_type)

	# Play headshot sound if it was a headshot
	if is_headshot and headshot_sound:
		headshot_sound.play()
		print("Playing headshot sound")

@rpc("any_peer", "call_local", "reliable")
func request_hit_validation(target_path: NodePath, damage: float, shooter_id: int, armor_mult: float = 1.0, health_mult: float = 1.0, is_headshot: bool = false, weapon_name: String = "Unknown"):
	"""Client requests server to validate and apply damage"""
	print("=== HIT VALIDATION REQUEST ===")
	print("  Server? ", multiplayer.is_server())
	print("  Target path: ", target_path)
	print("  Damage: ", damage)
	print("  Shooter ID: ", shooter_id)
	print("  Armor mult: ", armor_mult, "x")
	print("  Health mult: ", health_mult, "x")
	print("  Headshot: ", is_headshot)
	print("  Weapon: ", weapon_name)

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

	# Check for friendly fire (prevent teammates from damaging each other)
	# Only check if target is a player (has is_local_player property)
	if GameManager.is_team_based() and target.get("is_local_player") != null:
		var target_peer_id = target.get_multiplayer_authority()
		if GameManager.are_teammates(shooter_id, target_peer_id):
			print("  SKIP: Friendly fire blocked (teammates)")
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
		target.receive_damage_with_feedback.rpc(damage, shooter_id, armor_mult, health_mult, is_headshot)
		print("Server sent damage to player, waiting for feedback")
	else:
		# For targets: calculate hitmarker server-side (targets have synced health)
		# Apply multipliers for hit type calculation
		var effective_shield_dmg = min(damage, current_shield) * armor_mult
		var remaining_dmg = damage - min(damage, current_shield)
		var effective_health_dmg = remaining_dmg * health_mult
		var total_effective_dmg = effective_shield_dmg + effective_health_dmg

		var hit_type = "health"  # Default
		var total_health = current_health + current_shield

		if total_effective_dmg >= total_health:
			hit_type = "kill"  # Red for kill

			# Register kill in kill feed
			var killer_name = _get_player_name(shooter_id)
			var victim_name = target.name if target.get("display_name") == null else target.display_name
			# Only pass peer_id if victim is a player (has is_local_player property)
			var victim_peer_id = 0
			if target.get("is_local_player") != null:
				victim_peer_id = target.get_multiplayer_authority()
			KillFeedManager.register_kill(killer_name, weapon_name, victim_name, shooter_id, victim_peer_id)
			print("✓ Kill registered: ", killer_name, " -> ", weapon_name, " -> ", victim_name)

		elif current_shield > 0 and effective_shield_dmg >= current_shield:
			hit_type = "shield_break"  # Shield break sound + blue
		elif current_shield > 0:
			hit_type = "shield"  # Regular hit sound + blue
		else:
			hit_type = "health"  # Regular hit sound + white

		# Apply damage to target via RPC
		target.receive_damage.rpc(damage, armor_mult, health_mult)

		# Find the shooter's player instance and send hitmarker
		print("Server sending hitmarker '", hit_type, "' to shooter ", shooter_id)
		var players = get_tree().get_nodes_in_group("players")
		for player in players:
			if player.get_multiplayer_authority() == shooter_id:
				player._receive_hit_confirmation.rpc_id(shooter_id, hit_type, is_headshot, damage)
				print("Sent hitmarker to shooter's player instance: ", player.name)
				return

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

@rpc("any_peer", "unreliable_ordered")
func _sync_health_shield(health: float, shield: float, max_shld: float = 100.0):
	"""Sync health and shield values to all clients for nameplate updates"""
	# Update our local copy of this player's health/shield
	current_health = health
	current_shield = shield
	max_shield = max_shld

	# Re-setup nameplate with new max shield (in case armor vest changed)
	if nameplate:
		var peer_id = get_multiplayer_authority()
		var player_name = nameplate.entity_name  # Keep existing name
		nameplate.setup(player_name, MAX_HEALTH, max_shield, peer_id)

	# Update the nameplate on all clients
	update_nameplate()

func _on_movement_correction(corrected_position: Vector3, corrected_velocity: Vector3, moves_to_replay: Array):
	"""Handle server movement correction (rubber banding)"""
	if not is_local_player:
		return

	print("[MOVEMENT CORRECTION] Server corrected position!")
	print("  Current position: ", global_position)
	print("  Corrected position: ", corrected_position)
	print("  Difference: ", global_position.distance_to(corrected_position), "m")

	# Apply the server's authoritative position
	global_position = corrected_position
	velocity = corrected_velocity

	# TODO: Optionally replay moves that happened after the corrected frame
	# This would make rubber banding smoother by replaying inputs on top of correction
	# For now, we just snap to the corrected position

	print("[MOVEMENT CORRECTION] Position corrected - rubber banded!")

#region CLIMBING SYSTEM
func _check_climb_opportunity() -> ClimbType:
	"""
	Detect climb opportunities by raycasting forward and upward
	Returns the appropriate ClimbType based on detected ledge height
	"""
	# Use manual raycasting for more reliable detection
	var space_state = get_world_3d().direct_space_state

	# Cast forward from actual feet position (player origin is at center of capsule)
	var feet_offset = -NORMAL_HEIGHT / 2.0 + 0.1  # Feet are half height below origin
	var ray_origin = global_position + Vector3(0, feet_offset, 0)
	var ray_direction = -transform.basis.z * CLIMB_WALL_DETECT_RANGE
	var ray_end = ray_origin + ray_direction

	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.exclude = [self]  # Don't hit ourselves
	query.collision_mask = 1  # Check layer 1

	var wall_result = space_state.intersect_ray(query)

	# Check if we hit a wall
	if wall_result.is_empty():
		return ClimbType.NONE

	# Get wall collision info
	var wall_hit_point = wall_result.position
	var wall_normal = wall_result.normal

	# Check angle between player forward and wall normal
	# Wall normal points away from wall, so we check angle with our forward direction
	var player_forward = -transform.basis.z
	var angle_to_wall = rad_to_deg(player_forward.angle_to(-wall_normal))

	if angle_to_wall > CLIMB_FORWARD_ANGLE_THRESHOLD:
		# Not facing wall directly enough
		return ClimbType.NONE

	# Search upward from wall hit point to find ledge top
	# Start search slightly in front of wall to avoid hitting the wall itself
	var search_start = wall_hit_point + wall_normal * 0.1

	# Cast upward to check for ceiling
	var up_query = PhysicsRayQueryParameters3D.create(
		search_start,
		search_start + Vector3(0, CLIMB_LEDGE_SEARCH_HEIGHT, 0)
	)
	up_query.exclude = [self]
	up_query.collision_mask = 1

	var ceiling_result = space_state.intersect_ray(up_query)

	# If raycast hits something above, can't climb (ceiling in the way)
	if not ceiling_result.is_empty():
		return ClimbType.REJECTED

	# Find exact ledge top by searching upward from wall
	var ledge_found = false
	var ledge_position = Vector3.ZERO

	# Search at incrementing heights to find where the wall ends
	for height in range(int(CLIMB_LEDGE_SEARCH_HEIGHT * 10)):
		var test_height = float(height) / 10.0  # Start from hit point, go up in 0.1 increments
		var test_pos = wall_hit_point + Vector3(0, test_height, 0)

		# Cast backward into the wall to see if we're still inside it
		var back_query = PhysicsRayQueryParameters3D.create(
			test_pos + wall_normal * 0.3,  # Start in front of wall
			test_pos - wall_normal * 0.1   # Cast back into wall
		)
		back_query.exclude = [self]
		back_query.collision_mask = 1

		var back_result = space_state.intersect_ray(back_query)

		if back_result.is_empty():
			# No longer hitting the wall - we've found the top!
			ledge_found = true
			ledge_position = test_pos
			break

	if not ledge_found:
		# No ledge found within search range
		return ClimbType.REJECTED

	# Calculate height difference from player position to ledge
	var height_diff = ledge_position.y - global_position.y
	detected_climb_height = height_diff
	detected_ledge_position = ledge_position

	# Classify based on height
	# Anything from feet to head (0-2.0 units) = instant mantle
	if height_diff < NORMAL_HEIGHT:
		return ClimbType.FAST_MANTLE
	# Head to max climb height (2.0-4.0 units) = assisted climb
	elif height_diff < CLIMB_ASSISTED_MAX_HEIGHT:
		return ClimbType.ASSISTED_CLIMB
	# Above max height = climb to max then bounce back
	else:
		return ClimbType.REJECTED

func _initiate_auto_step(ledge_position: Vector3):
	"""
	Instant step-over for small obstacles
	"""
	# Calculate target position: ledge top + small forward offset
	var forward_offset = -transform.basis.z * CLIMB_HORIZONTAL_OFFSET
	var target = ledge_position + forward_offset
	target.y = ledge_position.y

	# Instant teleport to target
	global_position = target

	# Small upward velocity boost to clear edge smoothly
	velocity.y = max(velocity.y, 2.0)

func _validate_ledge_surface(ledge_position: Vector3) -> bool:
	"""Verify a ledge position has a valid upward-facing surface"""
	var space_state = get_world_3d().direct_space_state

	# Cast downward from slightly above the ledge to check the surface
	var check_start = ledge_position + Vector3.UP * 0.2
	var check_end = ledge_position + Vector3.DOWN * 0.3

	var ray_query = PhysicsRayQueryParameters3D.create(check_start, check_end)
	ray_query.exclude = [self]
	ray_query.collision_mask = 1

	var result = space_state.intersect_ray(ray_query)
	if result.is_empty():
		# No surface found at ledge position
		return false

	# Check if the surface is upward-facing
	if result.normal.y < 0.5:
		# Not upward-facing (could be upside-down, wall, etc.)
		return false

	return true

func _find_alternative_ledge_above(blocked_ledge: Vector3) -> Vector3:
	"""Search upward from a blocked ledge to find alternative valid ledges"""
	var space_state = get_world_3d().direct_space_state
	var feet_height = global_position.y - NORMAL_HEIGHT / 2.0
	var head_height = global_position.y + NORMAL_HEIGHT / 2.0
	var max_search_height = head_height + MANTLE_RANGE_ABOVE_HEAD

	# Search upward from the blocked ledge position
	var search_start = blocked_ledge.y + 0.3  # Start slightly above blocked ledge
	var search_increment = 0.2  # Check every 20cm

	# Get horizontal direction toward the blocked ledge
	var horizontal_dir = Vector3(blocked_ledge.x - global_position.x, 0, blocked_ledge.z - global_position.z).normalized()

	for i in range(int((max_search_height - search_start) / search_increment)):
		var test_height = search_start + (i * search_increment)

		# Skip if above max mantle range
		if test_height > max_search_height:
			break

		# Cast forward at this height to find surfaces
		var test_origin = global_position + Vector3(0, test_height - global_position.y, 0)
		var test_end = test_origin + horizontal_dir * 2.0

		var ray_query = PhysicsRayQueryParameters3D.create(test_origin, test_end)
		ray_query.exclude = [self]
		ray_query.collision_mask = 1

		var result = space_state.intersect_ray(ray_query)
		if not result.is_empty():
			# Found a surface - check if it's a valid ledge
			var ledge_candidate = _find_ledge_from_wall_hit(
				result.position,
				result.normal,
				feet_height,
				max_search_height,
				space_state
			)

			if ledge_candidate != Vector3.ZERO:
				# Check that this ledge is above the blocked one
				if ledge_candidate.y > blocked_ledge.y + 0.5:
					return ledge_candidate

	return Vector3.ZERO

func _is_mantle_path_clear(ledge_position: Vector3) -> bool:
	"""Check if there's enough clearance to mantle without getting stuck"""
	var space_state = get_world_3d().direct_space_state

	# Check 1: Verify no bottom surface between player and ledge
	var chest_height = global_position + Vector3(0, NORMAL_HEIGHT * 0.3, 0)
	var upward_ray = PhysicsRayQueryParameters3D.create(chest_height, ledge_position)
	upward_ray.exclude = [self]
	upward_ray.collision_mask = 1

	var upward_result = space_state.intersect_ray(upward_ray)
	if not upward_result.is_empty():
		var hit_distance = chest_height.distance_to(upward_result.position)
		var ledge_distance = chest_height.distance_to(ledge_position)

		# If we hit something before the ledge
		if hit_distance < ledge_distance - 0.3:
			# Check if it's a bottom surface (downward normal)
			if upward_result.normal.y < -0.4:
				# Hitting the underside of something - reject
				return false

	# Check 2: Verify there's standing room at the ledge destination
	var landing_check_start = ledge_position + Vector3.UP * 0.5
	var landing_check_end = ledge_position + Vector3.DOWN * 1.5

	var landing_ray = PhysicsRayQueryParameters3D.create(landing_check_start, landing_check_end)
	landing_ray.exclude = [self]
	landing_ray.collision_mask = 1

	var landing_result = space_state.intersect_ray(landing_ray)
	if landing_result.is_empty():
		# No ground at the landing spot - reject
		return false

	# Must have an upward-facing surface (lenient - allows angled surfaces)
	if landing_result.normal.y < 0.4:
		# Not a valid floor surface
		return false

	return true

func _handle_climb_system(delta):
	"""
	Check for mantle-able ledges first, otherwise start climbing
	"""
	# Handle active climb state (but not if mantling)
	if climb_in_progress and movement_state != MovementState.MANTLING:
		_update_active_climb()
		return

	# If mantling, don't interfere
	if movement_state == MovementState.MANTLING:
		return

	# Update mantle coyote time - track if ledge is in range
	if movement_state == MovementState.AIRBORNE:
		var ledge_check = _find_ledge_in_mantle_range()
		if ledge_check != Vector3.ZERO:
			# Ledge in range - reset coyote timer and store position
			last_valid_ledge = ledge_check
			time_since_ledge_in_range = 0.0
		else:
			# No ledge in range - count up coyote time
			time_since_ledge_in_range += delta

	# Only detect climbs when airborne and Space is pressed
	if movement_state != MovementState.AIRBORNE:
		return

	if not Input.is_action_just_pressed("jump"):
		return

	# Check mantle cooldown
	if time_since_last_mantle < MANTLE_COOLDOWN:
		return

	# First check if there's a ledge in mantle range (feet to head+0.25m)
	var ledge = _find_ledge_in_mantle_range()
	if ledge != Vector3.ZERO:
		# Verify the ledge itself has a valid upward-facing surface
		if not _validate_ledge_surface(ledge):
			# Invalid ledge (upside-down or no surface) - skip it
			pass
		elif _is_mantle_path_clear(ledge):
			# Valid ledge and clear path
			_initiate_fast_mantle(ledge)
			return
		else:
			# Valid ledge but path blocked - search upward for alternatives
			var alternative_ledge = _find_alternative_ledge_above(ledge)
			if alternative_ledge != Vector3.ZERO:
				# Found a valid alternative ledge higher up
				if _validate_ledge_surface(alternative_ledge) and _is_mantle_path_clear(alternative_ledge):
					_initiate_fast_mantle(alternative_ledge)
					return

	# Mantle coyote time - allow mantle if we were recently in range
	if time_since_ledge_in_range <= MANTLE_COYOTE_TIME and last_valid_ledge != Vector3.ZERO:
		# Check if path is clear before mantling
		if _is_mantle_path_clear(last_valid_ledge):
			_initiate_fast_mantle(last_valid_ledge)
			return

	# No ledge in mantle range - check if there's a wall to climb
	if _detect_wall_ahead():
		_start_optimistic_climb()

func _update_active_climb():
	"""
	Update active climb - time-based (2.5s total, slow down after 2s)
	"""
	var delta = get_physics_process_delta_time()

	# Check if Space released during climb
	if not Input.is_action_pressed("jump"):
		_cancel_climb()
		return

	# Track climb time
	climb_time += delta

	# Track height for ledge detection
	var current_height = global_position.y - climb_start_position.y
	climb_height_traveled = current_height

	# Check if we've reached max climb time
	if climb_time >= CLIMB_MAX_TIME:
		_on_optimistic_climb_finished()
		return

	# Check for ceiling above head - if head is hitting ceiling, bounce back
	var space_state = get_world_3d().direct_space_state
	var head_pos = global_position + Vector3.UP * (NORMAL_HEIGHT * 0.5)

	# Use a smaller sphere right at head position to detect ceiling contact
	var sphere = SphereShape3D.new()
	sphere.radius = 0.3  # Smaller radius

	var ceiling_check = PhysicsShapeQueryParameters3D.new()
	ceiling_check.shape = sphere
	ceiling_check.transform = Transform3D(Basis(), head_pos + Vector3.UP * 0.15)  # Closer to head
	ceiling_check.exclude = [self]
	ceiling_check.collision_mask = 1

	var ceiling_result = space_state.intersect_shape(ceiling_check)

	if not ceiling_result.is_empty():
		# Hit ceiling - bounce player back
		print("Climb blocked by ceiling - bouncing back")
		climb_in_progress = false
		movement_state = MovementState.AIRBORNE

		# Re-equip weapon immediately when hitting ceiling (force visible and re-equip)
		if current_weapon_index >= 0 and current_weapon_index < weapons.size():
			if weapons[current_weapon_index] != null:
				var current_weapon = weapons[current_weapon_index]
				# Force visible immediately to cancel any unequip animation
				current_weapon.visible = true
				var equip_time = 0.2
				if current_weapon.get("current_stats") != null:
					equip_time = current_weapon.current_stats.weapon_swap_speed * 0.3
				_play_equip_animation(current_weapon, equip_time)

		velocity.y = CLIMB_REJECT_VERTICAL_IMPULSE

		var bounce_dir = climb_wall_normal.normalized()
		velocity.x += bounce_dir.x * CLIMB_REJECT_BACKWARD_IMPULSE
		velocity.z += bounce_dir.z * CLIMB_REJECT_BACKWARD_IMPULSE
		return

	# Check for ledge in mantle range FIRST (before wall check)
	var ledge = _find_ledge_in_mantle_range()
	if ledge != Vector3.ZERO:
		# Check if path is clear before mantling
		if _is_mantle_path_clear(ledge):
			_transition_to_mantle(ledge)
			return
		else:
			# Path blocked - bounce player back like when releasing climb
			climb_in_progress = false
			movement_state = MovementState.AIRBORNE

			# Re-equip weapon immediately when mantle path is blocked (force visible and re-equip)
			if current_weapon_index >= 0 and current_weapon_index < weapons.size():
				if weapons[current_weapon_index] != null:
					var current_weapon = weapons[current_weapon_index]
					# Force visible immediately to cancel any unequip animation
					current_weapon.visible = true
					var equip_time = 0.2
					if current_weapon.get("current_stats") != null:
						equip_time = current_weapon.current_stats.weapon_swap_speed * 0.3
					_play_equip_animation(current_weapon, equip_time)

			# Add upward impulse
			velocity.y = CLIMB_REJECT_VERTICAL_IMPULSE

			# Add bounce impulse away from wall
			var bounce_dir = climb_wall_normal.normalized()
			velocity.x += bounce_dir.x * CLIMB_REJECT_BACKWARD_IMPULSE
			velocity.z += bounce_dir.z * CLIMB_REJECT_BACKWARD_IMPULSE
			return

	# Check if still against a wall (fall if not and no ledge found)
	# Use the stored climb direction instead of current facing, so player can look around
	if not _detect_wall_ahead(false, true):
		_fall_off_wall()
		return

	# Apply friction to horizontal velocity (gradual slowdown)
	var horizontal_velocity = Vector3(velocity.x, 0, velocity.z)
	var friction_amount = CLIMB_FRICTION * delta

	if horizontal_velocity.length() > 0:
		var friction_vector = horizontal_velocity.normalized() * friction_amount
		if friction_vector.length() > horizontal_velocity.length():
			# Would overshoot - just stop
			velocity.x = 0
			velocity.z = 0
		else:
			velocity.x -= friction_vector.x
			velocity.z -= friction_vector.z

	# Calculate target speed based on time
	var target_climb_speed = CLIMB_INITIAL_SPEED

	# After 2 seconds, start slowing down over the remaining 0.5 seconds
	if climb_time >= CLIMB_SLOWDOWN_TIME:
		var slowdown_duration = CLIMB_MAX_TIME - CLIMB_SLOWDOWN_TIME  # 0.5 seconds
		var time_in_slowdown = climb_time - CLIMB_SLOWDOWN_TIME
		var slowdown_progress = time_in_slowdown / slowdown_duration  # 0.0 to 1.0

		# Gradually reduce speed to 0 over the slowdown period
		target_climb_speed = CLIMB_INITIAL_SPEED * (1.0 - slowdown_progress)

	# Smoothly transition to target speed
	var transition_rate = CLIMB_ACCELERATION * delta
	velocity.y = move_toward(velocity.y, target_climb_speed, transition_rate)

func _detect_wall_ahead(check_facing: bool = true, use_climb_direction: bool = false) -> bool:
	"""
	Simple check for wall presence ahead - no height validation
	Stores wall normal in climb_wall_normal for bounce-back direction
	@param check_facing: If false, only checks for wall presence, not if player is facing it
	@param use_climb_direction: If true, uses stored climb_direction instead of current facing
	"""
	var space_state = get_world_3d().direct_space_state

	# Cast forward from feet position
	var feet_offset = -NORMAL_HEIGHT / 2.0 + 0.1
	var ray_origin = global_position + Vector3(0, feet_offset, 0)

	# Use climb direction if specified, otherwise use current facing
	var forward_dir = climb_direction if use_climb_direction else -transform.basis.z
	var ray_direction = forward_dir * CLIMB_WALL_DETECT_RANGE
	var ray_end = ray_origin + ray_direction

	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.exclude = [self]
	query.collision_mask = 1

	var wall_result = space_state.intersect_ray(query)

	if wall_result.is_empty():
		return false

	# Store wall normal for later use (bounce-back)
	climb_wall_normal = wall_result.normal

	# Skip angle check if requested (used during active climb)
	if not check_facing:
		return true

	# Check if facing wall directly enough (more forgiving now)
	var player_forward = -transform.basis.z
	var angle_to_wall = rad_to_deg(player_forward.angle_to(-climb_wall_normal))

	return angle_to_wall <= CLIMB_FORWARD_ANGLE_THRESHOLD

func _start_optimistic_climb():
	"""
	Begin upward climb movement - time-based, starts fast and slows down after 2 seconds
	"""
	movement_state = MovementState.CLIMBING
	climb_in_progress = true
	climb_start_position = global_position
	climb_height_traveled = 0.0
	climb_time = 0.0  # Reset climb timer
	climb_start_rotation = rotation.y  # Store starting rotation for look limiting
	climb_direction = -transform.basis.z  # Store forward direction at climb start

	# Unequip weapon while climbing (play animation)
	if current_weapon_index >= 0 and current_weapon_index < weapons.size():
		if weapons[current_weapon_index] != null:
			var current_weapon = weapons[current_weapon_index]
			var unequip_time = 0.2  # Fast unequip for climbing
			if current_weapon.get("current_stats") != null:
				unequip_time = current_weapon.current_stats.weapon_swap_speed * 0.3
			_play_unequip_animation(current_weapon, unequip_time)

	# Preserve horizontal momentum
	velocity.x *= CLIMB_MOMENTUM_RETENTION
	velocity.z *= CLIMB_MOMENTUM_RETENTION

	# Start with fast upward speed (or boost existing upward momentum)
	velocity.y = max(velocity.y, CLIMB_INITIAL_SPEED)

func _find_ledge_in_mantle_range() -> Vector3:
	"""
	Check if there's a ledge within mantle range (feet to head+0.25m)
	Returns ledge position if found, Vector3.ZERO otherwise
	"""
	var space_state = get_world_3d().direct_space_state

	# Calculate player bounds
	var feet_height = global_position.y - NORMAL_HEIGHT / 2.0
	var head_height = global_position.y + NORMAL_HEIGHT / 2.0
	var mantle_max_height = head_height + MANTLE_RANGE_ABOVE_HEAD

	# Cast grid of rays from camera (creates forgiving "box" detection)
	var forward_dir = -transform.basis.z
	var camera_forward = -camera.global_transform.basis.z
	var camera_right = camera.global_transform.basis.x
	var camera_up = camera.global_transform.basis.y
	var detected_ledges = []

	# Check for low ledges at body level (feet, waist, chest)
	var low_heights = [feet_height + 0.2, global_position.y - 0.5, global_position.y]
	for height in low_heights:
		var ray_origin = Vector3(global_position.x, height, global_position.z)
		var ray_end = ray_origin + forward_dir * CLIMB_WALL_DETECT_RANGE

		var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
		query.exclude = [self]
		query.collision_mask = 1

		var result = space_state.intersect_ray(query)
		if not result.is_empty():
			var ledge = _find_ledge_from_wall_hit(result.position, result.normal, feet_height, mantle_max_height, space_state)
			if ledge != Vector3.ZERO:
				var is_duplicate = false
				for existing in detected_ledges:
					if existing.position.distance_to(ledge) < 0.2:
						is_duplicate = true
						break
				if not is_duplicate:
					detected_ledges.append({
						"position": ledge,
						"normal": result.normal,
						"hit_point": result.position
					})

	# THEN: Grid of 5x5 rays from camera = 25 rays (forgiving but not too many)
	var grid_size = 5
	var spread = 0.3  # Spread in each direction (meters at 1m distance)

	for v in range(grid_size):
		for h in range(grid_size):
			# Calculate offset from center (-1 to +1)
			var h_offset = (float(h) / float(grid_size - 1) * 2.0 - 1.0) * spread
			var v_offset = (float(v) / float(grid_size - 1) * 2.0 - 1.0) * spread

			# Ray direction from camera
			var ray_dir = (camera_forward + camera_right * h_offset + camera_up * v_offset).normalized()
			var ray_origin = camera.global_position
			var ray_end = ray_origin + ray_dir * CLIMB_WALL_DETECT_RANGE

			var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
			query.exclude = [self]
			query.collision_mask = 1

			var result = space_state.intersect_ray(query)
			if not result.is_empty():
					# It's a wall - find ledge
					var ledge = _find_ledge_from_wall_hit(result.position, result.normal, feet_height, mantle_max_height, space_state)
					if ledge != Vector3.ZERO:
						# Check for duplicates
						var is_duplicate = false
						for existing in detected_ledges:
							if existing.position.distance_to(ledge) < 0.2:
								is_duplicate = true
								break
						if not is_duplicate:
							detected_ledges.append({
								"position": ledge,
								"normal": result.normal,
								"hit_point": result.position
							})

	# No ledges found
	if detected_ledges.is_empty():
		return Vector3.ZERO

	# Pick the ledge closest to where player is looking
	var best_ledge = detected_ledges[0]
	var best_dot = -999.0

	for ledge_data in detected_ledges:
		var to_ledge = (ledge_data.position - camera.global_position).normalized()
		var dot = camera_forward.dot(to_ledge)
		if dot > best_dot:
			best_dot = dot
			best_ledge = ledge_data

	# Store the wall normal for bounce-back
	climb_wall_normal = best_ledge.normal

	# Use a sphere cast upward from the detected ledge to check if there's a platform above
	# This is more forgiving than a single ray
	var sphere_shape = SphereShape3D.new()
	sphere_shape.radius = 0.3  # 30cm radius sphere

	var shape_query = PhysicsShapeQueryParameters3D.new()
	shape_query.shape = sphere_shape
	shape_query.transform = Transform3D(Basis(), best_ledge.position + Vector3.UP * 2.0)  # Check 2m above ledge
	shape_query.exclude = [self]
	shape_query.collision_mask = 1

	var shape_result = space_state.intersect_shape(shape_query)

	if not shape_result.is_empty():
		# There's something above the detected edge - search for the actual top surface
		var search_start = best_ledge.position + Vector3.UP * 5.0
		var search_end = best_ledge.position + Vector3.DOWN * 1.0

		var top_search_query = PhysicsRayQueryParameters3D.create(search_start, search_end)
		top_search_query.exclude = [self]
		top_search_query.collision_mask = 1

		var top_result = space_state.intersect_ray(top_search_query)
		if not top_result.is_empty() and top_result.normal.y > 0.7:
			# Found a top surface
			var true_ledge_height = top_result.position.y

			# Check if it's in mantle range
			if true_ledge_height >= feet_height and true_ledge_height <= mantle_max_height:
				# Use the top surface
				return top_result.position
			else:
				# Top surface out of range - can't mantle
				return Vector3.ZERO
		else:
			# No valid top surface found - can't mantle
			return Vector3.ZERO

	# Nothing above - this IS the top edge
	# FINAL CHECK: Verify player can reach this ledge from below
	# Cast from player position toward ledge to ensure no obstruction
	var player_center = global_position
	var to_ledge_dir = (best_ledge.position - player_center).normalized()
	var distance_to_ledge = player_center.distance_to(best_ledge.position)

	var obstruction_check = PhysicsRayQueryParameters3D.create(
		player_center,
		best_ledge.position
	)
	obstruction_check.exclude = [self]
	obstruction_check.collision_mask = 1

	var obstruction_result = space_state.intersect_ray(obstruction_check)
	if not obstruction_result.is_empty():
		# Something is blocking the path to the ledge
		# Check if it's the ledge itself or something in the way
		var hit_distance = player_center.distance_to(obstruction_result.position)
		if hit_distance < distance_to_ledge - 0.2:  # Hit something before reaching ledge
			# Check if we hit a bottom surface (blocking from below) - strict check
			if obstruction_result.normal.y < -0.2:
				# Hit the underside of something - reject this mantle
				return Vector3.ZERO

	# FINAL VALIDATION: Cast straight down from ledge to verify it's a top surface
	var final_check_start = best_ledge.position + Vector3.UP * 0.1
	var final_check_end = best_ledge.position + Vector3.DOWN * 0.2

	var final_ray = PhysicsRayQueryParameters3D.create(final_check_start, final_check_end)
	final_ray.exclude = [self]
	final_ray.collision_mask = 1

	var final_result = space_state.intersect_ray(final_ray)
	if not final_result.is_empty():
		# Check if this surface is upward-facing
		if final_result.normal.y < 0.5:
			# Not a valid top surface - reject
			return Vector3.ZERO
	else:
		# No surface found at ledge - reject
		return Vector3.ZERO

	return best_ledge.position

func _find_ledge_from_wall_hit(wall_hit_point: Vector3, wall_normal: Vector3, feet_height: float, mantle_max_height: float, space_state: PhysicsDirectSpaceState3D) -> Vector3:
	# FIRST: Check if we hit a bottom surface - reject immediately
	# This prevents mantling onto the underside of floating platforms
	if wall_normal.y < -0.3:  # Normal pointing significantly downward = bottom surface
		return Vector3.ZERO

	# SECOND: If hit point is above player's head, reject it
	# This prevents mantling when we bump into the bottom of overhead platforms
	var head_height = global_position.y + NORMAL_HEIGHT / 2.0
	if wall_hit_point.y > head_height + 0.5:  # Hit point is well above head
		return Vector3.ZERO

	# Check for floating platform by casting downward from multiple positions
	# This catches platforms even when we hit them at angles/edges
	var forward_dir = (wall_hit_point - global_position).normalized()
	forward_dir.y = 0
	if forward_dir.length() < 0.1:
		forward_dir = -transform.basis.z
	else:
		forward_dir = forward_dir.normalized()

	# Try multiple positions: at hit, and slightly inward toward player
	var test_positions = [
		wall_hit_point,  # Where we hit
		wall_hit_point - forward_dir * 0.3,  # 30cm toward player
		wall_hit_point - forward_dir * 0.6   # 60cm toward player
	]

	for test_pos in test_positions:
		var down_ray_start = Vector3(test_pos.x, wall_hit_point.y + 10.0, test_pos.z)
		var down_ray_end = Vector3(test_pos.x, feet_height - 0.5, test_pos.z)

		var down_query = PhysicsRayQueryParameters3D.create(down_ray_start, down_ray_end)
		down_query.exclude = [self]
		down_query.collision_mask = 1

		var down_result = space_state.intersect_ray(down_query)
		if not down_result.is_empty():
			# Found a surface - check if it's a top surface (normal points up)
			if down_result.normal.y > 0.7:  # It's a horizontal top surface
				var ledge_height = down_result.position.y
				if ledge_height >= feet_height and ledge_height <= mantle_max_height:
					# Additional check: ensure we're approaching from below, not from underneath
					# If the original hit point is above this ledge, we're hitting from below (bad)
					if wall_hit_point.y < ledge_height - 0.2:
						# We hit something below the ledge top - likely the underside
						return Vector3.ZERO
					# Found a valid platform top - return it
					return down_result.position

	# Check if we hit a horizontal surface directly
	if abs(wall_normal.y) > 0.7:
		if wall_normal.y > 0:  # Normal points up = top surface
			var ledge_height = wall_hit_point.y
			if ledge_height >= feet_height and ledge_height <= mantle_max_height:
				return wall_hit_point
		else:
			# Normal points down = bottom surface (we're underneath)
			# Don't mantle to bottom surfaces - reject this completely
			return Vector3.ZERO

	# Vertical surface (wall) - use original logic
	# Search upward from wall to find ledge top
	var search_start = wall_hit_point + wall_normal * 0.1

	# Search for ledge within mantle range (start below feet for low ledges)
	var search_start_height = feet_height - 0.5  # Start 0.5 units below feet
	var search_height = mantle_max_height - search_start_height + 1.0  # Extra margin
	for i in range(int(search_height * 10)):
		var test_height = search_start_height + float(i) / 10.0
		var test_pos = Vector3(wall_hit_point.x, test_height, wall_hit_point.z)

		# Cast backward from far forward to catch overhanging ledges
		var back_query = PhysicsRayQueryParameters3D.create(
			test_pos + wall_normal * 1.5,
			test_pos - wall_normal * 0.1
		)
		back_query.exclude = [self]
		back_query.collision_mask = 1

		var back_result = space_state.intersect_ray(back_query)

		if back_result.is_empty():
			# Found ledge top!
			var ledge_height = test_height

			# Check if ledge is within mantle range
			if ledge_height >= feet_height and ledge_height <= mantle_max_height:
				return test_pos

			# Ledge found but out of range - continue searching
			# (Don't return early, there might be valid ledges higher up)

	return Vector3.ZERO

func _check_for_ledge_nearby() -> Vector3:
	"""
	Check if there's a ledge at the current position during climb
	Returns ledge position if found, Vector3.ZERO otherwise
	"""
	var space_state = get_world_3d().direct_space_state

	# Cast forward from current position to find wall
	var ray_origin = global_position
	var ray_direction = -transform.basis.z * CLIMB_WALL_DETECT_RANGE
	var ray_end = ray_origin + ray_direction

	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.exclude = [self]
	query.collision_mask = 1

	var wall_result = space_state.intersect_ray(query)

	if wall_result.is_empty():
		# No wall ahead - might be a ledge!
		# Cast downward to find the top of the ledge
		var down_query = PhysicsRayQueryParameters3D.create(
			global_position + (-transform.basis.z * CLIMB_HORIZONTAL_OFFSET),
			global_position + (-transform.basis.z * CLIMB_HORIZONTAL_OFFSET) + Vector3(0, -1.0, 0)
		)
		down_query.exclude = [self]
		down_query.collision_mask = 1

		var ledge_result = space_state.intersect_ray(down_query)

		if not ledge_result.is_empty():
			# Found ledge surface below us
			var ledge_pos = ledge_result.position

			# Check if ledge is within reasonable mantle range
			var height_diff = abs(ledge_pos.y - global_position.y)
			if height_diff < 1.5:  # Within reasonable range
				return ledge_pos

	return Vector3.ZERO

func _transition_to_mantle(ledge_position: Vector3):
	"""
	Transition from climbing to dynamic mantle
	"""
	movement_state = MovementState.MANTLING
	mantle_phase = 1  # Phase 1: moving up
	mantle_ledge_position = ledge_position
	climb_start_position = global_position

	# Play mantle sound
	if mantle_sound:
		mantle_sound.play()

	# Camera rotation animation - tilt down then back up
	var camera_start_rotation = camera.rotation.x
	var tween = create_tween()
	tween.tween_property(camera, "rotation:x", camera_start_rotation - deg_to_rad(15), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(camera, "rotation:x", camera_start_rotation, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	# Start moving upward at constant speed
	velocity.x = 0
	velocity.z = 0
	velocity.y = MANTLE_SPEED

func _update_mantle():
	"""
	Dynamic mantle update - check if feet clear ledge, then push forward
	"""
	if mantle_phase == 1:
		# Phase 1: Moving up - check if feet are above ledge
		var feet_height = global_position.y - NORMAL_HEIGHT / 2.0

		# Check if feet have cleared the ledge height
		if feet_height >= mantle_ledge_position.y:
			mantle_phase = 2
			velocity.y = 0
			# Push forward in player direction
			var forward_dir = -transform.basis.z
			velocity.x = forward_dir.x * MANTLE_SPEED
			velocity.z = forward_dir.z * MANTLE_SPEED
		else:
			# Continue moving up at constant speed
			velocity.y = MANTLE_SPEED
			velocity.x = 0
			velocity.z = 0

	elif mantle_phase == 2:
		# Phase 2: Moving forward - push in player direction
		velocity.y = 0
		var forward_dir = -transform.basis.z
		velocity.x = forward_dir.x * MANTLE_SPEED
		velocity.z = forward_dir.z * MANTLE_SPEED

		# Check if we've moved far enough forward
		var horizontal_offset = Vector3(
			global_position.x - climb_start_position.x,
			0,
			global_position.z - climb_start_position.z
		)
		if horizontal_offset.length() > CLIMB_HORIZONTAL_OFFSET:
			_finish_mantle()

func _finish_mantle():
	"""
	Complete the mantle and return to normal movement
	"""
	mantle_phase = 0
	climb_in_progress = false
	time_since_last_mantle = 0.0  # Reset cooldown

	# Re-enable collision
	collision_layer = 1
	collision_mask = 1

	# Re-equip weapon if it was hidden from climbing
	if current_weapon_index >= 0 and current_weapon_index < weapons.size():
		if weapons[current_weapon_index] != null and not weapons[current_weapon_index].visible:
			var current_weapon = weapons[current_weapon_index]
			var equip_time = 0.2
			if current_weapon.get("current_stats") != null:
				equip_time = current_weapon.current_stats.weapon_swap_speed * 0.3
			current_weapon.visible = true
			_play_equip_animation(current_weapon, equip_time)

	# Safety check: If we ended up stuck under something, find the surface above and teleport on top
	var space_state = get_world_3d().direct_space_state

	# Cast upward from player position to detect ceiling
	var ray_start = global_position + Vector3.UP * 0.5
	var ray_end = global_position + Vector3.UP * 3.0

	var ceiling_query = PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	ceiling_query.exclude = [self]
	ceiling_query.collision_mask = 1

	var ceiling_result = space_state.intersect_ray(ceiling_query)

	if not ceiling_result.is_empty():
		var ceiling_distance = ceiling_result.position.y - global_position.y

		# If ceiling is very close (less than player height), we're stuck under something
		if ceiling_distance < NORMAL_HEIGHT * 0.8:
			# Cast DOWN from above the ceiling to find the top surface
			var top_search_start = ceiling_result.position + Vector3.UP * 2.0
			var top_search_end = ceiling_result.position + Vector3.DOWN * 0.5

			var top_query = PhysicsRayQueryParameters3D.create(top_search_start, top_search_end)
			top_query.exclude = [self]
			top_query.collision_mask = 1

			var top_result = space_state.intersect_ray(top_query)

			if not top_result.is_empty() and top_result.normal.y > 0.7:
				# Found top surface - teleport player on top
				global_position.y = top_result.position.y
				print("Mantle correction: teleported to top of surface at Y=", top_result.position.y)

	# Stop all momentum from the mantle push
	velocity = Vector3.ZERO

	if is_on_floor():
		movement_state = MovementState.GROUNDED
	else:
		movement_state = MovementState.AIRBORNE

func _on_optimistic_climb_finished():
	"""
	Called when optimistic climb reaches max height without finding ledge
	"""
	# No ledge found - bounce player back away from wall while preserving momentum
	climb_in_progress = false

	movement_state = MovementState.AIRBORNE

	# Re-equip weapon immediately when climb time runs out (force visible and re-equip)
	if current_weapon_index >= 0 and current_weapon_index < weapons.size():
		if weapons[current_weapon_index] != null:
			var current_weapon = weapons[current_weapon_index]
			# Force visible immediately to cancel any unequip animation
			current_weapon.visible = true
			var equip_time = 0.2
			if current_weapon.get("current_stats") != null:
				equip_time = current_weapon.current_stats.weapon_swap_speed * 0.3
			_play_equip_animation(current_weapon, equip_time)

	# Add upward impulse (current velocity.y is the climb speed, replace with bounce)
	velocity.y = CLIMB_REJECT_VERTICAL_IMPULSE

	# Add bounce impulse away from wall (adds to existing horizontal momentum)
	var bounce_dir = climb_wall_normal.normalized()
	velocity.x += bounce_dir.x * CLIMB_REJECT_BACKWARD_IMPULSE
	velocity.z += bounce_dir.z * CLIMB_REJECT_BACKWARD_IMPULSE

func _initiate_fast_mantle(ledge_position: Vector3):
	"""
	Dynamic mantle - pulls up until feet clear ledge, then pushes forward
	"""
	movement_state = MovementState.MANTLING
	climb_in_progress = true
	mantle_phase = 1  # Phase 1: moving up
	mantle_ledge_position = ledge_position
	climb_start_position = global_position

	# Disable collision during mantle to prevent getting stuck under platforms
	collision_layer = 0
	collision_mask = 0

	# Play mantle sound
	if mantle_sound:
		mantle_sound.play()

	# Camera rotation animation - tilt down then back up
	var camera_start_rotation = camera.rotation.x
	var tween = create_tween()
	tween.tween_property(camera, "rotation:x", camera_start_rotation - deg_to_rad(15), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(camera, "rotation:x", camera_start_rotation, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	# Start moving upward at constant speed
	velocity.x = 0
	velocity.z = 0
	velocity.y = MANTLE_SPEED

func _on_climb_finished():
	"""
	Called when climb tween completes
	"""
	climb_in_progress = false
	climb_requires_input = false
	climb_tween = null

	# Return to appropriate state
	if is_on_floor():
		movement_state = MovementState.GROUNDED
	else:
		movement_state = MovementState.AIRBORNE

func _initiate_assisted_climb(ledge_position: Vector3):
	"""
	Slower climb for tall obstacles
	"""
	movement_state = MovementState.CLIMBING
	climb_in_progress = true
	climb_requires_input = true
	climb_start_position = global_position

	# Calculate intermediate and final positions
	# First move UP to ledge height
	var up_position = Vector3(global_position.x, ledge_position.y, global_position.z)

	# Then move FORWARD onto the ledge
	var forward_offset = -transform.basis.z * CLIMB_HORIZONTAL_OFFSET
	climb_target_position = ledge_position + forward_offset
	climb_target_position.y = ledge_position.y

	# Calculate durations based on assisted climb speed (slower)
	var height_diff = up_position.y - global_position.y
	var up_duration = height_diff / ASSISTED_CLIMB_SPEED
	var forward_duration = 0.2  # Slightly slower forward movement

	# Create tween with two phases: up then forward
	if climb_tween:
		climb_tween.kill()
	climb_tween = create_tween()
	climb_tween.tween_property(self, "global_position", up_position, up_duration).set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN_OUT)
	climb_tween.tween_property(self, "global_position", climb_target_position, forward_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	climb_tween.finished.connect(_on_climb_finished)

	# Zero velocity
	velocity = Vector3.ZERO

func _cancel_climb():
	"""
	Cancel climb mid-way and bounce player back
	"""
	if climb_tween:
		climb_tween.kill()
		climb_tween = null

	climb_in_progress = false
	climb_requires_input = false

	# Bounce player back away from wall while preserving horizontal momentum
	movement_state = MovementState.AIRBORNE

	# Re-equip weapon immediately when stopping climb (force visible and re-equip)
	if current_weapon_index >= 0 and current_weapon_index < weapons.size():
		if weapons[current_weapon_index] != null:
			var current_weapon = weapons[current_weapon_index]
			# Force visible immediately to cancel any unequip animation
			current_weapon.visible = true
			var equip_time = 0.2
			if current_weapon.get("current_stats") != null:
				equip_time = current_weapon.current_stats.weapon_swap_speed * 0.3
			_play_equip_animation(current_weapon, equip_time)

	# Add upward impulse
	velocity.y = CLIMB_REJECT_VERTICAL_IMPULSE

	# Add bounce impulse away from wall (don't replace existing velocity)
	var bounce_dir = climb_wall_normal.normalized()
	velocity.x += bounce_dir.x * CLIMB_REJECT_BACKWARD_IMPULSE
	velocity.z += bounce_dir.z * CLIMB_REJECT_BACKWARD_IMPULSE

func _fall_off_wall():
	"""
	Fall off wall naturally when contact is lost - no bounce
	"""
	if climb_tween:
		climb_tween.kill()
		climb_tween = null

	climb_in_progress = false
	climb_requires_input = false

	# Re-equip weapon immediately when stopping climb (force visible and re-equip)
	if current_weapon_index >= 0 and current_weapon_index < weapons.size():
		if weapons[current_weapon_index] != null:
			var current_weapon = weapons[current_weapon_index]
			# Force visible immediately to cancel any unequip animation
			current_weapon.visible = true
			var equip_time = 0.2
			if current_weapon.get("current_stats") != null:
				equip_time = current_weapon.current_stats.weapon_swap_speed * 0.3
			_play_equip_animation(current_weapon, equip_time)

	# Just transition to airborne - preserve current velocity
	movement_state = MovementState.AIRBORNE
	# velocity preserved as-is, gravity will take over

func _reject_climb():
	"""
	Climb to max height then bounce player back when wall is too high
	"""
	movement_state = MovementState.CLIMBING
	climb_in_progress = true
	climb_start_position = global_position

	# Climb to max height first
	var max_climb_position = global_position + Vector3(0, CLIMB_ASSISTED_MAX_HEIGHT, 0)

	# Calculate duration
	var up_duration = CLIMB_ASSISTED_MAX_HEIGHT / ASSISTED_CLIMB_SPEED

	# Create tween to climb to max height
	if climb_tween:
		climb_tween.kill()
	climb_tween = create_tween()
	climb_tween.tween_property(self, "global_position", max_climb_position, up_duration).set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN_OUT)
	climb_tween.finished.connect(_on_rejection_climb_finished)

	velocity = Vector3.ZERO

func _on_rejection_climb_finished():
	"""
	Called when rejection climb reaches max height - apply bounce back
	"""
	climb_in_progress = false
	climb_tween = null

	# Now bounce back away from wall while preserving momentum
	movement_state = MovementState.AIRBORNE

	# Re-equip weapon immediately when kicked off from head bump (force visible and re-equip)
	if current_weapon_index >= 0 and current_weapon_index < weapons.size():
		if weapons[current_weapon_index] != null:
			var current_weapon = weapons[current_weapon_index]
			# Force visible immediately to cancel any unequip animation
			current_weapon.visible = true
			var equip_time = 0.2
			if current_weapon.get("current_stats") != null:
				equip_time = current_weapon.current_stats.weapon_swap_speed * 0.3
			_play_equip_animation(current_weapon, equip_time)

	# Add upward impulse
	velocity.y = CLIMB_REJECT_VERTICAL_IMPULSE

	# Add bounce impulse away from wall (don't replace existing velocity)
	var bounce_dir = climb_wall_normal.normalized()
	velocity.x += bounce_dir.x * CLIMB_REJECT_BACKWARD_IMPULSE
	velocity.z += bounce_dir.z * CLIMB_REJECT_BACKWARD_IMPULSE
#endregion

##############################################################################
# KILL FEED HELPERS
##############################################################################

func _get_player_name(peer_id: int) -> String:
	"""Get player name from Steam or multiplayer system"""
	# Check if this is the local player (for single player and local client in multiplayer)
	if is_multiplayer_authority():
		# This is the local player, get our Steam name
		return SteamManager.get_username()

	# Try to get Steam name by peer ID (for other players in multiplayer)
	if peer_id == SteamManager.get_steam_id():
		return SteamManager.get_username()

	# Try to get from MultiplayerManager players dict
	if MultiplayerManager.players.has(peer_id):
		return MultiplayerManager.players[peer_id].name

	# Fallback to peer ID
	return "Player " + str(peer_id)

##############################################################################
# NAMEPLATE SYSTEM
##############################################################################

var currently_looked_at_entity = null  # Track what we're looking at

func _create_player_nameplate():
	"""Create and setup the player nameplate"""
	nameplate = nameplate_scene.instantiate()
	add_child(nameplate)

	# Position above player's head
	nameplate.position = Vector3(0, 0.75, 0)

	# Get player name from Steam
	var player_name = "Player"
	var peer_id = get_multiplayer_authority()

	if peer_id == SteamManager.get_steam_id():
		player_name = SteamManager.get_username()
	elif MultiplayerManager.players.has(peer_id):
		player_name = MultiplayerManager.players[peer_id].name
	else:
		player_name = "Player " + str(peer_id)

	# Setup nameplate data
	nameplate.setup(player_name, MAX_HEALTH, max_shield, peer_id)
	nameplate.update_bars(current_health, current_shield)

	# Initially hidden (will show when other players look at this player)
	nameplate.hide_nameplate()

func update_nameplate():
	"""Update nameplate with current health/shield"""
	if nameplate:
		nameplate.update_bars(current_health, current_shield)

func _update_nameplate_visibility():
	"""Raycast to detect entities and show their nameplates"""
	if not camera:
		return

	var local_peer_id = get_multiplayer_authority()

	# ALWAYS show teammate nameplates (in team-based modes)
	if GameManager.is_team_based():
		var all_players = get_tree().get_nodes_in_group("players")
		for player in all_players:
			if player == self:
				continue  # Skip self

			var player_peer_id = player.get_multiplayer_authority()
			var is_teammate = GameManager.are_teammates(local_peer_id, player_peer_id)

			if is_teammate and player.get("nameplate"):
				# Always show teammate nameplates
				player.nameplate.show_nameplate()

	# Create raycast from camera center (for non-teammates)
	var space_state = get_world_3d().direct_space_state
	var camera_pos = camera.global_position
	var camera_forward = -camera.global_transform.basis.z
	var raycast_distance = 50.0  # Max distance to show nameplates

	var ray_query = PhysicsRayQueryParameters3D.create(
		camera_pos,
		camera_pos + camera_forward * raycast_distance
	)
	ray_query.exclude = [self]
	ray_query.collision_mask = 1  # Same as bullet collision

	var result = space_state.intersect_ray(ray_query)

	# Hide previous nameplate if we stopped looking at it (only for non-teammates)
	if currently_looked_at_entity and currently_looked_at_entity != result.get("collider"):
		if currently_looked_at_entity.has_method("update_nameplate"):
			if currently_looked_at_entity.get("nameplate"):
				# Don't hide if it's a teammate
				var entity_peer_id = currently_looked_at_entity.get_multiplayer_authority()
				var is_teammate = GameManager.is_team_based() and GameManager.are_teammates(local_peer_id, entity_peer_id)
				if not is_teammate:
					currently_looked_at_entity.nameplate.hide_nameplate()
		currently_looked_at_entity = null

	# Show nameplate of entity we're looking at (for non-teammates)
	if result:
		var hit_entity = result.collider

		# Check if entity has a nameplate
		if hit_entity and hit_entity.has_method("update_nameplate"):
			if hit_entity.get("nameplate"):
				hit_entity.nameplate.show_nameplate()
				currently_looked_at_entity = hit_entity

##############################################################################
# UI SYSTEMS
##############################################################################

func _setup_scoreboard():
	"""Create and configure the scoreboard for local player"""
	# Load the scoreboard script
	var scoreboard_script = load("res://scoreboard.gd")
	if not scoreboard_script:
		print("[SCOREBOARD] Error: Could not load scoreboard.gd")
		return

	# Create scoreboard instance
	scoreboard = Control.new()
	scoreboard.set_script(scoreboard_script)
	scoreboard.name = "Scoreboard"

	# Add to UI
	var ui = $Camera3D/UI
	if ui:
		ui.add_child(scoreboard)
		print("[SCOREBOARD] Scoreboard created and added to UI")
	else:
		print("[SCOREBOARD] Error: Could not find UI node")

func _setup_minimap():
	"""Create and configure the minimap for local player"""
	# Load the minimap script
	var minimap_script = load("res://minimap.gd")
	if not minimap_script:
		print("[MINIMAP] Error: Could not load minimap.gd")
		return

	# Create minimap instance
	var minimap = Control.new()
	minimap.set_script(minimap_script)
	minimap.name = "Minimap"

	# Add to UI
	var ui = $Camera3D/UI
	if ui:
		ui.add_child(minimap)
		# Set player reference
		minimap.set_player(self)
		print("[MINIMAP] Minimap created and added to UI")
	else:
		print("[MINIMAP] Error: Could not find UI node")

func _setup_large_map():
	"""Create and configure the large map for local player"""
	# Create large map instance (LargeMap is defined in large_map.gd with class_name)
	large_map = LargeMap.new()
	large_map.name = "LargeMap"

	# Add to UI
	var ui = $Camera3D/UI
	if ui:
		ui.add_child(large_map)
		# Set player reference
		large_map.set_player(self)
		print("[LARGE MAP] Large map created and added to UI")
	else:
		print("[LARGE MAP] Error: Could not find UI node")

func _setup_ping_container():
	"""Create container for ping markers"""
	ping_container = Control.new()
	ping_container.name = "PingContainer"
	ping_container.mouse_filter = Control.MOUSE_FILTER_IGNORE  # Don't block mouse input

	# Fill the entire screen
	ping_container.set_anchors_preset(Control.PRESET_FULL_RECT)

	# Add to UI
	var ui = $Camera3D/UI
	if ui:
		ui.add_child(ping_container)
		print("[PING] Ping container created")
	else:
		print("[PING] Error: Could not find UI node")

##############################################################################
# PING SYSTEM
##############################################################################

func _create_ping():
	"""Create a ping at the aimed location, or delete existing ping if looking at it"""
	if not camera:
		return

	# Check if we're looking at an existing ping
	if current_ping and _is_looking_at_ping():
		# Delete the ping
		_remove_current_ping()
		# Send delete command to teammates
		_delete_ping_for_teammates.rpc()
		return

	# Raycast from camera center
	var space_state = get_world_3d().direct_space_state
	var camera_pos = camera.global_position
	var camera_forward = -camera.global_transform.basis.z
	var raycast_distance = 1000.0

	var ray_query = PhysicsRayQueryParameters3D.create(
		camera_pos,
		camera_pos + camera_forward * raycast_distance
	)
	ray_query.exclude = [self]
	ray_query.collision_mask = 1

	var result = space_state.intersect_ray(ray_query)

	if result:
		var ping_position = result.position
		var pinger_name = _get_player_name(get_multiplayer_authority())

		# Remove old ping before creating new one
		_remove_current_ping()

		# Create ping locally
		_spawn_ping(ping_position, pinger_name)

		# Send to teammates via RPC
		_send_ping_to_teammates.rpc(ping_position, pinger_name, get_multiplayer_authority(), 0)

func _create_danger_ping():
	"""Create a danger ping at the aimed location (up to 3 danger pings)"""
	if not camera:
		return

	# Check if we already have 3 danger pings
	# Clean up invalid pings first
	danger_pings = danger_pings.filter(func(p): return is_instance_valid(p))

	if danger_pings.size() >= 3:
		# Remove oldest danger ping
		var oldest = danger_pings[0]
		if is_instance_valid(oldest):
			oldest.queue_free()
		danger_pings.remove_at(0)

	# Raycast from camera center
	var space_state = get_world_3d().direct_space_state
	var camera_pos = camera.global_position
	var camera_forward = -camera.global_transform.basis.z
	var raycast_distance = 1000.0

	var ray_query = PhysicsRayQueryParameters3D.create(
		camera_pos,
		camera_pos + camera_forward * raycast_distance
	)
	ray_query.exclude = [self]
	ray_query.collision_mask = 1

	var result = space_state.intersect_ray(ray_query)

	if result:
		var ping_position = result.position
		var pinger_name = _get_player_name(get_multiplayer_authority())

		# Create danger ping locally
		_spawn_ping(ping_position, pinger_name, 1)  # 1 = DANGER type

		# Send to teammates via RPC
		_send_ping_to_teammates.rpc(ping_position, pinger_name, get_multiplayer_authority(), 1)

func _create_temporary_ping():
	"""Create a temporary ping (yellow, no name) while waiting for potential double-click"""
	if not camera:
		return

	# Raycast from camera center
	var space_state = get_world_3d().direct_space_state
	var camera_pos = camera.global_position
	var camera_forward = -camera.global_transform.basis.z
	var raycast_distance = 1000.0

	var ray_query = PhysicsRayQueryParameters3D.create(
		camera_pos,
		camera_pos + camera_forward * raycast_distance
	)
	ray_query.exclude = [self]
	ray_query.collision_mask = 1

	var result = space_state.intersect_ray(ray_query)

	if result:
		var ping_position = result.position
		var pinger_name = _get_player_name(get_multiplayer_authority())

		# Remove old temporary ping if it exists
		_remove_temporary_ping()

		# Create temporary ping locally
		_spawn_ping(ping_position, pinger_name, 2)  # 2 = TEMPORARY type

		print("[PING] Created temporary ping at ", ping_position)

func _remove_temporary_ping():
	"""Remove the temporary ping"""
	if temporary_ping and is_instance_valid(temporary_ping):
		temporary_ping.queue_free()
		temporary_ping = null
		print("[PING] Removed temporary ping")

func _finalize_temporary_ping():
	"""Convert temporary ping to normal ping and make it the current ping"""
	if not temporary_ping or not is_instance_valid(temporary_ping):
		return

	# Convert to normal ping (adds username label)
	temporary_ping.convert_to_normal()

	# Remove old current ping before replacing
	_remove_current_ping()

	# Make temporary ping the new current ping
	current_ping = temporary_ping
	temporary_ping = null

	# Send to teammates as normal ping
	var ping_pos = current_ping.world_position
	var ping_name = current_ping.player_name
	_send_ping_to_teammates.rpc(ping_pos, ping_name, get_multiplayer_authority(), 0)

	print("[PING] Finalized temporary ping as normal ping")

@rpc("any_peer", "call_remote", "reliable")
func _send_ping_to_teammates(ping_position: Vector3, pinger_name: String, pinger_peer_id: int, ping_type: int = 0):
	"""Receive ping from teammate and display it"""
	# Only show pings from teammates
	if GameManager.is_team_based():
		var local_peer_id = get_multiplayer_authority()
		if not GameManager.are_teammates(pinger_peer_id, local_peer_id):
			# Not a teammate, don't show ping
			return

	# Remove old ping before creating new one (only for normal pings)
	if ping_type == 0:  # NORMAL ping
		_remove_current_ping()
	else:  # DANGER ping
		# Clean up invalid danger pings
		danger_pings = danger_pings.filter(func(p): return is_instance_valid(p))

		# Remove oldest if we have 3
		if danger_pings.size() >= 3:
			var oldest = danger_pings[0]
			if is_instance_valid(oldest):
				oldest.queue_free()
			danger_pings.remove_at(0)

	# Spawn the ping
	_spawn_ping(ping_position, pinger_name, ping_type)

@rpc("any_peer", "call_remote", "reliable")
func _delete_ping_for_teammates():
	"""Receive command to delete ping from teammate"""
	_remove_current_ping()

func _spawn_ping(ping_position: Vector3, pinger_name: String, ping_type: int = 0):
	"""Spawn a ping UI element at the given position"""
	if not ping_container:
		return

	var ping = ping_scene.instantiate()
	ping_container.add_child(ping)
	ping.setup(ping_position, pinger_name, ping_type)

	# Track ping based on type
	if ping_type == 1:  # DANGER ping
		danger_pings.append(ping)
		print("[PING] Created danger ping at ", ping_position)
	elif ping_type == 2:  # TEMPORARY ping
		temporary_ping = ping
		print("[PING] Created temporary ping at ", ping_position)
	else:  # NORMAL ping
		current_ping = ping
		print("[PING] Created ping at ", ping_position, " from ", pinger_name)

func _remove_current_ping():
	"""Remove the current active ping"""
	if current_ping and is_instance_valid(current_ping):
		current_ping.queue_free()
		current_ping = null
		print("[PING] Removed ping")

func _is_looking_at_ping() -> bool:
	"""Check if player is looking at/near the current ping"""
	if not current_ping or not camera:
		return false

	# Get screen center (crosshair position)
	var viewport_size = get_viewport().get_visible_rect().size
	var screen_center = viewport_size / 2

	# Get ping's screen position
	var ping_screen_pos = current_ping.position

	# Calculate distance between crosshair and ping on screen
	var distance = screen_center.distance_to(ping_screen_pos)

	# If within 50 pixels, consider it "looking at the ping"
	const LOOK_THRESHOLD = 50.0
	return distance < LOOK_THRESHOLD
