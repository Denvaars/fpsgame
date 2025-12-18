##############################################################################
# Loadout Manager - Singleton
# Manages player loadout (weapons, abilities) and persistence
##############################################################################

extends Node

# Loadout save file path
const LOADOUT_SAVE_PATH = "user://loadout.save"

# Available weapons for each slot
const ALL_PRIMARY_WEAPONS = [
	"Test AR-15",  # NEW: Modular weapon with 3D attachments
	"AR-15", "AK-47", "M4A1", "FN SCAR", "G36",
	"Shotgun", "SMG", "Sniper Rifle"
]

const SIDEARM_WEAPONS = ["Pistol"]

# Available abilities (only implemented ones)
const TACTICAL_ABILITIES = [
	"Stim",
	"Phase"
]

const MOVEMENT_ABILITIES = [
	"None",
	"Double Jump",
	"Dash"
]

const ARMOR_VESTS = [
	"light",
	"standard",
	"heavy"
]

# Current loadout (default values)
# NEW FORMAT: Supports both simple weapon names (legacy) and full configs with attachments
var current_loadout = {
	"weapons": {
		"slot_1": {
			"base_weapon": "AR-15",
			"attachments": {},  # Empty = use legacy weapon script
			"cosmetics": {}
		},
		"slot_2": {
			"base_weapon": "Shotgun",
			"attachments": {},
			"cosmetics": {}
		},
		"slot_3": {
			"base_weapon": "Pistol",
			"attachments": {},
			"cosmetics": {}
		}
	},
	"tactical_ability": "Stim",
	"movement_ability": "Double Jump",
	"armor_vest": "standard"
}

##############################################################################
# INITIALIZATION
##############################################################################

func _ready():
	load_loadout()
	print("LoadoutManager initialized")
	print("Current loadout: ", current_loadout)

##############################################################################
# LOADOUT MANAGEMENT
##############################################################################

func set_weapon(slot: int, weapon: String):
	"""Set weapon for a specific slot (1-3)"""
	var slot_key = "slot_%d" % slot

	# Ensure slot exists with new format
	if not current_loadout.weapons.has(slot_key) or not current_loadout.weapons[slot_key] is Dictionary:
		current_loadout.weapons[slot_key] = {
			"base_weapon": weapon,
			"attachments": {},
			"cosmetics": {}
		}
	else:
		current_loadout.weapons[slot_key]["base_weapon"] = weapon

	save_loadout()
	print("Set weapon for ", slot_key, ": ", weapon)

func set_tactical_ability(ability: String):
	"""Set tactical ability"""
	if ability in TACTICAL_ABILITIES:
		current_loadout.tactical_ability = ability
		save_loadout()
		print("Set tactical ability: ", ability)

func set_movement_ability(ability: String):
	"""Set movement ability"""
	if ability in MOVEMENT_ABILITIES:
		current_loadout.movement_ability = ability
		save_loadout()
		print("Set movement ability: ", ability)

func set_armor_vest(vest: String):
	"""Set armor vest type"""
	if vest in ARMOR_VESTS:
		current_loadout.armor_vest = vest
		save_loadout()
		print("Set armor vest: ", vest)

func get_armor_vest() -> String:
	"""Get current armor vest"""
	return current_loadout.get("armor_vest", "standard")

func get_loadout() -> Dictionary:
	"""Get current loadout"""
	return current_loadout.duplicate(true)

func get_weapon_for_slot(slot: int) -> String:
	"""Get weapon name for a specific slot"""
	var slot_key = "slot_%d" % slot
	var slot_data = current_loadout.weapons.get(slot_key, "Pistol")

	# Handle both old format (string) and new format (dictionary)
	if slot_data is String:
		return slot_data  # Legacy format
	elif slot_data is Dictionary:
		return slot_data.get("base_weapon", "Pistol")  # New format
	else:
		return "Pistol"  # Fallback

##############################################################################
# ATTACHMENT MANAGEMENT (NEW)
##############################################################################

func get_attachment_config(slot: int) -> Dictionary:
	"""Get attachment configuration for a weapon slot"""
	var slot_key = "slot_%d" % slot
	var slot_data = current_loadout.weapons.get(slot_key, {})

	if slot_data is Dictionary:
		return slot_data.get("attachments", {})
	return {}

func set_attachment(slot: int, attachment_slot: String, attachment_id: String):
	"""Set attachment for a specific weapon slot"""
	var slot_key = "slot_%d" % slot

	# Ensure slot exists with new format
	if not current_loadout.weapons.has(slot_key) or not current_loadout.weapons[slot_key] is Dictionary:
		current_loadout.weapons[slot_key] = {
			"base_weapon": "AR-15",
			"attachments": {},
			"cosmetics": {}
		}

	# Set attachment
	current_loadout.weapons[slot_key]["attachments"][attachment_slot] = attachment_id
	save_loadout()
	print("Set attachment for ", slot_key, " ", attachment_slot, ": ", attachment_id)

func get_cosmetic_config(slot: int) -> Dictionary:
	"""Get cosmetic configuration for a weapon slot"""
	var slot_key = "slot_%d" % slot
	var slot_data = current_loadout.weapons.get(slot_key, {})

	if slot_data is Dictionary:
		return slot_data.get("cosmetics", {})
	return {}

