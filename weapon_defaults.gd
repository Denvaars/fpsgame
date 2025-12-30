##############################################################################
# Weapon Defaults
# Helper class to create default weapon configurations
##############################################################################

extends Node
class_name WeaponDefaults

## Create default AR-15 configuration
static func create_ar15_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "ar15"
	config.weapon_name = "AR-15"
	config.base_mesh_path = "res://models/Base/ar15.glb"

	# Create base stats
	var stats = WeaponStats.new()

	# Core firing
	stats.damage = 17.0
	stats.fire_rate = 0.08
	stats.fire_type = "FULL_AUTO"
	stats.burst_count = 3
	stats.fire_mode = "FULL_AUTO"

	# Ballistics
	stats.bullet_velocity = 900.0
	stats.bullet_drop = 9.8  # Standard gravity
	stats.effective_range = 50.0
	stats.damage_falloff_rate = 2.0  # Damage lost per 5m beyond effective range
	stats.damage_falloff_minimum = 0.6
	stats.headshot_mult = 2.0
	stats.armor_damage_mult = 1.0
	stats.health_damage_mult = 1.0

	# Accuracy
	stats.spread_growth_rate = 0.003
	stats.spread_recovery_rate = 0.3
	stats.max_spread = 0.15

	# Recoil
	stats.vertical_recoil = 0.05
	stats.horizontal_recoil = 0.02
	stats.recoil_randomness = 0.3
	stats.recoil_recovery_speed = 4.0
	stats.crouch_recoil_mult = 0.7
	print("[WEAPON DEFAULTS DEBUG] Test AR-15 crouch_recoil_mult set to: ", stats.crouch_recoil_mult)

	# Handling
	stats.ads_speed = 15.0
	stats.sprint_to_fire_time = 0.2
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 1.8

	# Mobility
	stats.movement_speed_mult = 1.0
	stats.ads_movement_speed_mult = 0.6

	# Magazine
	stats.mag_capacity = 30
	stats.reload_type = "MAG"
	stats.ammo_type = "5.56"

	# Muzzle
	stats.muzzle_flash_size = 1.0
	stats.muzzle_sound_radius = 50.0

	# Optics
	stats.ads_zoom = 60.0

	config.base_stats = stats

	# Initialize sockets
	config.initialize_default_sockets()
	config.initialize_default_attachments()

	return config
	
#qbz
static func create_qbz_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "qbz"
	config.weapon_name = "QBZ"
	config.base_mesh_path = "res://models/Base/qbz.glb"

	var stats = WeaponStats.new()

	# Core firing
	stats.damage = 19.0
	stats.fire_rate = 0.09
	stats.fire_type = "FULL_AUTO"
	stats.burst_count = 3
	stats.fire_mode = "FULL_AUTO"

	# Ballistics
	stats.bullet_velocity = 500.0
	stats.bullet_drop = 9.8  # Standard gravity
	stats.effective_range = 5.0
	stats.damage_falloff_rate = 2.0  # Damage lost per 5m beyond effective range
	stats.damage_falloff_minimum = 0.6
	stats.headshot_mult = 2.0
	stats.armor_damage_mult = 1.0
	stats.health_damage_mult = 1.0

	# Accuracy
	stats.spread_growth_rate = 0.003
	stats.spread_recovery_rate = 0.3
	stats.max_spread = 0.15

	# Recoil
	stats.vertical_recoil = 0.05
	stats.horizontal_recoil = 0.02
	stats.recoil_randomness = 0.3
	stats.recoil_recovery_speed = 4.0
	stats.crouch_recoil_mult = 0.7

	# Handling
	stats.ads_speed = 15.0
	stats.sprint_to_fire_time = 0.2
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 1.8

	# Mobility
	stats.movement_speed_mult = 1.0
	stats.ads_movement_speed_mult = 0.6

	# Magazine
	stats.mag_capacity = 30
	stats.reload_type = "MAG"
	stats.ammo_type = "5.56"

	# Muzzle
	stats.muzzle_flash_size = 1.0
	stats.muzzle_sound_radius = 50.0

	# Optics
	stats.ads_zoom = 60.0

	config.base_stats = stats

	# Initialize sockets
	config.initialize_default_sockets()
	config.initialize_default_attachments()

	# Add default attachments for testing automatic positioning
	config.equipped_attachments["barrel"] = "barrel_standard"
	config.equipped_attachments["muzzle"] = "muzzle_suppressor"
	config.equipped_attachments["optic"] = "optic_reflex"

	return config

static func create_lmg_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "lmg"
	config.weapon_name = "LMG"
	config.base_mesh_path = "res://models/Base/lmg.glb"

	var stats = WeaponStats.new()

	# Core firing
	stats.damage = 25.0
	stats.fire_rate = 0.11
	stats.fire_type = "FULL_AUTO"
	stats.burst_count = 3
	stats.fire_mode = "FULL_AUTO"

	# Ballistics
	stats.bullet_velocity = 500.0
	stats.bullet_drop = 9.8  # Standard gravity
	stats.effective_range = 5.0
	stats.damage_falloff_rate = 2.0  # Damage lost per 5m beyond effective range
	stats.damage_falloff_minimum = 0.6
	stats.headshot_mult = 2.0
	stats.armor_damage_mult = 1.0
	stats.health_damage_mult = 1.0

	# Accuracy
	stats.spread_growth_rate = 0.003
	stats.spread_recovery_rate = 0.3
	stats.max_spread = 0.15

	# Recoil
	stats.vertical_recoil = 0.02
	stats.horizontal_recoil = 0.005
	stats.recoil_randomness = 0.3
	stats.recoil_recovery_speed = 4.0
	stats.crouch_recoil_mult = 0.7

	# Handling
	stats.ads_speed = 15.0
	stats.sprint_to_fire_time = 0.2
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 3

	# Mobility
	stats.movement_speed_mult = 0.8
	stats.ads_movement_speed_mult = 0.6

	# Magazine
	stats.mag_capacity = 30
	stats.reload_type = "MAG"
	stats.ammo_type = "5.56"

	# Muzzle
	stats.muzzle_flash_size = 1.0
	stats.muzzle_sound_radius = 50.0

	# Optics
	stats.ads_zoom = 60.0

	config.base_stats = stats

	config.initialize_sockets(["muzzle", "barrel", "optic", "stock", "rear_grip", "foregrip", "underbarrel", "magazine", "hop_up", "ammo_type"])
	config.initialize_default_attachments()

	config.allowed_attachments = {
		# Magazine: Pistols use clips
		"magazine": [
			"mag_standard",
			"mag_speed",
			"mag_compact",
			"mag_drum",
			"mag_extended",
			"mag_heavy"
		],
		"muzzle": [
			"muzzle_suppressor",
			"muzzle_boost",
			"muzzle_brake",
			"muzzle_compensator",
			"muzzle_flash_hider",
			"muzzle_none"
		],
		"ammo_type": [
			"ammo_standard",
			"ammo_subsonic",
			"ammo_hypersonic",
			"ammo_hollowpoint",
			"ammo_armorpiercing",
			"ammo_incendiary"
		],
	}

	# Add default attachments for testing automatic positioning
	config.equipped_attachments["barrel"] = "barrel_standard"
	config.equipped_attachments["optic"] = "optic_red_dot"
	config.equipped_attachments["magazine"] = "mag_heavy"
	config.equipped_attachments["stock"] = "stock_standard"
	config.equipped_attachments["rear_grip"] = "rear_grip_standard"
	config.equipped_attachments["muzzle"] = "muzzle_none"
	
	return config

## Create default AK-47 configuration
static func create_ak47_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "ak47_new"
	config.weapon_name = "AK-47 New"
	config.base_mesh_path = "res://ak67.glb"

	var stats = WeaponStats.new()

	# Core firing
	stats.damage = 27.0
	stats.fire_rate = 0.12
	stats.fire_type = "FULL_AUTO"

	# Ballistics
	stats.bullet_velocity = 715.0
	stats.bullet_drop = 1.0  # Standard gravity
	stats.effective_range = 55.0
	stats.damage_falloff_rate = 3.0  # Damage lost per 5m beyond effective range
	stats.damage_falloff_minimum = 0.5
	stats.headshot_mult = 2.0
	stats.armor_damage_mult = 1.1
	stats.health_damage_mult = 1.0

	# Accuracy
	stats.spread_growth_rate = 0.004
	stats.spread_recovery_rate = 0.25
	stats.max_spread = 0.18

	# Recoil
	stats.vertical_recoil = 0.1
	stats.horizontal_recoil = 0.03
	stats.recoil_randomness = 0.5
	stats.recoil_recovery_speed = 3.0
	stats.crouch_recoil_mult = 0.7

	# Handling
	stats.ads_speed = 20.0
	stats.sprint_to_fire_time = 0.25
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 2.0

	# Mobility
	stats.movement_speed_mult = 0.95
	stats.ads_movement_speed_mult = 0.55

	# Magazine
	stats.mag_capacity = 30
	stats.reload_type = "MAG"
	stats.ammo_type = "7.62"

	# Muzzle
	stats.muzzle_flash_size = 1.2
	stats.muzzle_sound_radius = 60.0

	# Optics
	stats.ads_zoom = 60.0

	config.base_stats = stats
	config.initialize_default_sockets()
	config.initialize_default_attachments()

	return config

