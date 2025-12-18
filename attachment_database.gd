##############################################################################
# Attachment Database (Singleton)
# Manages all available weapon attachments
##############################################################################

extends Node

## Dictionary of all attachments by ID
var attachments: Dictionary = {}

func _ready():
	_load_attachments()
	print("AttachmentDatabase loaded: ", attachments.size(), " attachments")

## Load all attachment data
func _load_attachments():
	attachments.clear()

	_create_muzzle_attachments()
	_create_ammo_attachments()
	_create_hopup_attachments()
	_create_optic_attachments()
	_create_stock_attachments()
	_create_magazine_attachments()
	_create_underbarrel_attachments()
	_create_rear_grip_attachments()
	_create_barrel_attachments()
	_create_rail_attachments()
	_create_foregrip_attachments()

#region MUZZLE ATTACHMENTS
func _create_muzzle_attachments():
	var suppressor = AttachmentData.new()
	suppressor.attachment_id = "muzzle_suppressor"
	suppressor.attachment_name = "Suppressor"
	suppressor.attachment_slot = "muzzle"
	suppressor.mesh_scene_path = "res://models/Attachments/Muzzle/suppressor.glb"
	suppressor.description = "Significantly reduces weapon sound. Slightly reduces bullet velocity."
	suppressor.parent_attachment_slot = "barrel"  # Chain to barrel end (or base if no barrel)
	suppressor.mount_point = "end"
	suppressor.stat_modifiers = {
		"muzzle_sound_radius": {"type": "multiplicative", "value": 0.25},
		"bullet_velocity": {"type": "multiplicative", "value": 0.95}
	}
	attachments[suppressor.attachment_id] = suppressor

	var brake = AttachmentData.new()
	brake.attachment_id = "muzzle_brake"
	brake.attachment_name = "Brake"
	brake.attachment_slot = "muzzle"
	brake.mesh_scene_path = "res://models/Attachments/Muzzle/muzzle_brake.glb"
	brake.description = "Reduces vertical recoil significantly."
	brake.parent_attachment_slot = "barrel"  # Chain to barrel end (or base if no barrel)
	brake.mount_point = "end"
	brake.stat_modifiers = {
		"vertical_recoil": {"type": "multiplicative", "value": 0.75}
	}
	attachments[brake.attachment_id] = brake

	var compensator = AttachmentData.new()
	compensator.attachment_id = "muzzle_compensator"
	compensator.attachment_name = "Compensator"
	compensator.attachment_slot = "muzzle"
	compensator.mesh_scene_path = "res://models/Attachments/Muzzle/compensator.glb"
	compensator.description = "Reduces horizontal recoil."
	compensator.parent_attachment_slot = "barrel"  # Chain to barrel end (or base if no barrel)
	compensator.mount_point = "end"
	compensator.stat_modifiers = {
		"horizontal_recoil": {"type": "multiplicative", "value": 0.5}
	}
	attachments[compensator.attachment_id] = compensator

	var flash_hider = AttachmentData.new()
	flash_hider.attachment_id = "muzzle_flash_hider"
	flash_hider.attachment_name = "Flash Hider"
	flash_hider.attachment_slot = "muzzle"
	flash_hider.mesh_scene_path = "res://models/Attachments/Muzzle/flashhider.glb"
	flash_hider.description = "Hides muzzle flash."
	flash_hider.parent_attachment_slot = "barrel"  # Chain to barrel end (or base if no barrel)
	flash_hider.mount_point = "end"
	flash_hider.stat_modifiers = {
		"muzzle_flash_size": {"type": "multiplicative", "value": 0.3}
	}
	attachments[flash_hider.attachment_id] = flash_hider

	var boost = AttachmentData.new()
	boost.attachment_id = "muzzle_boost"
	boost.attachment_name = "Boost"
	boost.attachment_slot = "muzzle"
	boost.description = "Increases fire rate slightly."
	boost.parent_attachment_slot = "barrel"  # Chain to barrel end (or base if no barrel)
	boost.mount_point = "end"
	boost.stat_modifiers = {
		"fire_rate": {"type": "multiplicative", "value": 0.95}
	}
	attachments[boost.attachment_id] = boost
#endregion

