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

	# Handling
	stats.ads_speed = 15.0
	stats.sprint_to_fire_time = 0.2
	stats.weapon_swap_speed = 0.5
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

## Create default AK-47 configuration
static func create_ak47_config() -> WeaponConfig:
	var config = WeaponConfig.new()

	config.weapon_id = "ak47"
	config.weapon_name = "AK-47"
	config.base_mesh_path = "res://ak47.glb"

	var stats = WeaponStats.new()

	# Core firing
	stats.damage = 27.0
	stats.fire_rate = 0.12
	stats.fire_type = "FULL_AUTO"

	# Ballistics
	stats.bullet_velocity = 715.0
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

	# Handling
	stats.ads_speed = 20.0
	stats.sprint_to_fire_time = 0.25
	stats.weapon_swap_speed = 0.6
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

	# Ballistics
	stats.bullet_velocity = 50.0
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

	# Handling
	stats.ads_speed = 15.0
	stats.sprint_to_fire_time = 0.2
	stats.weapon_swap_speed = 0.5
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

## Create default weapon config by name
static func create_default_config(weapon_name: String) -> WeaponConfig:
	match weapon_name:
		"AR-15":
			return create_ar15_config()
		"AK-47":
			return create_ak47_config()
		"Test AR-15":
			return create_test_ar15_config()
		_:
			push_warning("No default config for: ", weapon_name)
			return create_ar15_config()  # Fallback to AR-15