## Create test AR-15 with modular attachments
static func create_test_ar15_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "test_ar15"
	config.weapon_name = "Test AR-15"
	config.base_mesh_path = "res://models/Base/ar15.glb"

	# Create base stats (same as AR-15)
	var stats = WeaponStats.new()

	# Core firing
	stats.damage = 17.0
	stats.fire_rate = 0.08
	stats.fire_type = "FULL_AUTO"
	stats.burst_count = 3
	stats.fire_mode = "FULL_AUTO"
	stats.burst_fire_rate = 0.05

	# Ballistics
	stats.bullet_velocity = 500.0
	stats.bullet_drop = 9.8  # Standard gravity
	stats.effective_range = 50.0
	stats.damage_falloff_rate = 2.0  # Damage lost per 5m beyond effective range
	stats.damage_falloff_minimum = 0.6
	stats.headshot_mult = 2.0
	stats.armor_damage_mult = 1.0
	stats.health_damage_mult = 1.0

	# Accuracy
	stats.spread_growth_rate = 0.003
	stats.spread_recovery_rate = 0.3
	stats.max_spread = 0.15

	# Recoil
	stats.vertical_recoil = 0.05
	stats.horizontal_recoil = 0.02
	stats.recoil_randomness = 0.3
	stats.recoil_recovery_speed = 4.0
	stats.crouch_recoil_mult = 0.7

	# Handling
	stats.ads_speed = 15.0
	stats.sprint_to_fire_time = 0.2
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 1.8

	# Mobility
	stats.movement_speed_mult = 1.0
	stats.ads_movement_speed_mult = 0.6

	# Magazine
	stats.mag_capacity = 30
	stats.reload_type = "MAG"
	stats.ammo_type = "5.56"

	# Muzzle
	stats.muzzle_flash_size = 1.0
	stats.muzzle_sound_radius = 50.0

	# Optics
	stats.ads_zoom = 60.0

	config.base_stats = stats

	# Initialize sockets
	config.initialize_default_sockets()
	config.initialize_default_attachments()

	# Define allowed attachments per slot (rifle-specific)
	config.allowed_attachments = {
		# Ammo: Rifles can use all standard ammo types, but NOT shotgun ammo (slug/buck/bird shot)
		"ammo_type": [
			"ammo_standard",
			"ammo_subsonic",
			"ammo_hypersonic",
			"ammo_hollowpoint",
			"ammo_armorpiercing",
			"ammo_incendiary"
		],
		# Magazines: All rifle/AR magazines (no shotgun magazines/clips)
		"magazine": [
			"mag_standard",
			"mag_speed",
			"mag_compact",
			"mag_heavy",
			"mag_drum",
			"mag_extended"
		],
		# Other slots unrestricted for now (will add restrictions as needed)
	}

	# Add default attachments (all slots must have an attachment)
	config.equipped_attachments["stock"] = "stock_standard"
	config.equipped_attachments["rail"] = "rail_standard"
	config.equipped_attachments["optic"] = "optic_red_dot"
	config.equipped_attachments["magazine"] = "mag_standard"
	config.equipped_attachments["ammo_type"] = "ammo_standard"
	config.equipped_attachments["barrel"] = "barrel_standard"
	config.equipped_attachments["rear_grip"] = "rear_grip_standard"
	config.equipped_attachments["hop_up"] = "hopup_standard"
	config.equipped_attachments["muzzle"] = "muzzle_none"
	config.equipped_attachments["foregrip"] = "foregrip_none"
	config.equipped_attachments["underbarrel"] = "none"

	return config

## Create test AR-15 with modular attachments
static func create_striker_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "striker"
	config.weapon_name = "Striker"
	config.base_mesh_path = "res://models/Base/striker.glb"

	# Create base stats (same as AR-15)
	var stats = WeaponStats.new()

	# Core firing
	stats.damage = 25.0
	stats.fire_rate = 0.1
	stats.fire_type = "FULL_AUTO"
	stats.burst_count = 3
	stats.fire_mode = "FULL_AUTO"

	# Ballistics
	stats.bullet_velocity = 500.0
	stats.bullet_drop = 9.8  # Standard gravity
	stats.effective_range = 15.0
	stats.damage_falloff_rate = 2.0  # Damage lost per 5m beyond effective range
	stats.damage_falloff_minimum = 0.6
	stats.headshot_mult = 2.0
	stats.armor_damage_mult = 1.0
	stats.health_damage_mult = 1.0

	# Accuracy
	stats.spread_growth_rate = 0.003
	stats.spread_recovery_rate = 0.3
	stats.max_spread = 0.15

	# Recoil
	stats.vertical_recoil = 0.045
	stats.horizontal_recoil = 0.02
	stats.recoil_randomness = 0.3
	stats.recoil_recovery_speed = 4.0
	stats.crouch_recoil_mult = 0.7

	# Handling
	stats.ads_speed = 15.0
	stats.sprint_to_fire_time = 0.2
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 1.8

	# Mobility
	stats.movement_speed_mult = 1.1
	stats.ads_movement_speed_mult = 0.6

	# Magazine
	stats.mag_capacity = 30
	stats.reload_type = "MAG"
	stats.ammo_type = "5.56"

	# Muzzle
	stats.muzzle_flash_size = 1.0
	stats.muzzle_sound_radius = 50.0

	# Optics
	stats.ads_zoom = 60.0

	config.base_stats = stats

	# Initialize sockets
	config.initialize_default_sockets()
	config.initialize_default_attachments()

	# Add default attachments for testing automatic positioning
	config.equipped_attachments["barrel"] = "barrel_standard"
	config.equipped_attachments["muzzle"] = "muzzle_suppressor"
	config.equipped_attachments["optic"] = "optic_reflex"

	return config

static func create_scorpion_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "scorpion"
	config.weapon_name = "Scorpion"
	config.base_mesh_path = "res://models/Base/scorpion.glb"

	# Create base stats (same as AR-15)
	var stats = WeaponStats.new()

	# Core firing
	stats.damage = 25.0
	stats.fire_rate = 0.14
	stats.fire_type = "FULL_AUTO"
	stats.burst_count = 3
	stats.fire_mode = "FULL_AUTO"

	# Ballistics
	stats.bullet_velocity = 500.0
	stats.bullet_drop = 9.8  # Standard gravity
	stats.effective_range = 15.0
	stats.damage_falloff_rate = 2.0  # Damage lost per 5m beyond effective range
	stats.damage_falloff_minimum = 0.6
	stats.headshot_mult = 2.0
	stats.armor_damage_mult = 1.0
	stats.health_damage_mult = 1.0

	# Accuracy - Scorpion has slight inherent inaccuracy
	stats.spread_growth_rate = 0.003
	stats.spread_recovery_rate = 0.3
	stats.max_spread = 0.15
	stats.base_spread = 0.008  # Slight inherent inaccuracy (more accurate than Mac-10)

	# Recoil
	stats.vertical_recoil = 0.03
	stats.horizontal_recoil = 0.01
	stats.recoil_randomness = 0.3
	stats.recoil_recovery_speed = 4.0
	stats.crouch_recoil_mult = 0.7

	# Handling
	stats.ads_speed = 15.0
	stats.sprint_to_fire_time = 0.2
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 1.8

	# Mobility
	stats.movement_speed_mult = 1.1
	stats.ads_movement_speed_mult = 0.6

	# Magazine
	stats.mag_capacity = 30
	stats.reload_type = "MAG"
	stats.ammo_type = "5.56"

	# Muzzle
	stats.muzzle_flash_size = 1.0
	stats.muzzle_sound_radius = 50.0

	# Optics
	stats.ads_zoom = 60.0

	config.base_stats = stats

	# Initialize sockets
	config.initialize_default_sockets()
	config.initialize_default_attachments()

	# Add default attachments for testing automatic positioning
	config.equipped_attachments["barrel"] = "barrel_standard"
	config.equipped_attachments["muzzle"] = "muzzle_suppressor"
	config.equipped_attachments["optic"] = "optic_reflex"

	return config