#region AMMO ATTACHMENTS
func _create_ammo_attachments():
	var subsonic = AttachmentData.new()
	subsonic.attachment_id = "ammo_subsonic"
	subsonic.attachment_name = "Subsonic"
	subsonic.attachment_slot = "ammo_type"
	subsonic.description = "Quieter shots, reduced velocity."
	subsonic.stat_modifiers = {
		"muzzle_sound_radius": {"type": "multiplicative", "value": 0.7},
		"bullet_velocity": {"type": "multiplicative", "value": 0.8}
	}
	attachments[subsonic.attachment_id] = subsonic

	var hypersonic = AttachmentData.new()
	hypersonic.attachment_id = "ammo_hypersonic"
	hypersonic.attachment_name = "Hypersonic"
	hypersonic.attachment_slot = "ammo_type"
	hypersonic.description = "Extreme bullet velocity and range."
	hypersonic.stat_modifiers = {
		"bullet_velocity": {"type": "multiplicative", "value": 1.4},
		"effective_range": {"type": "multiplicative", "value": 1.3}
	}
	attachments[hypersonic.attachment_id] = hypersonic

	var hollowpoint = AttachmentData.new()
	hollowpoint.attachment_id = "ammo_hollowpoint"
	hollowpoint.attachment_name = "Hollowpoint"
	hollowpoint.attachment_slot = "ammo_type"
	hollowpoint.description = "Increased health damage, reduced armor penetration."
	hollowpoint.stat_modifiers = {
		"health_damage_mult": {"type": "multiplicative", "value": 1.25},
		"armor_damage_mult": {"type": "multiplicative", "value": 0.9}
	}
	attachments[hollowpoint.attachment_id] = hollowpoint

	var armorpiercing = AttachmentData.new()
	armorpiercing.attachment_id = "ammo_armorpiercing"
	armorpiercing.attachment_name = "Armorpiercing"
	armorpiercing.attachment_slot = "ammo_type"
	armorpiercing.description = "Increased armor damage, reduced health damage."
	armorpiercing.stat_modifiers = {
		"armor_damage_mult": {"type": "multiplicative", "value": 1.5},
		"vertical_recoil": {"type": "multiplicative", "value": 1.1},
	}
	attachments[armorpiercing.attachment_id] = armorpiercing

	var incendiary = AttachmentData.new()
	incendiary.attachment_id = "ammo_incendiary"
	incendiary.attachment_name = "Incendiary"
	incendiary.attachment_slot = "ammo_type"
	incendiary.description = "Ignites enemies, dealing 1 damage 3 times per second for 3 seconds. Does not stack."
	incendiary.stat_modifiers = {
		"damage": {"type": "multiplicative", "value": 0.9}  # -10% direct damage to balance burn DoT
	}
	attachments[incendiary.attachment_id] = incendiary
#endregion

#region HOP-UP ATTACHMENTS
func _create_hopup_attachments():
	var precision = AttachmentData.new()
	precision.attachment_id = "hopup_precision"
	precision.attachment_name = "Precision"
	precision.attachment_slot = "hop_up"
	precision.description = "Reduces spread and improves accuracy."
	precision.stat_modifiers = {
		"spread_growth_rate": {"type": "multiplicative", "value": 0.7},
		"max_spread": {"type": "multiplicative", "value": 0.7}
	}
	attachments[precision.attachment_id] = precision

	var velocity = AttachmentData.new()
	velocity.attachment_id = "hopup_velocity"
	velocity.attachment_name = "Velocity"
	velocity.attachment_slot = "hop_up"
	velocity.description = "Increases bullet velocity."
	velocity.stat_modifiers = {
		"bullet_velocity": {"type": "multiplicative", "value": 1.25},
		"damage": {"type": "multiplicative", "value": 1.1}
	}
	attachments[velocity.attachment_id] = velocity

	var rapid_fire = AttachmentData.new()
	rapid_fire.attachment_id = "hopup_rapid_fire"
	rapid_fire.attachment_name = "Rapid Fire"
	rapid_fire.attachment_slot = "hop_up"
	rapid_fire.description = "Increases fire rate."
	rapid_fire.stat_modifiers = {
		"fire_rate": {"type": "multiplicative", "value": 0.9},
		"vertical_recoil": {"type": "multiplicative", "value": 1.1}
	}
	attachments[rapid_fire.attachment_id] = rapid_fire
#endregion