func set_cosmetic(slot: int, cosmetic_type: String, value):
	"""Set cosmetic for a specific weapon slot"""
	var slot_key = "slot_%d" % slot

	# Ensure slot exists with new format
	if not current_loadout.weapons.has(slot_key) or not current_loadout.weapons[slot_key] is Dictionary:
		current_loadout.weapons[slot_key] = {
			"base_weapon": "AR-15",
			"attachments": {},
			"cosmetics": {}
		}

	# Set cosmetic
	current_loadout.weapons[slot_key]["cosmetics"][cosmetic_type] = value
	save_loadout()
	print("Set cosmetic for ", slot_key, " ", cosmetic_type, ": ", value)

func get_weapon_config_for_slot(slot: int) -> WeaponConfig:
	"""Get complete WeaponConfig for a slot (with attachments)"""
	var weapon_name = get_weapon_for_slot(slot)
	var attachment_config = get_attachment_config(slot)
	var cosmetic_config = get_cosmetic_config(slot)

	# Modular weapons that ALWAYS use BaseWeapon system (even with no attachments)
	var modular_weapons = ["Test AR-15"]
	var is_modular = weapon_name in modular_weapons

	# If no attachments configured and not a modular weapon, return null (use legacy weapon)
	if attachment_config.is_empty() and not is_modular:
		return null

	# Create WeaponConfig with attachments
	var config = WeaponDefaults.create_default_config(weapon_name)
	if config:
		config.equipped_attachments = attachment_config.duplicate()

		# Apply cosmetics
		if cosmetic_config.has("primary_material"):
			config.primary_material = cosmetic_config["primary_material"]
		if cosmetic_config.has("secondary_material"):
			config.secondary_material = cosmetic_config["secondary_material"]
		if cosmetic_config.has("decal"):
			config.equipped_decal = cosmetic_config["decal"]
		if cosmetic_config.has("charm"):
			config.equipped_charm = cosmetic_config["charm"]
		if cosmetic_config.has("skin"):
			config.equipped_skin = cosmetic_config["skin"]
		if cosmetic_config.has("tracer"):
			config.tracer_type = cosmetic_config["tracer"]
		if cosmetic_config.has("reactive_anim"):
			config.reactive_anim = cosmetic_config["reactive_anim"]

	return config

##############################################################################
# PERSISTENCE
##############################################################################

func save_loadout():
	"""Save loadout to file"""
	var file = FileAccess.open(LOADOUT_SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_var(current_loadout)
		file.close()
		print("Loadout saved to: ", LOADOUT_SAVE_PATH)
	else:
		print("Failed to save loadout")

func load_loadout():
	"""Load loadout from file"""
	if FileAccess.file_exists(LOADOUT_SAVE_PATH):
		var file = FileAccess.open(LOADOUT_SAVE_PATH, FileAccess.READ)
		if file:
			var loaded_data = file.get_var()
			file.close()

			# Validate loaded data
			if loaded_data is Dictionary and loaded_data.has("weapons"):
				current_loadout = loaded_data

				# Migrate old tactical abilities to "Stim"
				var old_tactical = current_loadout.get("tactical_ability", "")
				if old_tactical in ["Speed Boost", "Frag Grenade", "Flash Grenade", "Smoke Grenade", "Tactical Scanner", "Deployable Shield"]:
					current_loadout.tactical_ability = "Stim"
					print("Migrated old tactical ability '", old_tactical, "' to Stim")

				# Clean up old slot_4 if it exists
				if current_loadout.weapons.has("slot_4"):
					current_loadout.weapons.erase("slot_4")
					print("Removed old slot_4 from loadout")

				# Migrate old weapon format (string) to new format (dictionary)
				for slot_key in ["slot_1", "slot_2", "slot_3"]:
					if current_loadout.weapons.has(slot_key):
						var slot_data = current_loadout.weapons[slot_key]
						if slot_data is String:
							# Convert old format to new format
							current_loadout.weapons[slot_key] = {
								"base_weapon": slot_data,
								"attachments": {},
								"cosmetics": {}
							}
							print("Migrated ", slot_key, " from old format to new format")

				# Save migrated loadout
				save_loadout()

				print("Loadout loaded from: ", LOADOUT_SAVE_PATH)
			else:
				print("Invalid loadout data, using defaults")
		else:
			print("Failed to open loadout file")
	else:
		print("No saved loadout found, using defaults")

func reset_to_defaults():
	"""Reset loadout to default values"""
	current_loadout = {
		"weapons": {
			"slot_1": {
				"base_weapon": "AR-15",
				"attachments": {},
				"cosmetics": {}
			},
			"slot_2": {
				"base_weapon": "Shotgun",
				"attachments": {},
				"cosmetics": {}
			},
			"slot_3": {
				"base_weapon": "Pistol",
				"attachments": {},
				"cosmetics": {}
			}
		},
		"tactical_ability": "Stim",
		"movement_ability": "Double Jump",
		"armor_vest": "standard"
	}
	save_loadout()
	print("Loadout reset to defaults")