static func create_mac_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "mac"
	config.weapon_name = "Mac"
	config.base_mesh_path = "res://models/Base/mac.glb"

	# Create base stats (same as AR-15)
	var stats = WeaponStats.new()

	# Core firing
	stats.damage = 13.0
	stats.fire_rate = 0.05
	stats.fire_type = "FULL_AUTO"
	stats.burst_count = 3
	stats.fire_mode = "FULL_AUTO"

	# Ballistics
	stats.bullet_velocity = 500.0
	stats.bullet_drop = 9.8  # Standard gravity
	stats.effective_range = 10.0
	stats.damage_falloff_rate = 2.0  # Damage lost per 5m beyond effective range
	stats.damage_falloff_minimum = 0.4
	stats.headshot_mult = 2.0
	stats.armor_damage_mult = 1.0
	stats.health_damage_mult = 1.0

	# Accuracy - Mac-10 has inherent inaccuracy
	stats.spread_growth_rate = 0.003
	stats.spread_recovery_rate = 0.3
	stats.max_spread = 0.15
	stats.base_spread = 0.015  # Inherent inaccuracy - Mac-10 isn't perfectly accurate

	# Recoil
	stats.vertical_recoil = 0.015
	stats.horizontal_recoil = 0.005
	stats.recoil_randomness = 0.3
	stats.recoil_recovery_speed = 4.0
	stats.crouch_recoil_mult = 0.7

	# Handling
	stats.ads_speed = 15.0
	stats.sprint_to_fire_time = 0.2
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 1.8

	# Mobility
	stats.movement_speed_mult = 1.1
	stats.ads_movement_speed_mult = 0.6

	# Magazine
	stats.mag_capacity = 30
	stats.reload_type = "MAG"
	stats.ammo_type = "5.56"

	# Muzzle
	stats.muzzle_flash_size = 1.0
	stats.muzzle_sound_radius = 50.0

	# Optics
	stats.ads_zoom = 60.0

	config.base_stats = stats

	config.initialize_sockets(["muzzle", "barrel", "optic", "stock", "foregrip", "underbarrel", "magazine", "hop_up", "ammo_type"])
	config.initialize_default_attachments()

	# Define allowed attachments per slot (SMG-specific)
	config.allowed_attachments = {
		# Magazine: SMGs use clips
		"magazine": [
			"clip_standard",
			"clip_speed",
			"clip_compact",
			"clip_drum",
			"clip_extended"
		],
		"muzzle": [
			"muzzle_none",
			"suppressor",
			"muzzle_brake",
			"muzzle_boost",
			"compensator"
		],
		# Other slots unrestricted for now
	}

	# Add default attachments (all slots must have an attachment)
	config.equipped_attachments["muzzle"] = "muzzle_none"
	config.equipped_attachments["barrel"] = "barrel_pistol_standard"
	config.equipped_attachments["optic"] = "optic_reflex"
	config.equipped_attachments["stock"] = "stock_none"
	config.equipped_attachments["foregrip"] = "foregrip_none"
	config.equipped_attachments["underbarrel"] = "none"
	config.equipped_attachments["magazine"] = "clip_standard"
	config.equipped_attachments["hop_up"] = "hopup_standard"
	config.equipped_attachments["ammo_type"] = "ammo_standard"

	return config

## Create default Pump Shotgun configuration
static func create_pump_shotgun_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "pump_shotgun"
	config.weapon_name = "Pump Shotgun"
	config.base_mesh_path = "res://models/Base/pump_shotgun.glb"

	var stats = WeaponStats.new()

	# Core firing - Pump action, slow but powerful
	stats.damage = 135.0  # Total damage (divided evenly among 9 pellets = 15 damage per pellet)
	stats.fire_rate = 0.85  # Slow pump action
	stats.fire_type = "SEMI_AUTO"  # One shot per pump
	stats.burst_count = 1
	stats.fire_mode = "SEMI_AUTO"

	# Ballistics - Shotgun spread pattern
	stats.bullet_velocity = 500.0  # Slower projectiles
	stats.bullet_drop = 12.0  # More drop
	stats.effective_range = 5.0  # Close range weapon
	stats.damage_falloff_rate = 4.0  # Severe damage falloff
	stats.damage_falloff_minimum = 0.2  # Very weak at range
	stats.headshot_mult = 1.5  # Lower headshot multiplier (pellet spread)

	# Shotgun pellet system
	stats.pellet_count = 9  # 9 pellets per shot
	stats.pellet_damage = 0.0  # DEPRECATED: Not used anymore

	# Accuracy - Wide spread for shotgun
	stats.spread_growth_rate = 0.08  # Massive spread increase
	stats.spread_recovery_rate = 0.5  # Very fast recovery between pump actions
	stats.max_spread = 0.35  # Very wide max spread
	stats.base_spread = 0.08  # Always has some spread, even when standing still

	# Recoil - Heavy kick
	stats.vertical_recoil = 0.15  # High vertical recoil
	stats.horizontal_recoil = 0.08  # Significant horizontal recoil
	stats.recoil_randomness = 0.5  # Random recoil pattern
	stats.recoil_recovery_speed = 3.0  # Slower recovery
	stats.crouch_recoil_mult = 0.7  # Crouching helps less

	# Handling - Slow and heavy
	stats.ads_speed = 12.0  # Slower ADS
	stats.sprint_to_fire_time = 0.35  # Slow to ready
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 2.5  # Shell-by-shell reload

	# Mobility - Heavy weapon
	stats.movement_speed_mult = 0.92  # Slower movement
	stats.ads_movement_speed_mult = 0.5  # Very slow when aiming

	# Magazine - Tube magazine
	stats.mag_capacity = 8  # 8 shells
	stats.reload_type = "MAG"  # Simplified for now (could be shell-by-shell)
	stats.ammo_type = "12_gauge"

	# Muzzle - Loud and flashy
	stats.muzzle_flash_size = 1.5  # Large muzzle flash
	stats.muzzle_sound_radius = 80.0  # Very loud

	# Optics
	stats.ads_zoom = 60.0

	config.base_stats = stats

	# Initialize sockets - explicitly list all slots (shotguns use "bolt" instead of "rail")
	config.initialize_sockets(["muzzle", "barrel", "optic", "bolt", "stock", "rear_grip", "foregrip", "underbarrel", "magazine", "hop_up", "ammo_type"])
	config.initialize_default_attachments()

	# Define allowed attachments per slot (shotgun-specific)
	config.allowed_attachments = {
		# Ammo: Shotguns can ONLY use shotgun ammo (slug/buck/bird shot), NOT rifle ammo
		"ammo_type": [
			"ammo_standard",
			"ammo_slug_shot",
			"ammo_buck_shot",
			"ammo_bird_shot"
		],
		# Magazine: Shotguns use clips, not magazines
		"magazine": [
			"mag_standard",
			"mag_speed",
			"mag_compact",
			"mag_heavy",
			"mag_drum",
			"mag_extended"
		],
		# Muzzle: Shotguns can use shotgun choke in addition to standard muzzles
		"muzzle": [
			"muzzle_none",
			"suppressor",
			"muzzle_brake",
			"muzzle_boost",
			"shotgun_choke"
		],
		# Other slots unrestricted for now
	}

	# Override attachment stats for shotgun-specific balance
	config.attachment_stat_overrides = {
		# High-capacity magazines give fewer shells on shotguns than rifles
		"mag_extended": {
			"mag_capacity": 12  # 45 rounds for rifles -> 12 shells for shotguns
		},
		"mag_drum": {
			"mag_capacity": 30  # 75 rounds for rifles -> 30 shells for shotguns
		},
		"mag_compact": {
			"mag_capacity": 5  # 100 rounds for rifles -> 20 shells for shotguns
		},
		"mag_speed": {
			"mag_capacity": 7  # 100 rounds for rifles -> 20 shells for shotguns
		}
	}

	# Add default attachments (all slots must have an attachment)
	config.equipped_attachments["stock"] = "stock_standard"
	config.equipped_attachments["bolt"] = "bolt_standard" 
	config.equipped_attachments["optic"] = "optic_red_dot"
	config.equipped_attachments["magazine"] = "mag_standard"
	config.equipped_attachments["ammo_type"] = "ammo_buck_shot"
	config.equipped_attachments["barrel"] = "barrel_standard"
	config.equipped_attachments["rear_grip"] = "rear_grip_standard"
	config.equipped_attachments["hop_up"] = "hopup_standard"
	config.equipped_attachments["muzzle"] = "muzzle_none"
	config.equipped_attachments["foregrip"] = "foregrip_none"
	config.equipped_attachments["underbarrel"] = "none"

	return config