#region OPTIC ATTACHMENTS
func _create_optic_attachments():
	var reflex = AttachmentData.new()
	reflex.attachment_id = "optic_reflex"
	reflex.attachment_name = "Reflex"
	reflex.attachment_slot = "optic"
	reflex.mesh_scene_path = "res://models/Attachments/Optics/reflex.glb"
	reflex.description = "Fast target acquisition sight."
	reflex.mount_point = "top"  # Mount on top rail of weapon
	reflex.stat_modifiers = {
		"ads_zoom": {"type": "override", "value": 65.0},
		"ads_speed": {"type": "multiplicative", "value": 1.1}
	}
	attachments[reflex.attachment_id] = reflex

	var holographic = AttachmentData.new()
	holographic.attachment_id = "optic_holographic"
	holographic.attachment_name = "Holographic"
	holographic.attachment_slot = "optic"
	holographic.description = "Clear sight picture."
	holographic.mount_point = "top"  # Mount on top rail of weapon
	holographic.stat_modifiers = {
		"ads_zoom": {"type": "override", "value": 62.0},
		"ads_speed": {"type": "multiplicative", "value": 1.05}
	}
	attachments[holographic.attachment_id] = holographic

	var red_dot = AttachmentData.new()
	red_dot.attachment_id = "optic_red_dot"
	red_dot.attachment_name = "Red Dot"
	red_dot.attachment_slot = "optic"
	red_dot.description = "Simple red dot sight."
	red_dot.mount_point = "top"  # Mount on top rail of weapon
	red_dot.stat_modifiers = {
		"ads_zoom": {"type": "override", "value": 60.0}
	}
	attachments[red_dot.attachment_id] = red_dot

	var scope = AttachmentData.new()
	scope.attachment_id = "optic_scope"
	scope.attachment_name = "Scope"
	scope.attachment_slot = "optic"
	scope.description = "4x magnification scope."
	scope.mount_point = "top"  # Mount on top rail of weapon
	scope.stat_modifiers = {
		"ads_zoom": {"type": "override", "value": 45.0},
		"ads_speed": {"type": "multiplicative", "value": 0.85}
	}
	attachments[scope.attachment_id] = scope

	var acog = AttachmentData.new()
	acog.attachment_id = "optic_acog"
	acog.attachment_name = "ACOG"
	acog.attachment_slot = "optic"
	acog.description = "Advanced combat optical gunsight."
	acog.stat_modifiers = {
		"ads_zoom": {"type": "override", "value": 40.0},
		"ads_speed": {"type": "multiplicative", "value": 0.8}
	}
	attachments[acog.attachment_id] = acog
#endregion

#region STOCK ATTACHMENTS
func _create_stock_attachments():
	var modular = AttachmentData.new()
	modular.attachment_id = "stock_modular"
	modular.attachment_name = "Modular"
	modular.attachment_slot = "stock"
	modular.description = "Balanced stock with good all-around stats."
	modular.stat_modifiers = {
		"recoil_recovery_speed": {"type": "multiplicative", "value": 1.1},
		"ads_speed": {"type": "multiplicative", "value": 1.05}
	}
	attachments[modular.attachment_id] = modular

	var no_stock = AttachmentData.new()
	no_stock.attachment_id = "stock_none"
	no_stock.attachment_name = "None"
	no_stock.attachment_slot = "stock"
	no_stock.description = "No stock, maximum mobility."
	no_stock.stat_modifiers = {
		"movement_speed_mult": {"type": "multiplicative", "value": 1.1},
		"vertical_recoil": {"type": "multiplicative", "value": 1.3}
	}
	attachments[no_stock.attachment_id] = no_stock

	var standard = AttachmentData.new()
	standard.attachment_id = "stock_standard"
	standard.attachment_name = "Standard"
	standard.attachment_slot = "stock"
	standard.mesh_scene_path = "res://models/Attachments/Stock/standard_stock.glb"
	standard.description = "Standard stock, no bonuses."
	standard.mount_point = "rear"  # Mount at back of weapon
	standard.stat_modifiers = {}
	attachments[standard.attachment_id] = standard

	var precision_stock = AttachmentData.new()
	precision_stock.attachment_id = "stock_precision"
	precision_stock.attachment_name = "Precision"
	precision_stock.attachment_slot = "stock"
	precision_stock.description = "Improved accuracy and recoil control."
	precision_stock.stat_modifiers = {
		"vertical_recoil": {"type": "multiplicative", "value": 0.85},
		"spread_recovery_rate": {"type": "multiplicative", "value": 1.15}
	}
	attachments[precision_stock.attachment_id] = precision_stock

	var heavy = AttachmentData.new()
	heavy.attachment_id = "stock_heavy"
	heavy.attachment_name = "Heavy"
	heavy.attachment_slot = "stock"
	heavy.description = "Heavy stock, great recoil control but slower."
	heavy.stat_modifiers = {
		"vertical_recoil": {"type": "multiplicative", "value": 0.7},
		"horizontal_recoil": {"type": "multiplicative", "value": 0.8},
		"movement_speed_mult": {"type": "multiplicative", "value": 0.95}
	}
	attachments[heavy.attachment_id] = heavy

	var lightweight = AttachmentData.new()
	lightweight.attachment_id = "stock_lightweight"
	lightweight.attachment_name = "Lightweight"
	lightweight.attachment_slot = "stock"
	lightweight.description = "Light stock for fast movement."
	lightweight.stat_modifiers = {
		"movement_speed_mult": {"type": "multiplicative", "value": 1.1},
		"ads_speed": {"type": "multiplicative", "value": 1.1}
	}
	attachments[lightweight.attachment_id] = lightweight
