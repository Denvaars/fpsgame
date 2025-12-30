##############################################################################
# Weapon Stats Resource
# Defines all modifiable weapon parameters
##############################################################################

extends Resource
class_name WeaponStats

#region CORE FIRING
@export var damage: float = 20.0
@export var fire_rate: float = 0.1  # Time between shots in seconds (hipfire) / cooldown after burst
@export var ads_fire_rate_mult: float = 1.0  # Multiplier for fire_rate when ADS (1.0 = same, 2.0 = 2x slower when ADS)
@export_enum("FULL_AUTO", "SEMI_AUTO", "BURST") var fire_type: String = "FULL_AUTO"
@export var burst_count: int = 3  # Only used if fire_type is BURST
@export var burst_fire_rate: float = 0.08  # Time between shots WITHIN a burst
@export_enum("FULL_AUTO", "SEMI_AUTO", "BURST") var fire_mode: String = "FULL_AUTO"
#endregion

#region BALLISTICS
@export var bullet_velocity: float = 1000.0  # m/s - projectile speed
@export var bullet_drop: float = 9.8  # m/s^2 - gravity affecting bullet (lower = flatter trajectory)
@export var effective_range: float = 50.0  # meters - range where full damage is dealt
@export var damage_falloff_rate: float = 2.0  # Damage lost per 5 meters beyond effective range
@export_range(0.0, 1.0) var damage_falloff_minimum: float = 0.5  # Minimum damage multiplier
@export var headshot_mult: float = 2.0  # Headshot damage multiplier
@export var armor_damage_mult: float = 1.0  # Damage multiplier vs armor
@export var health_damage_mult: float = 1.0  # Damage multiplier vs health

## SHOTGUN PELLET SYSTEM
@export var pellet_count: int = 1  # Number of pellets per shot (1 = single bullet, 8+ = shotgun). Total damage is divided evenly among pellets.
@export var pellet_damage: float = 0.0  # DEPRECATED: No longer used. Use 'damage' instead (automatically divided by pellet_count)
#endregion

#region ACCURACY
@export var spread_growth_rate: float = 0.003  # Spread added per shot
@export var spread_recovery_rate: float = 0.3  # Spread recovered per second
@export var max_spread: float = 0.15  # Maximum spread angle in radians
@export var base_spread: float = 0.0  # Minimum inherent spread (for shotguns)
#endregion

#region RECOIL STRENGTH
@export var vertical_recoil: float = 0.05  # Upward camera kick per shot
@export var horizontal_recoil: float = 0.02  # Horizontal camera kick per shot
@export_range(0.0, 1.0) var recoil_randomness: float = 0.5  # Random variation in recoil pattern
#endregion

#region RECOIL BEHAVIOR
@export var recoil_recovery_speed: float = 4.0  # How fast camera returns to position
@export_range(0.0, 1.0) var crouch_recoil_mult: float = 0.05  # Recoil multiplier while crouching (lower = less recoil)
#endregion

#region HANDLING
@export var ads_speed: float = 15.0  # ADS transition speed
@export var sprint_to_fire_time: float = 0.2  # Delay after sprint before can fire
@export var weapon_swap_speed: float = 0.5  # Time to switch to this weapon
@export var reload_time: float = 1.8  # Time to reload in seconds
#endregion

#region MOBILITY
@export_range(0.0, 2.0) var movement_speed_mult: float = 1.0  # Movement speed multiplier while holding weapon
@export_range(0.0, 1.0) var ads_movement_speed_mult: float = 0.6  # Movement speed multiplier while ADS
#endregion

#region MAGAZINE
@export var mag_capacity: int = 30  # Ammo capacity
@export_enum("MAG", "BULLET") var reload_type: String = "MAG"  # Reload style
@export var ammo_type: String = "5.56"  # Ammo type (for compatibility/balance)
#endregion

#region MUZZLE
@export var muzzle_flash_size: float = 1.0  # Muzzle flash size multiplier
@export var muzzle_sound_radius: float = 50.0  # How far muzzle sound travels (for stealth)
#endregion

#region OPTICS
@export var ads_zoom: float = 60.0  # FOV when aiming down sights
#endregion

## Creates a deep copy of this WeaponStats resource
func duplicate_stats() -> WeaponStats:
	var copy = WeaponStats.new()

	# Core firing
	copy.damage = damage
	copy.fire_rate = fire_rate
	copy.ads_fire_rate_mult = ads_fire_rate_mult
	copy.fire_type = fire_type
	copy.burst_count = burst_count
	copy.burst_fire_rate = burst_fire_rate
	copy.fire_mode = fire_mode

	# Ballistics
	copy.bullet_velocity = bullet_velocity
	copy.effective_range = effective_range
	copy.damage_falloff_rate = damage_falloff_rate
	copy.damage_falloff_minimum = damage_falloff_minimum
	copy.headshot_mult = headshot_mult
	copy.armor_damage_mult = armor_damage_mult
	copy.health_damage_mult = health_damage_mult
	copy.pellet_count = pellet_count
	copy.pellet_damage = pellet_damage

	# Accuracy
	copy.spread_growth_rate = spread_growth_rate
	copy.spread_recovery_rate = spread_recovery_rate
	copy.max_spread = max_spread
	copy.base_spread = base_spread

	# Recoil strength
	copy.vertical_recoil = vertical_recoil
	copy.horizontal_recoil = horizontal_recoil
	copy.recoil_randomness = recoil_randomness

	# Recoil behavior
	copy.recoil_recovery_speed = recoil_recovery_speed
	copy.crouch_recoil_mult = crouch_recoil_mult

	# Handling
	copy.ads_speed = ads_speed
	copy.sprint_to_fire_time = sprint_to_fire_time
	copy.weapon_swap_speed = weapon_swap_speed
	copy.reload_time = reload_time

	# Mobility
	copy.movement_speed_mult = movement_speed_mult
	copy.ads_movement_speed_mult = ads_movement_speed_mult

	# Magazine
	copy.mag_capacity = mag_capacity
	copy.reload_type = reload_type
	copy.ammo_type = ammo_type

	# Muzzle
	copy.muzzle_flash_size = muzzle_flash_size
	copy.muzzle_sound_radius = muzzle_sound_radius

	# Optics
	copy.ads_zoom = ads_zoom

	return copy