static func create_rapid_shotgun_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "rapid_shotgun"
	config.weapon_name = "Rapid Shotgun"
	config.base_mesh_path = "res://models/Base/pump_shotgun.glb"

	var stats = WeaponStats.new()

	# Core firing - Full auto shotgun, fast but weaker per shot
	stats.damage = 60.0  # Total damage (divided evenly among 8 pellets = 6 damage per pellet)
	stats.fire_rate = 0.35  # fast shotgun
	stats.fire_type = "FULL_AUTO"  # Full auto
	stats.burst_count = 1
	stats.fire_mode = "FULL_AUTO"

	# Ballistics - Shotgun spread pattern
	stats.bullet_velocity = 400.0  # Slower projectiles
	stats.bullet_drop = 12.0  # More drop
	stats.effective_range = 5.0  # Close range weapon
	stats.damage_falloff_rate = 4.0  # Severe damage falloff
	stats.damage_falloff_minimum = 0.2  # Very weak at range
	stats.headshot_mult = 1.5  # Lower headshot multiplier (pellet spread)

	# Shotgun pellet system
	stats.pellet_count = 8  # 8 pellets per shot
	stats.pellet_damage = 0.0  # DEPRECATED: Not used anymore

	# Accuracy - Wide spread for shotgun
	stats.spread_growth_rate = 0.04  # Massive spread increase
	stats.spread_recovery_rate = 0.5  # Fast recovery between shots
	stats.max_spread = 0.2  # Very wide max spread
	stats.base_spread = 0.05  # Always has some spread, even when standing still

	# Recoil - Heavy kick
	stats.vertical_recoil = 0.15  # High vertical recoil
	stats.horizontal_recoil = 0.08  # Significant horizontal recoil
	stats.recoil_randomness = 0.5  # Random recoil pattern
	stats.recoil_recovery_speed = 3.0  # Slower recovery
	stats.crouch_recoil_mult = 0.7  # Crouching helps less

	# Handling - Slow and heavy
	stats.ads_speed = 12.0  # Slower ADS
	stats.sprint_to_fire_time = 0.35  # Slow to ready
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 2.5  # Shell-by-shell reload

	# Mobility - Heavy weapon
	stats.movement_speed_mult = 0.92  # Slower movement
	stats.ads_movement_speed_mult = 0.5  # Very slow when aiming

	# Magazine - Tube magazine
	stats.mag_capacity = 8  # 8 shells
	stats.reload_type = "MAG"  # Simplified for now (could be shell-by-shell)
	stats.ammo_type = "12_gauge"

	# Muzzle - Loud and flashy
	stats.muzzle_flash_size = 1.5  # Large muzzle flash
	stats.muzzle_sound_radius = 80.0  # Very loud

	# Optics
	stats.ads_zoom = 60.0

	config.base_stats = stats

	# Initialize sockets - explicitly list all slots (shotguns use "bolt" instead of "rail")
	config.initialize_sockets(["muzzle", "barrel", "optic", "stock", "rear_grip", "foregrip", "underbarrel", "magazine", "hop_up", "ammo_type"])
	config.initialize_default_attachments()
	
	# Add default attachments (all slots must have an attachment)
	config.equipped_attachments["stock"] = "stock_standard"
	config.equipped_attachments["bolt"] = "bolt_standard"
	config.equipped_attachments["optic"] = "optic_red_dot"
	config.equipped_attachments["magazine"] = "mag_standard"
	config.equipped_attachments["ammo_type"] = "ammo_buck_shot"
	config.equipped_attachments["barrel"] = "barrel_standard"
	config.equipped_attachments["rear_grip"] = "rear_grip_standard"
	config.equipped_attachments["hop_up"] = "hopup_standard"
	config.equipped_attachments["muzzle"] = "muzzle_none"
	config.equipped_attachments["foregrip"] = "foregrip_none"
	config.equipped_attachments["underbarrel"] = "none"

	config.allowed_attachments = {
		# Magazine: Pistols use clips
		"magazine": [
			"mag_standard",
			"mag_speed",
			"mag_compact",
			"mag_drum",
			"mag_extended"
		]
	}

	return config

## Create revolver configuration - sidearm with hipfire/ADS mechanics
static func create_revolver_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "revolver"
	config.weapon_name = "Revolver"
	config.base_mesh_path = "res://models/Base/revolver.glb"  # Placeholder

	var stats = WeaponStats.new()

	# Core firing - Semi-auto, powerful handgun
	stats.damage = 55.0  # High damage per shot
	stats.fire_rate = 0.1  # Fast fire rate when hipfiring
	stats.ads_fire_rate_mult = 2.5  # 2x slower when ADS (0.15 * 2.0 = 0.30s between shots)
	stats.fire_type = "SEMI_AUTO"
	stats.burst_count = 1
	stats.fire_mode = "SEMI_AUTO"

	# Ballistics - Pistol ballistics
	stats.bullet_velocity = 350.0  # Slower than rifles
	stats.bullet_drop = 12.0
	stats.effective_range = 15.0  # Medium range sidearm
	stats.damage_falloff_rate = 3.5
	stats.damage_falloff_minimum = 0.3
	stats.headshot_mult = 2.5  # High headshot multiplier

	# Pellet system - Single bullet (not a shotgun)
	stats.pellet_count = 1  # Single bullet per shot
	stats.pellet_damage = 0.0  # DEPRECATED

	# Accuracy - Moderate hipfire inaccuracy, perfect when ADS
	stats.spread_growth_rate = 0.015  # Builds up spread when spamming
	stats.spread_recovery_rate = 1.5  # Recovers quickly between shots
	stats.max_spread = 0.12
	stats.base_spread = 0.05  # Inherent hipfire inaccuracy (ADS removes this for perfect accuracy)

	# Recoil - Heavy kick
	stats.vertical_recoil = 0.12
	stats.horizontal_recoil = 0.05
	stats.recoil_randomness = 0.4
	stats.recoil_recovery_speed = 5.0
	stats.crouch_recoil_mult = 0.8

	# Handling - Quick sidearm
	stats.ads_speed = 18.0  # Fast ADS for a pistol
	stats.sprint_to_fire_time = 0.15
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 2.2

	# Mobility - Lightweight sidearm
	stats.movement_speed_mult = 1.15  # Faster movement with pistol
	stats.ads_movement_speed_mult = 0.75

	# Magazine - Revolver cylinder
	stats.mag_capacity = 6  # Classic 6-shot revolver
	stats.reload_type = "MAG"
	stats.ammo_type = ".357"

	# Muzzle
	stats.muzzle_flash_size = 1.2
	stats.muzzle_sound_radius = 60.0

	# Optics
	stats.ads_zoom = 65.0

	config.base_stats = stats

	# Initialize sockets - pistols have limited attachment slots
	config.initialize_sockets(["ammo_type"])
	config.initialize_default_attachments()

	# Define allowed attachments per slot (pistol-specific)
	config.allowed_attachments = {
		# Muzzle: Standard pistol muzzles
		"muzzle": [
			"muzzle_none",
			"suppressor"
		],
		# Other slots unrestricted for now
	}

	# Add default attachments (all slots must have an attachment)


	return config

static func create_double_barrel_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "double_barrel"
	config.weapon_name = "Double Barrel"
	config.base_mesh_path = "res://models/Base/revolver.glb"  # Placeholder

	var stats = WeaponStats.new()

	# Core firing - Semi-auto, powerful handgun
	stats.damage = 113.0  # High damage per shot
	stats.fire_rate = 0.125  # Fast fire rate when hipfiring
	stats.ads_fire_rate_mult = 1.6
	stats.fire_type = "SEMI_AUTO"
	stats.burst_count = 1
	stats.fire_mode = "SEMI_AUTO"

	# Ballistics - Pistol ballistics
	stats.bullet_velocity = 350.0  # Slower than rifles
	stats.bullet_drop = 12.0
	stats.effective_range = 5.0  # Medium range sidearm
	stats.damage_falloff_rate = 3.5
	stats.damage_falloff_minimum = 0.25
	stats.headshot_mult = 2.0  # High headshot multiplier

	stats.pellet_count = 8  # 8 bullet per shot

	# Accuracy - Moderate hipfire inaccuracy, perfect when ADS
	stats.spread_growth_rate = 0.015  # Builds up spread when spamming
	stats.spread_recovery_rate = 1.5  # Recovers quickly between shots
	stats.max_spread = 0.12
	stats.base_spread = 0.1 # Inherent hipfire inaccuracy (ADS removes this for perfect accuracy)

	# Recoil - Heavy kick
	stats.vertical_recoil = 0.12
	stats.horizontal_recoil = 0.05
	stats.recoil_randomness = 0.4
	stats.recoil_recovery_speed = 5.0
	stats.crouch_recoil_mult = 0.8

	# Handling - Quick sidearm
	stats.ads_speed = 18.0  # Fast ADS for a pistol
	stats.sprint_to_fire_time = 0.15
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 1.8

	# Mobility - Lightweight sidearm
	stats.movement_speed_mult = 1.15  # Faster movement with pistol
	stats.ads_movement_speed_mult = 0.75

	stats.mag_capacity = 2 
	stats.reload_type = "MAG"
	stats.ammo_type = ".357"

	# Muzzle
	stats.muzzle_flash_size = 1.2
	stats.muzzle_sound_radius = 60.0

	# Optics
	stats.ads_zoom = 65.0

	config.base_stats = stats

	# Initialize sockets - pistols have limited attachment slots
	config.initialize_sockets(["ammo_type"])
	config.initialize_default_attachments()

	# Define allowed attachments per slot (pistol-specific)
	config.allowed_attachments = {
		# Muzzle: Standard pistol muzzles
		"muzzle": [
			"muzzle_none",
			"suppressor"
		],
		# Other slots unrestricted for now
	}

	# Add default attachments (all slots must have an attachment)


	return config