#endregion

#region MAGAZINE ATTACHMENTS
func _create_magazine_attachments():
	var standard_mag = AttachmentData.new()
	standard_mag.attachment_id = "mag_standard"
	standard_mag.attachment_name = "Standard"
	standard_mag.attachment_slot = "magazine"
	standard_mag.mesh_scene_path = "res://models/Attachments/Magazine/standard_magazine.glb"
	standard_mag.description = "Standard magazine, no changes."
	standard_mag.stat_modifiers = {}
	attachments[standard_mag.attachment_id] = standard_mag

	var speed = AttachmentData.new()
	speed.attachment_id = "mag_speed"
	speed.attachment_name = "Speed"
	speed.attachment_slot = "magazine"
	speed.description = "Fast reload magazine."
	speed.stat_modifiers = {
		"reload_time": {"type": "multiplicative", "value": 0.75},
		"mag_capacity": {"type": "additive", "value": -5}
	}
	attachments[speed.attachment_id] = speed

	var compact = AttachmentData.new()
	compact.attachment_id = "mag_compact"
	compact.attachment_name = "Compact"
	compact.attachment_slot = "magazine"
	compact.description = "Compact magazine, improved handling."
	compact.stat_modifiers = {
		"mag_capacity": {"type": "additive", "value": -10},
		"ads_speed": {"type": "multiplicative", "value": 1.1},
		"movement_speed_mult": {"type": "multiplicative", "value": 1.05}
	}
	attachments[compact.attachment_id] = compact

	var drum = AttachmentData.new()
	drum.attachment_id = "mag_drum"
	drum.attachment_name = "Drum"
	drum.attachment_slot = "magazine"
	drum.description = "Large capacity drum magazine."
	drum.stat_modifiers = {
		"mag_capacity": {"type": "override", "value": 75},
		"reload_time": {"type": "multiplicative", "value": 1.4},
		"movement_speed_mult": {"type": "multiplicative", "value": 0.9}
	}
	attachments[drum.attachment_id] = drum

	var extended = AttachmentData.new()
	extended.attachment_id = "mag_extended"
	extended.attachment_name = "Extended"
	extended.attachment_slot = "magazine"
	extended.description = "Extended magazine capacity."
	extended.stat_modifiers = {
		"mag_capacity": {"type": "override", "value": 45},
		"reload_time": {"type": "multiplicative", "value": 1.15}
	}
	attachments[extended.attachment_id] = extended
#endregion

#region UNDERBARREL ATTACHMENTS
func _create_underbarrel_attachments():
	var laser = AttachmentData.new()
	laser.attachment_id = "underbarrel_laser"
	laser.attachment_name = "Laser"
	laser.attachment_slot = "underbarrel"
	laser.description = "Laser sight for improved hip fire."
	laser.parent_attachment_slot = "rail"  # Chain to rail
	laser.mount_point = "bottom"
	laser.stat_modifiers = {
		"spread_growth_rate": {"type": "multiplicative", "value": 0.85},
		"sprint_to_fire_time": {"type": "multiplicative", "value": 0.9}
	}
	attachments[laser.attachment_id] = laser

	var flashlight = AttachmentData.new()
	flashlight.attachment_id = "underbarrel_flashlight"
	flashlight.attachment_name = "Flashlight"
	flashlight.attachment_slot = "underbarrel"
	flashlight.description = "Tactical flashlight."
	flashlight.parent_attachment_slot = "rail"  # Chain to rail
	flashlight.mount_point = "bottom"
	flashlight.stat_modifiers = {}
	# TODO: Add actual flashlight functionality
	attachments[flashlight.attachment_id] = flashlight