static func create_cappa_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "cappa"
	config.weapon_name = "cappa"
	config.base_mesh_path = "res://models/Base/pump_shotgun.glb"  # Placeholder

	var stats = WeaponStats.new()

	# Core firing - Semi-auto, powerful handgun
	stats.damage = 25.0  # High damage per shot
	stats.fire_rate = 0.15  # Fast fire rate when hipfiring
	stats.fire_type = "SEMI_AUTO"
	stats.burst_count = 1
	stats.fire_mode = "SEMI_AUTO"

	# Ballistics - Pistol ballistics
	stats.bullet_velocity = 350.0  # Slower than rifles
	stats.bullet_drop = 12.0
	stats.effective_range = 15.0  # Medium range sidearm
	stats.damage_falloff_rate = 3.5
	stats.damage_falloff_minimum = 0.3
	stats.headshot_mult = 2.0 # High headshot multiplier

	# Pellet system - Single bullet (not a shotgun)
	stats.pellet_count = 1  # Single bullet per shot

	# Accuracy - Moderate hipfire inaccuracy, perfect when ADS
	stats.spread_growth_rate = 0.015  # Builds up spread when spamming
	stats.spread_recovery_rate = 1.5  # Recovers quickly between shots
	stats.max_spread = 0.12
	stats.base_spread = 0.05  # Inherent hipfire inaccuracy (ADS removes this for perfect accuracy)

	# Recoil - Heavy kick
	stats.vertical_recoil = 0.05
	stats.horizontal_recoil = 0.01
	stats.recoil_randomness = 0.4
	stats.recoil_recovery_speed = 5.0
	stats.crouch_recoil_mult = 0.7

	# Handling - Quick sidearm
	stats.ads_speed = 18.0  # Fast ADS for a pistol
	stats.sprint_to_fire_time = 0.15
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 2.2

	# Mobility - Lightweight sidearm
	stats.movement_speed_mult = 1.15  # Faster movement with pistol
	stats.ads_movement_speed_mult = 0.75

	# Magazine - Revolver cylinder
	stats.mag_capacity = 15  # Classic 6-shot revolver
	stats.reload_type = "MAG"
	stats.ammo_type = ".357"

	# Muzzle
	stats.muzzle_flash_size = 1.2
	stats.muzzle_sound_radius = 60.0

	# Optics
	stats.ads_zoom = 65.0

	config.base_stats = stats

	# Initialize sockets - pistols have limited attachment slots
	config.initialize_sockets(["muzzle", "barrel", "optic", "magazine", "hop_up", "ammo_type"])
	config.initialize_default_attachments()

	# Define allowed attachments per slot (pistol-specific)
	config.allowed_attachments = {
		# Magazine: Pistols use clips
		"magazine": [
			"mag_standard",
			"mag_speed",
			"mag_compact",
			"mag_drum",
			"mag_extended"
		],
		# Muzzle: Standard pistol muzzles
		"muzzle": [
			"muzzle_none",
			"suppressor"
		],
		# Other slots unrestricted for now
	}

	# Add default attachments (all slots must have an attachment)
	config.equipped_attachments["muzzle"] = "muzzle_none"
	config.equipped_attachments["barrel"] = "barrel_standard"
	config.equipped_attachments["optic"] = "optic_red_dot"
	config.equipped_attachments["magazine"] = "clip_standard"
	config.equipped_attachments["hop_up"] = "hopup_standard"
	config.equipped_attachments["ammo_type"] = "ammo_standard"

	return config

static func create_deagle_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "deagle"
	config.weapon_name = "Deagle"
	config.base_mesh_path = "res://models/Base/pump_shotgun.glb"  # Placeholder

	var stats = WeaponStats.new()

	# Core firing - Semi-auto, powerful handgun
	stats.damage = 67.0  # High damage per shot
	stats.fire_rate = 0.325  # Fast fire rate when hipfiring
	stats.fire_type = "SEMI_AUTO"
	stats.burst_count = 1
	stats.fire_mode = "SEMI_AUTO"

	# Ballistics - Pistol ballistics
	stats.bullet_velocity = 350.0  # Slower than rifles
	stats.bullet_drop = 12.0
	stats.effective_range = 15.0  # Medium range sidearm
	stats.damage_falloff_rate = 3.5
	stats.damage_falloff_minimum = 0.3
	stats.headshot_mult = 2.0 # High headshot multiplier

	# Pellet system - Single bullet (not a shotgun)
	stats.pellet_count = 1  # Single bullet per shot

	# Accuracy - Moderate hipfire inaccuracy, perfect when ADS
	stats.spread_growth_rate = 0.015  # Builds up spread when spamming
	stats.spread_recovery_rate = 1.5  # Recovers quickly between shots
	stats.max_spread = 0.12
	stats.base_spread = 0.05  # Inherent hipfire inaccuracy (ADS removes this for perfect accuracy)

	# Recoil - Heavy kick
	stats.vertical_recoil = 0.1
	stats.horizontal_recoil = 0.01
	stats.recoil_randomness = 0.4
	stats.recoil_recovery_speed = 5.0
	stats.crouch_recoil_mult = 0.7

	# Handling - Quick sidearm
	stats.ads_speed = 18.0  # Fast ADS for a pistol
	stats.sprint_to_fire_time = 0.15
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 2.2

	# Mobility - Lightweight sidearm
	stats.movement_speed_mult = 1.15  # Faster movement with pistol
	stats.ads_movement_speed_mult = 0.75

	# Magazine - Revolver cylinder
	stats.mag_capacity = 15  # Classic 6-shot revolver
	stats.reload_type = "MAG"
	stats.ammo_type = ".357"

	# Muzzle
	stats.muzzle_flash_size = 1.2
	stats.muzzle_sound_radius = 60.0

	# Optics
	stats.ads_zoom = 65.0

	config.base_stats = stats

	# Initialize sockets - pistols have limited attachment slots
	config.initialize_sockets(["muzzle", "barrel", "optic", "magazine", "hop_up", "ammo_type"])
	config.initialize_default_attachments()

	# Define allowed attachments per slot (pistol-specific)
	config.allowed_attachments = {
		# Magazine: Pistols use clips
		"magazine": [
			"mag_standard",
			"mag_speed",
			"mag_compact",
			"mag_drum",
			"mag_extended"
		],
		# Muzzle: Standard pistol muzzles
		"muzzle": [
			"muzzle_none",
			"suppressor"
		],
		# Other slots unrestricted for now
	}

	# Add default attachments (all slots must have an attachment)
	config.equipped_attachments["muzzle"] = "muzzle_none"
	config.equipped_attachments["barrel"] = "barrel_standard"
	config.equipped_attachments["optic"] = "optic_red_dot"
	config.equipped_attachments["magazine"] = "clip_standard"
	config.equipped_attachments["hop_up"] = "hopup_standard"
	config.equipped_attachments["ammo_type"] = "ammo_standard"

	return config
	