#endregion

#region REAR GRIP ATTACHMENTS
func _create_rear_grip_attachments():
	var ergonomic = AttachmentData.new()
	ergonomic.attachment_id = "rear_grip_ergonomic"
	ergonomic.attachment_name = "Ergonomic"
	ergonomic.attachment_slot = "rear_grip"
	ergonomic.description = "Comfortable grip for better handling."
	ergonomic.stat_modifiers = {
		"sprint_to_fire_time": {"type": "multiplicative", "value": 0.85},
		"weapon_swap_speed": {"type": "multiplicative", "value": 0.9}
	}
	attachments[ergonomic.attachment_id] = ergonomic

	var precision_grip = AttachmentData.new()
	precision_grip.attachment_id = "rear_grip_precision"
	precision_grip.attachment_name = "Precision"
	precision_grip.attachment_slot = "rear_grip"
	precision_grip.description = "Precise grip for better accuracy."
	precision_grip.stat_modifiers = {
		"recoil_randomness": {"type": "multiplicative", "value": 0.7},
		"ads_speed": {"type": "multiplicative", "value": 1.05}
	}
	attachments[precision_grip.attachment_id] = precision_grip

	var textured = AttachmentData.new()
	textured.attachment_id = "rear_grip_textured"
	textured.attachment_name = "Textured"
	textured.attachment_slot = "rear_grip"
	textured.description = "Textured grip for recoil control."
	textured.stat_modifiers = {
		"vertical_recoil": {"type": "multiplicative", "value": 0.9},
		"horizontal_recoil": {"type": "multiplicative", "value": 0.9}
	}
	attachments[textured.attachment_id] = textured

	var standard_grip = AttachmentData.new()
	standard_grip.attachment_id = "rear_grip_standard"
	standard_grip.attachment_name = "Standard"
	standard_grip.attachment_slot = "rear_grip"
	standard_grip.description = "Standard rear grip."
	standard_grip.stat_modifiers = {}
	attachments[standard_grip.attachment_id] = standard_grip

	var lightweight_grip = AttachmentData.new()
	lightweight_grip.attachment_id = "rear_grip_lightweight"
	lightweight_grip.attachment_name = "Lightweight"
	lightweight_grip.attachment_slot = "rear_grip"
	lightweight_grip.description = "Light grip for fast handling."
	lightweight_grip.stat_modifiers = {
		"ads_speed": {"type": "multiplicative", "value": 1.12},
		"weapon_swap_speed": {"type": "multiplicative", "value": 0.85}
	}
	attachments[lightweight_grip.attachment_id] = lightweight_grip
#endregion