static func create_auto_pistol_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "auto_pistol"
	config.weapon_name = "Auto Pistol"
	config.base_mesh_path = "res://models/Base/pump_shotgun.glb"  # Placeholder

	var stats = WeaponStats.new()

	stats.damage = 20.0  
	stats.fire_rate = 0.0825  
	stats.fire_type = "FULL_AUTO"
	stats.burst_count = 1
	stats.fire_mode = "FULL_AUTO"

	# Ballistics - Pistol ballistics
	stats.bullet_velocity = 350.0  # Slower than rifles
	stats.bullet_drop = 12.0
	stats.effective_range = 15.0  # Medium range sidearm
	stats.damage_falloff_rate = 3.5
	stats.damage_falloff_minimum = 0.3
	stats.headshot_mult = 2.0 # High headshot multiplier

	# Pellet system - Single bullet (not a shotgun)
	stats.pellet_count = 1  # Single bullet per shot

	# Accuracy - Moderate hipfire inaccuracy, perfect when ADS
	stats.spread_growth_rate = 0.015  # Builds up spread when spamming
	stats.spread_recovery_rate = 1.5  # Recovers quickly between shots
	stats.max_spread = 0.12
	stats.base_spread = 0.05  # Inherent hipfire inaccuracy (ADS removes this for perfect accuracy)

	# Recoil - Heavy kick
	stats.vertical_recoil = 0.02
	stats.horizontal_recoil = 0.005
	stats.recoil_randomness = 0.4
	stats.recoil_recovery_speed = 5.0
	stats.crouch_recoil_mult = 0.7

	# Handling - Quick sidearm
	stats.ads_speed = 18.0  # Fast ADS for a pistol
	stats.sprint_to_fire_time = 0.15
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 2.2

	# Mobility - Lightweight sidearm
	stats.movement_speed_mult = 1.15  # Faster movement with pistol
	stats.ads_movement_speed_mult = 0.75

	# Magazine - Revolver cylinder
	stats.mag_capacity = 30  # Classic 6-shot revolver
	stats.reload_type = "MAG"
	stats.ammo_type = ".357"

	# Muzzle
	stats.muzzle_flash_size = 1.2
	stats.muzzle_sound_radius = 60.0

	# Optics
	stats.ads_zoom = 65.0

	config.base_stats = stats

	# Initialize sockets - pistols have limited attachment slots
	config.initialize_sockets(["muzzle", "barrel", "optic", "magazine", "hop_up", "ammo_type"])
	config.initialize_default_attachments()

	# Define allowed attachments per slot (pistol-specific)
	config.allowed_attachments = {
		# Magazine: Pistols use clips
		"magazine": [
			"mag_standard",
			"mag_speed",
			"mag_compact",
			"mag_drum",
			"mag_extended"
		],
	}

	# Add default attachments (all slots must have an attachment)
	config.equipped_attachments["muzzle"] = "muzzle_none"
	config.equipped_attachments["barrel"] = "barrel_standard"
	config.equipped_attachments["optic"] = "optic_red_dot"
	config.equipped_attachments["magazine"] = "clip_standard"
	config.equipped_attachments["hop_up"] = "hopup_standard"
	config.equipped_attachments["ammo_type"] = "ammo_standard"

	return config

static func create_burst_pistol_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "burst_pistol"
	config.weapon_name = "Burst Pistol"
	config.base_mesh_path = "res://models/Base/pump_shotgun.glb"  # Placeholder

	var stats = WeaponStats.new()

	stats.damage = 20.0  
	stats.fire_rate = 0.1  
	stats.fire_type = "BURST"
	stats.burst_count = 3
	stats.fire_mode = "BURST"
	stats.burst_fire_rate = 0.05

	# Ballistics - Pistol ballistics
	stats.bullet_velocity = 350.0  # Slower than rifles
	stats.bullet_drop = 12.0
	stats.effective_range = 15.0  # Medium range sidearm
	stats.damage_falloff_rate = 3.5
	stats.damage_falloff_minimum = 0.3
	stats.headshot_mult = 2.0 # High headshot multiplier

	# Pellet system - Single bullet (not a shotgun)
	stats.pellet_count = 1  # Single bullet per shot

	# Accuracy - Moderate hipfire inaccuracy, perfect when ADS
	stats.spread_growth_rate = 0.015  # Builds up spread when spamming
	stats.spread_recovery_rate = 1.5  # Recovers quickly between shots
	stats.max_spread = 0.12
	stats.base_spread = 0.05  # Inherent hipfire inaccuracy (ADS removes this for perfect accuracy)

	# Recoil - Heavy kick
	stats.vertical_recoil = 0.02
	stats.horizontal_recoil = 0.005
	stats.recoil_randomness = 0.4
	stats.recoil_recovery_speed = 5.0
	stats.crouch_recoil_mult = 0.7

	# Handling - Quick sidearm
	stats.ads_speed = 18.0  # Fast ADS for a pistol
	stats.sprint_to_fire_time = 0.15
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 2.2

	# Mobility - Lightweight sidearm
	stats.movement_speed_mult = 1.15  # Faster movement with pistol
	stats.ads_movement_speed_mult = 0.75

	# Magazine - Revolver cylinder
	stats.mag_capacity = 21
	stats.reload_type = "MAG"
	stats.ammo_type = ".357"

	# Muzzle
	stats.muzzle_flash_size = 1.2
	stats.muzzle_sound_radius = 60.0

	# Optics
	stats.ads_zoom = 65.0

	config.base_stats = stats

	# Initialize sockets - pistols have limited attachment slots
	config.initialize_sockets(["muzzle", "barrel", "optic", "magazine", "hop_up", "ammo_type"])
	config.initialize_default_attachments()

	# Define allowed attachments per slot (pistol-specific)
	config.allowed_attachments = {
		# Magazine: Pistols use clips
		"magazine": [
			"mag_standard",
			"mag_speed",
			"mag_compact",
			"mag_drum",
			"mag_extended"
		],
	}

	# Add default attachments (all slots must have an attachment)
	config.equipped_attachments["muzzle"] = "muzzle_none"
	config.equipped_attachments["barrel"] = "barrel_standard"
	config.equipped_attachments["optic"] = "optic_red_dot"
	config.equipped_attachments["magazine"] = "clip_standard"
	config.equipped_attachments["hop_up"] = "hopup_standard"
	config.equipped_attachments["ammo_type"] = "ammo_standard"

	return config

## Create default M4A1 configuration (EXAMPLE - ADD YOUR GUN HERE)
static func create_m4a1_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "m4a1"
	config.weapon_name = "M4A1"
	config.base_mesh_path = "res://models/Base/m4a1.glb"  # Your model path

	var stats = WeaponStats.new()

	# Core firing
	stats.damage = 18.0
	stats.fire_rate = 0.075  # Time between shots (lower = faster)
	stats.fire_type = "FULL_AUTO"  # Options: FULL_AUTO, SEMI_AUTO, BURST
	stats.burst_count = 3
	stats.fire_mode = "FULL_AUTO"

	# Ballistics
	stats.bullet_velocity = 950.0
	stats.bullet_drop = 9.8
	stats.effective_range = 60.0
	stats.damage_falloff_rate = 2.0
	stats.damage_falloff_minimum = 0.6
	stats.headshot_mult = 2.0

	# Accuracy
	stats.spread_growth_rate = 0.002  # How fast spread increases when shooting
	stats.spread_recovery_rate = 0.35  # How fast spread recovers
	stats.max_spread = 0.12  # Maximum spread

	# Recoil
	stats.vertical_recoil = 0.04
	stats.horizontal_recoil = 0.015
	stats.recoil_randomness = 0.25
	stats.recoil_recovery_speed = 4.5
	stats.crouch_recoil_mult = 0.7

	# Handling
	stats.ads_speed = 16.0  # Higher = faster ADS
	stats.sprint_to_fire_time = 0.18
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 1.6

	# Mobility
	stats.movement_speed_mult = 1.0
	stats.ads_movement_speed_mult = 0.65

	# Magazine
	stats.mag_capacity = 30
	stats.reload_type = "MAG"
	stats.ammo_type = "5.56"

	# Muzzle
	stats.muzzle_flash_size = 1.0
	stats.muzzle_sound_radius = 50.0

	# Optics
	stats.ads_zoom = 60.0

	config.base_stats = stats

	# Initialize attachment sockets
	config.initialize_default_sockets()
	config.initialize_default_attachments()

	return config