#region BARREL ATTACHMENTS
func _create_barrel_attachments():
	var standard_barrel = AttachmentData.new()
	standard_barrel.attachment_id = "barrel_standard"
	standard_barrel.attachment_name = "Standard"
	standard_barrel.attachment_slot = "barrel"
	standard_barrel.mesh_scene_path = "res://models/Attachments/Barrel/standard_barrel.glb"
	standard_barrel.description = "Standard barrel."
	standard_barrel.mount_point = "end"  # Mount to front of base weapon
	standard_barrel.stat_modifiers = {}
	attachments[standard_barrel.attachment_id] = standard_barrel

	var extended = AttachmentData.new()
	extended.attachment_id = "barrel_extended"
	extended.attachment_name = "Extended"
	extended.attachment_slot = "barrel"
	extended.mesh_scene_path = "res://models/Attachments/Barrel/extended_barrel.glb"
	extended.description = "Longer barrel for range and velocity."
	extended.mount_point = "end"  # Mount to front of base weapon
	extended.stat_modifiers = {
		"effective_range": {"type": "multiplicative", "value": 1.25},
		"bullet_velocity": {"type": "multiplicative", "value": 1.15},
		"ads_speed": {"type": "multiplicative", "value": 0.9}
	}
	attachments[extended.attachment_id] = extended

	var compact_barrel = AttachmentData.new()
	compact_barrel.attachment_id = "barrel_compact"
	compact_barrel.attachment_name = "Compact"
	compact_barrel.attachment_slot = "barrel"
	compact_barrel.mesh_scene_path = "res://models/Attachments/Barrel/compact_barrel.glb"
	compact_barrel.description = "Short barrel for mobility."
	compact_barrel.mount_point = "end"  # Mount to front of base weapon
	compact_barrel.position_offset = Vector3(0, 0, 2.0)  # Adjust Z to position barrel correctly
	compact_barrel.stat_modifiers = {
		"effective_range": {"type": "multiplicative", "value": 0.8},
		"ads_speed": {"type": "multiplicative", "value": 1.15},
		"movement_speed_mult": {"type": "multiplicative", "value": 1.05}
	}
	attachments[compact_barrel.attachment_id] = compact_barrel

	var velocity_barrel = AttachmentData.new()
	velocity_barrel.attachment_id = "barrel_velocity"
	velocity_barrel.attachment_name = "Velocity"
	velocity_barrel.attachment_slot = "barrel"
	velocity_barrel.description = "Optimized for bullet velocity."
	velocity_barrel.mount_point = "end"  # Mount to front of base weapon
	velocity_barrel.stat_modifiers = {
		"bullet_velocity": {"type": "multiplicative", "value": 1.2}
	}
	attachments[velocity_barrel.attachment_id] = velocity_barrel

	var heavy_barrel = AttachmentData.new()
	heavy_barrel.attachment_id = "barrel_heavy"
	heavy_barrel.attachment_name = "Heavy"
	heavy_barrel.attachment_slot = "barrel"
	heavy_barrel.mount_point = "end"  # Mount to front of base weapon
	heavy_barrel.description = "Heavy barrel for stability."
	heavy_barrel.stat_modifiers = {
		"vertical_recoil": {"type": "multiplicative", "value": 0.8},
		"spread_growth_rate": {"type": "multiplicative", "value": 0.85},
		"movement_speed_mult": {"type": "multiplicative", "value": 0.93}
	}
	attachments[heavy_barrel.attachment_id] = heavy_barrel

	var lightweight_barrel = AttachmentData.new()
	lightweight_barrel.attachment_id = "barrel_lightweight"
	lightweight_barrel.attachment_name = "Lightweight"
	lightweight_barrel.attachment_slot = "barrel"
	lightweight_barrel.description = "Light barrel for handling."
	lightweight_barrel.stat_modifiers = {
		"ads_speed": {"type": "multiplicative", "value": 1.1},
		"movement_speed_mult": {"type": "multiplicative", "value": 1.06}
	}
	attachments[lightweight_barrel.attachment_id] = lightweight_barrel
#endregion

#region RAIL ATTACHMENTS
func _create_rail_attachments():
	var standard_rail = AttachmentData.new()
	standard_rail.attachment_id = "rail_standard"
	standard_rail.attachment_name = "Standard"
	standard_rail.attachment_slot = "rail"
	standard_rail.description = "Standard rail system."
	standard_rail.stat_modifiers = {}
	attachments[standard_rail.attachment_id] = standard_rail

	var extended_rail = AttachmentData.new()
	extended_rail.attachment_id = "rail_extended"
	extended_rail.attachment_name = "Extended"
	extended_rail.attachment_slot = "rail"
	extended_rail.description = "Extended rail for more attachments."
	extended_rail.stat_modifiers = {
		"spread_recovery_rate": {"type": "multiplicative", "value": 1.1}
	}
	attachments[extended_rail.attachment_id] = extended_rail

	var compact_rail = AttachmentData.new()
	compact_rail.attachment_id = "rail_compact"
	compact_rail.attachment_name = "Compact"
	compact_rail.attachment_slot = "rail"
	compact_rail.description = "Compact rail, lightweight."
	compact_rail.stat_modifiers = {
		"movement_speed_mult": {"type": "multiplicative", "value": 1.03}
	}
	attachments[compact_rail.attachment_id] = compact_rail

	var heavy_rail = AttachmentData.new()
	heavy_rail.attachment_id = "rail_heavy"
	heavy_rail.attachment_name = "Heavy"
	heavy_rail.attachment_slot = "rail"
	heavy_rail.description = "Heavy duty rail."
	heavy_rail.stat_modifiers = {
		"vertical_recoil": {"type": "multiplicative", "value": 0.92}
	}
	attachments[heavy_rail.attachment_id] = heavy_rail

	var lightweight_rail = AttachmentData.new()
	lightweight_rail.attachment_id = "rail_lightweight"
	lightweight_rail.attachment_name = "Lightweight"
	lightweight_rail.attachment_slot = "rail"
	lightweight_rail.mesh_scene_path = "res://models/Attachments/Rail/lightweight_rail.glb"
	lightweight_rail.description = "Lightweight rail system."
	lightweight_rail.mount_point = "end"  # Mount at same location as barrel (BarrelAttachmentPoint)
	lightweight_rail.stat_modifiers = {
		"ads_speed": {"type": "multiplicative", "value": 1.08}
	}
	attachments[lightweight_rail.attachment_id] = lightweight_rail