## Create default SPR sniper configuration
static func create_spr_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "spr"
	config.weapon_name = "SPR"
	config.base_mesh_path = "res://models/Base/spr.glb"

	var stats = WeaponStats.new()

	# Core firing - Sniper: high damage, slow fire rate
	stats.damage = 110.0  # Very high damage
	stats.fire_rate = 1.2  # Slow bolt-action
	stats.fire_type = "SEMI_AUTO"
	stats.burst_count = 1
	stats.fire_mode = "SEMI_AUTO"

	# Ballistics - Long range precision
	stats.bullet_velocity = 1200.0  # Very fast bullet
	stats.bullet_drop = 5.0  # Less drop than AR
	stats.effective_range = 100.0  # Long range
	stats.damage_falloff_rate = 1.0  # Low damage falloff
	stats.damage_falloff_minimum = 0.8  # High minimum damage
	stats.headshot_mult = 2.0  # High headshot multiplier
	stats.armor_damage_mult = 1.0
	stats.health_damage_mult = 1.0

	# Accuracy - Very precise
	stats.spread_growth_rate = 0.001  # Minimal spread increase
	stats.spread_recovery_rate = 0.5  # Fast recovery
	stats.max_spread = 0.05  # Very tight max spread
	stats.base_spread = 0.0  # No base spread

	# Recoil - Heavy but controllable
	stats.vertical_recoil = 0.15  # High recoil
	stats.horizontal_recoil = 0.03
	stats.recoil_randomness = 0.2
	stats.recoil_recovery_speed = 3.0
	stats.crouch_recoil_mult = 0.7

	# Handling - Slow and heavy
	stats.ads_speed = 10.0  # Slower ADS
	stats.sprint_to_fire_time = 0.35
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 2.5  # Long reload

	# Mobility - Heavy sniper
	stats.movement_speed_mult = 0.88
	stats.ads_movement_speed_mult = 0.45  # Very slow when aiming

	# Magazine
	stats.mag_capacity = 10
	stats.reload_type = "MAG"
	stats.ammo_type = "7.62"

	# Muzzle
	stats.muzzle_flash_size = 1.2
	stats.muzzle_sound_radius = 100.0  # Very loud

	# Optics
	stats.ads_zoom = 45.0  # More zoom than AR

	config.base_stats = stats

	# Initialize attachment sockets - Sniper-specific (no rail or bolt, has foregrip/underbarrel)
	config.initialize_sockets(["muzzle", "barrel", "optic", "stock", "rear_grip", "foregrip", "underbarrel", "magazine", "hop_up", "ammo_type"])
	config.initialize_default_attachments()

	config.allowed_attachments = {
		# Magazine: Pistols use clips
		"magazine": [
			"mag_standard",
			"mag_speed",
			"mag_compact",
			"mag_drum",
			"mag_extended"
		],
	}
	config.equipped_attachments["muzzle"] = "muzzle_none"
	config.equipped_attachments["barrel"] = "barrel_standard"
	config.equipped_attachments["optic"] = "optic_scope"
	config.equipped_attachments["magazine"] = "mag_compact"
	config.equipped_attachments["hop_up"] = "hopup_standard"
	config.equipped_attachments["ammo_type"] = "ammo_standard"
	config.equipped_attachments["stock"] = "stock_standard"
	config.equipped_attachments["rear_grip"] = "rear_grip_standard"

	return config
	
static func create_heavy_sniper_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "heavy_sniper"
	config.weapon_name = "Heavy Sniper"
	config.base_mesh_path = "res://models/Base/heavy_sniper.glb"

	var stats = WeaponStats.new()

	# Core firing - Sniper: high damage, slow fire rate
	stats.damage = 160.0  # Very high damage
	stats.fire_rate = 1.6  # Slow bolt-action
	stats.fire_type = "SEMI_AUTO"
	stats.burst_count = 1
	stats.fire_mode = "SEMI_AUTO"

	# Ballistics - Long range precision
	stats.bullet_velocity = 1200.0  # Very fast bullet
	stats.bullet_drop = 5.0  # Less drop than AR
	stats.effective_range = 100.0  # Long range
	stats.damage_falloff_rate = 1.0  # Low damage falloff
	stats.damage_falloff_minimum = 0.8  # High minimum damage
	stats.headshot_mult = 2.0  # High headshot multiplier
	stats.armor_damage_mult = 1.0
	stats.health_damage_mult = 1.0

	# Accuracy - Very precise
	stats.spread_growth_rate = 0.001  # Minimal spread increase
	stats.spread_recovery_rate = 0.5  # Fast recovery
	stats.max_spread = 0.05  # Very tight max spread
	stats.base_spread = 0.0  # No base spread

	# Recoil - Heavy but controllable
	stats.vertical_recoil = 0.15  # High recoil
	stats.horizontal_recoil = 0.03
	stats.recoil_randomness = 0.2
	stats.recoil_recovery_speed = 3.0
	stats.crouch_recoil_mult = 0.7

	# Handling - Slow and heavy
	stats.ads_speed = 10.0  # Slower ADS
	stats.sprint_to_fire_time = 0.35
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 2.5  # Long reload

	# Mobility - Heavy sniper
	stats.movement_speed_mult = 0.88
	stats.ads_movement_speed_mult = 0.45  # Very slow when aiming

	# Magazine
	stats.mag_capacity = 10
	stats.reload_type = "MAG"
	stats.ammo_type = "7.62"

	# Muzzle
	stats.muzzle_flash_size = 1.2
	stats.muzzle_sound_radius = 100.0  # Very loud

	# Optics
	stats.ads_zoom = 45.0  # More zoom than AR

	config.base_stats = stats

	# Initialize attachment sockets - Same as AR-15 but WITHOUT rail or bolt
	config.attachment_sockets = {
		"muzzle": {"position": Vector3(0, 0.05, -0.5), "rotation": Vector3.ZERO},
		"barrel": {"position": Vector3(0, 0, -0.3), "rotation": Vector3.ZERO},
		"optic": {"position": Vector3(0, 0.1, -0.1), "rotation": Vector3.ZERO},
		"stock": {"position": Vector3(0, 0, 0.2), "rotation": Vector3.ZERO},
		"rear_grip": {"position": Vector3(0, -0.05, 0.1), "rotation": Vector3.ZERO},
		"foregrip": {"position": Vector3(0, -0.05, -0.25), "rotation": Vector3.ZERO},
		"underbarrel": {"position": Vector3(0, -0.08, -0.3), "rotation": Vector3.ZERO},
		"magazine": {"position": Vector3(0, -0.1, 0), "rotation": Vector3.ZERO},
		"hop_up": {"position": Vector3(0, 0, 0), "rotation": Vector3.ZERO},
		"ammo_type": {"position": Vector3(0, 0, 0), "rotation": Vector3.ZERO}
	}

	# Initialize equipped attachments - No rail or bolt
	config.equipped_attachments = {
		"muzzle": "",
		"barrel": "",
		"optic": "",
		"stock": "",
		"rear_grip": "",
		"foregrip": "",
		"underbarrel": "",
		"magazine": "",
		"hop_up": "",
		"ammo_type": ""
	}

	# Set allowed attachment slots (sniper-specific - no rail or bolt, but has foregrip/underbarrel)
	config.allowed_attachment_slots = [
		"muzzle", "barrel", "optic", "stock", "rear_grip", "foregrip", "underbarrel", "magazine", "hop_up", "ammo_type"
	]

	return config
	