#endregion

#region FOREGRIP ATTACHMENTS
func _create_foregrip_attachments():
	var angled = AttachmentData.new()
	angled.attachment_id = "foregrip_angled"
	angled.attachment_name = "Angled"
	angled.attachment_slot = "foregrip"
	angled.mesh_scene_path = "res://models/Attachments/Foregrip/angled_grip.glb"
	angled.description = "Angled grip for faster ADS."
	angled.parent_attachment_slot = "rail"  # Chain to rail
	angled.mount_point = "bottom"
	angled.stat_modifiers = {
		"ads_speed": {"type": "multiplicative", "value": 1.12},
		"horizontal_recoil": {"type": "multiplicative", "value": 1.05}
	}
	attachments[angled.attachment_id] = angled

	var horizontal = AttachmentData.new()
	horizontal.attachment_id = "foregrip_horizontal"
	horizontal.attachment_name = "Horizontal"
	horizontal.attachment_slot = "foregrip"
	horizontal.description = "Horizontal grip for recoil control."
	horizontal.stat_modifiers = {
		"horizontal_recoil": {"type": "multiplicative", "value": 0.75}
	}
	attachments[horizontal.attachment_id] = horizontal

	var vertical = AttachmentData.new()
	vertical.attachment_id = "foregrip_vertical"
	vertical.attachment_name = "Vertical"
	vertical.attachment_slot = "foregrip"
	vertical.mesh_scene_path = "res://models/Attachments/Foregrip/vertical_grip.glb"
	vertical.description = "Vertical grip for vertical recoil control."
	vertical.parent_attachment_slot = "rail"  # Chain to rail
	vertical.mount_point = "bottom"
	vertical.stat_modifiers = {
		"vertical_recoil": {"type": "multiplicative", "value": 0.75}
	}
	attachments[vertical.attachment_id] = vertical

	var handstop = AttachmentData.new()
	handstop.attachment_id = "foregrip_handstop"
	handstop.attachment_name = "Handstop"
	handstop.attachment_slot = "foregrip"
	handstop.mesh_scene_path = "res://models/Attachments/Foregrip/handstop.glb"
	handstop.description = "Minimal handstop for control."
	handstop.parent_attachment_slot = "rail"  # Chain to rail
	handstop.mount_point = "bottom"
	handstop.stat_modifiers = {
		"ads_speed": {"type": "multiplicative", "value": 1.05},
		"vertical_recoil": {"type": "multiplicative", "value": 0.95}
	}
	attachments[handstop.attachment_id] = handstop

	var lightweight_foregrip = AttachmentData.new()
	lightweight_foregrip.attachment_id = "foregrip_lightweight"
	lightweight_foregrip.attachment_name = "Lightweight"
	lightweight_foregrip.attachment_slot = "foregrip"
	lightweight_foregrip.description = "Lightweight foregrip."
	lightweight_foregrip.stat_modifiers = {
		"movement_speed_mult": {"type": "multiplicative", "value": 1.05},
		"ads_speed": {"type": "multiplicative", "value": 1.08}
	}
	attachments[lightweight_foregrip.attachment_id] = lightweight_foregrip
#endregion

## Get attachment by ID
func get_attachment(attachment_id: String) -> AttachmentData:
	return attachments.get(attachment_id, null)

## Get all attachments for a specific slot
func get_attachments_for_slot(slot_name: String) -> Array:
	var result = []
	for att_id in attachments:
		var att = attachments[att_id]
		if att.attachment_slot == slot_name:
			result.append(att)
	return result

## Get all available attachment slots
func get_all_slots() -> Array:
	return ["muzzle", "ammo_type", "hop_up", "optic", "stock", "magazine", "underbarrel", "rear_grip", "barrel", "rail", "foregrip"]