static func create_dmr_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "dmr"
	config.weapon_name = "DMR"
	config.base_mesh_path = "res://models/Base/spr.glb"

	var stats = WeaponStats.new()

	# Core firing - Sniper: high damage, slow fire rate
	stats.damage = 55.0  # Very high damage
	stats.fire_rate = 0.4  # Slow bolt-action
	stats.fire_type = "SEMI_AUTO"
	stats.burst_count = 2
	stats.fire_mode = "SEMI_AUTO"
	stats.burst_fire_rate = 0.1

	# Ballistics - Long range precision
	stats.bullet_velocity = 1200.0  # Very fast bullet
	stats.bullet_drop = 5.0  # Less drop than AR
	stats.effective_range = 100.0  # Long range
	stats.damage_falloff_rate = 1.0  # Low damage falloff
	stats.damage_falloff_minimum = 0.8  # High minimum damage
	stats.headshot_mult = 2.0  # High headshot multiplier
	stats.armor_damage_mult = 1.0
	stats.health_damage_mult = 1.0

	# Accuracy - Very precise
	stats.spread_growth_rate = 0.001  # Minimal spread increase
	stats.spread_recovery_rate = 0.5  # Fast recovery
	stats.max_spread = 0.05  # Very tight max spread
	stats.base_spread = 0.0  # No base spread

	# Recoil - Heavy but controllable
	stats.vertical_recoil = 0.1  # High recoil
	stats.horizontal_recoil = 0.01
	stats.recoil_randomness = 0.2
	stats.recoil_recovery_speed = 3.0
	stats.crouch_recoil_mult = 0.7

	# Handling - Slow and heavy
	stats.ads_speed = 10.0  # Slower ADS
	stats.sprint_to_fire_time = 0.35
	stats.weapon_swap_speed = 0.35
	stats.reload_time = 2.5  # Long reload

	# Mobility - Heavy sniper
	stats.movement_speed_mult = 0.88
	stats.ads_movement_speed_mult = 0.45  # Very slow when aiming

	# Magazine
	stats.mag_capacity = 10
	stats.reload_type = "MAG"
	stats.ammo_type = "7.62"

	# Muzzle
	stats.muzzle_flash_size = 1.2
	stats.muzzle_sound_radius = 100.0  # Very loud

	# Optics
	stats.ads_zoom = 45.0  # More zoom than AR

	config.base_stats = stats

	# Initialize attachment sockets - Same as AR-15 but WITHOUT rail or bolt
	config.attachment_sockets = {
		"muzzle": {"position": Vector3(0, 0.05, -0.5), "rotation": Vector3.ZERO},
		"barrel": {"position": Vector3(0, 0, -0.3), "rotation": Vector3.ZERO},
		"optic": {"position": Vector3(0, 0.1, -0.1), "rotation": Vector3.ZERO},
		"stock": {"position": Vector3(0, 0, 0.2), "rotation": Vector3.ZERO},
		"rear_grip": {"position": Vector3(0, -0.05, 0.1), "rotation": Vector3.ZERO},
		"foregrip": {"position": Vector3(0, -0.05, -0.25), "rotation": Vector3.ZERO},
		"underbarrel": {"position": Vector3(0, -0.08, -0.3), "rotation": Vector3.ZERO},
		"magazine": {"position": Vector3(0, -0.1, 0), "rotation": Vector3.ZERO},
		"hop_up": {"position": Vector3(0, 0, 0), "rotation": Vector3.ZERO},
		"ammo_type": {"position": Vector3(0, 0, 0), "rotation": Vector3.ZERO}
	}

	# Initialize equipped attachments - No rail or bolt
	config.equipped_attachments = {
		"muzzle": "",
		"barrel": "",
		"optic": "",
		"stock": "",
		"rear_grip": "",
		"foregrip": "",
		"underbarrel": "",
		"magazine": "",
		"hop_up": "",
		"ammo_type": ""
	}

	config.attachment_stat_overrides = {
		# High-capacity magazines give fewer shells on shotguns than rifles
		"hopup_burst_fire": {
			"fire_type": "BURST",
			"fire_rate": 2.0
		},
	}

	# Set allowed attachment slots (sniper-specific - no rail or bolt, but has foregrip/underbarrel)
	config.allowed_attachment_slots = [
		"muzzle", "barrel", "optic", "stock", "rear_grip", "foregrip", "underbarrel", "magazine", "hop_up", "ammo_type"
	]

	return config

## Create default Knife configuration (Melee Weapon)
static func create_knife_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "knife"
	config.weapon_name = "Knife"
	config.base_mesh_path = ""  # No model yet - can be added later

	# Create base stats
	var stats = WeaponStats.new()

	# Core melee stats
	stats.damage = 58.0  # Base melee damage (quick attack)
	stats.fire_rate = 0.35  # Attack rate (faster - ~2.86 attacks per second)
	stats.fire_type = "MELEE"  # Special melee type
	stats.fire_mode = "MELEE"

	# No ballistics for melee
	stats.bullet_velocity = 0.0
	stats.bullet_drop = 0.0
	stats.effective_range = 2.0  # Melee range
	stats.damage_falloff_rate = 0.0
	stats.damage_falloff_minimum = 1.0
	stats.headshot_mult = 1.5  # Melee headshot bonus
	stats.armor_damage_mult = 1.0
	stats.health_damage_mult = 1.0

	# No spread/accuracy for melee
	stats.spread_growth_rate = 0.0
	stats.spread_recovery_rate = 0.0
	stats.max_spread = 0.0
	stats.base_spread = 0.0

	# No recoil for melee
	stats.vertical_recoil = 0.0
	stats.horizontal_recoil = 0.0
	stats.recoil_randomness = 0.0
	stats.recoil_recovery_speed = 0.0
	stats.crouch_recoil_mult = 1.0

	# Handling - Fast melee weapon
	stats.ads_speed = 0.0  # No ADS for melee
	stats.sprint_to_fire_time = 0.1  # Very fast
	stats.weapon_swap_speed = 0.2  # Fast swap
	stats.reload_time = 0.0  # No reload

	# Mobility - Very mobile
	stats.movement_speed_mult = 1.1  # Faster with knife
	stats.ads_movement_speed_mult = 1.0

	# Magazine - No ammo
	stats.mag_capacity = 0
	stats.reload_type = "NONE"
	stats.ammo_type = "MELEE"

	# Muzzle - No effects
	stats.muzzle_flash_size = 0.0
	stats.muzzle_sound_radius = 5.0  # Quiet melee

	# Optics
	stats.ads_zoom = 70.0  # No zoom

	config.base_stats = stats

	# No attachment sockets for melee weapon
	config.attachment_sockets = {}
	config.equipped_attachments = {}
	config.allowed_attachment_slots = []

	return config

## Create default Katana configuration (Melee Weapon with Deflection)
static func create_katana_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "katana"
	config.weapon_name = "Katana"
	config.base_mesh_path = ""  # No model yet - can be added later

	# Create base stats
	var stats = WeaponStats.new()

	# Core melee stats
	stats.damage = 75.0  # Higher base damage than knife
	stats.fire_rate = 0.45  # Slower than knife
	stats.fire_type = "MELEE"  # Special melee type
	stats.fire_mode = "MELEE"

	# No ballistics for melee
	stats.bullet_velocity = 0.0
	stats.bullet_drop = 0.0
	stats.effective_range = 2.5  # Slightly longer range than knife
	stats.damage_falloff_rate = 0.0
	stats.damage_falloff_minimum = 1.0
	stats.headshot_mult = 2.0  # Higher headshot multiplier
	stats.armor_damage_mult = 1.0
	stats.health_damage_mult = 1.0

	# No spread/accuracy for melee
	stats.spread_growth_rate = 0.0
	stats.spread_recovery_rate = 0.0
	stats.max_spread = 0.0
	stats.base_spread = 0.0

	# No recoil for melee
	stats.vertical_recoil = 0.0
	stats.horizontal_recoil = 0.0
	stats.recoil_randomness = 0.0
	stats.recoil_recovery_speed = 0.0
	stats.crouch_recoil_mult = 1.0

	# Handling - Balanced melee weapon
	stats.ads_speed = 0.0  # No ADS for melee
	stats.sprint_to_fire_time = 0.15
	stats.weapon_swap_speed = 0.25
	stats.reload_time = 0.0  # No reload

	# Mobility - Slightly faster than normal
	stats.movement_speed_mult = 1.05
	stats.ads_movement_speed_mult = 1.0

	# Magazine - No ammo
	stats.mag_capacity = 0
	stats.reload_type = "NONE"
	stats.ammo_type = "MELEE"

	# Muzzle - No effects
	stats.muzzle_flash_size = 0.0
	stats.muzzle_sound_radius = 5.0

	# Optics
	stats.ads_zoom = 70.0  # No zoom

	config.base_stats = stats

	# No attachment sockets for melee weapon
	config.attachment_sockets = {}
	config.equipped_attachments = {}
	config.allowed_attachment_slots = []

	return config

## Create default weapon config by name
static func create_default_config(weapon_name: String) -> WeaponConfig:
	match weapon_name:
		"AR-15":
			return create_ar15_config()
		"QBZ":
			return create_qbz_config()
		"LMG":
			return create_lmg_config()
		"AK-47":
			return create_ak47_config()
		"Test AR-15":
			return create_test_ar15_config()
		"M4A1":
			return create_m4a1_config()
		"Pump Shotgun":
			return create_pump_shotgun_config()
		"Rapid Shotgun":
			return create_rapid_shotgun_config()
		"Striker":
			return create_striker_config()
		"Scorpion":
			return create_scorpion_config()
		"Mac":
			return create_mac_config()
		"SPR":
			return create_spr_config()
		"Heavy Sniper":
			return create_heavy_sniper_config()
		"DMR":
			return create_dmr_config()
		"Revolver":
			return create_revolver_config()
		"Double Barrel":
			return create_double_barrel_config()
		"Deagle":
			return create_deagle_config()
		"Auto Pistol":
			return create_auto_pistol_config()
		"Burst Pistol":
			return create_burst_pistol_config()
		"Cappa":
			return create_cappa_config()
		"Knife":
			return create_knife_config()
		"Katana":
			return create_katana_config()
		_:
			push_warning("No default config for: ", weapon_name)
			return create_ar15_config()  # Fallback to AR-15
