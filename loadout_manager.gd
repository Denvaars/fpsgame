##############################################################################
# Loadout Manager - Singleton
# Manages player loadout (weapons, abilities) and persistence
##############################################################################

extends Node

# Loadout save file path
const LOADOUT_SAVE_PATH = "user://loadout.save"

# Available weapons for each slot (ALL MODULAR)
const ALL_PRIMARY_WEAPONS = [
	"Test AR-15", "AK-47", #"M4A1", "QBZ", "Scorpion", "Heavy Sniper", # Assault Rifles
	"LMG",  # Support Weapons
	"DMR", "SPR",   # Marksman/Sniper Rifles
	"Striker", "Pump Shotgun", "Rapid Shotgun",  # Shotguns
	"Mac"  # SMGs
]

const SIDEARM_WEAPONS = ["Revolver", "Cappa", "Double Barrel", "Deagle", "Auto Pistol", "Burst Pistol"] #"Pistol"

const MELEE_WEAPONS = ["Knife", "Katana"]

# Available abilities (only implemented ones)
const TACTICAL_ABILITIES = [
	"Stim",
	"Phase",
	"Flash Grenade"
]

const LETHAL_ABILITIES = [
	"Grenade",
	"Molotov",
	"Sticky Grenade",
	"Throwing Knife"
]

const MOVEMENT_ABILITIES = [
	"None",
	"Double Jump",
	"Dash",
	"Jetpack"
]

const ARMOR_VESTS = [
	"light",
	"standard",
	"heavy"
]

# Multi-loadout support
var loadouts: Array = []              # Array of loadout dictionaries
var active_loadout_index: int = 0     # Currently active loadout
var next_loadout_id: int = 1          # Auto-increment for new loadouts

# Current loadout (computed property for backward compatibility)
var current_loadout: Dictionary:
	get:
		if loadouts.is_empty():
			return _get_default_loadout()
		return loadouts[active_loadout_index]
	set(value):
		if loadouts.is_empty():
			loadouts.append(value)
		else:
			loadouts[active_loadout_index] = value

##############################################################################
# INITIALIZATION
##############################################################################

func _ready():
	load_loadout()
	print("LoadoutManager initialized")
	print("Current loadout: ", current_loadout)

func _get_default_loadout() -> Dictionary:
	"""Get a default loadout structure with weapon defaults"""
	# Get default attachments for each weapon
	var slot1_config = WeaponDefaults.create_default_config("Test AR-15")
	var slot2_config = WeaponDefaults.create_default_config("Pump Shotgun")
	var slot3_config = WeaponDefaults.create_default_config("Revolver")
	var slot4_config = WeaponDefaults.create_default_config("Knife")

	return {
		"weapons": {
			"slot_1": {
				"base_weapon": "Test AR-15",
				"attachments": slot1_config.equipped_attachments.duplicate() if slot1_config else {},
				"cosmetics": {}
			},
			"slot_2": {
				"base_weapon": "Pump Shotgun",
				"attachments": slot2_config.equipped_attachments.duplicate() if slot2_config else {},
				"cosmetics": {}
			},
			"slot_3": {
				"base_weapon": "Revolver",
				"attachments": slot3_config.equipped_attachments.duplicate() if slot3_config else {},
				"cosmetics": {}
			},
			"slot_4": {
				"base_weapon": "Knife",
				"attachments": slot4_config.equipped_attachments.duplicate() if slot4_config else {},
				"cosmetics": {}
			}
		},
		"tactical_ability": "Stim",
		"lethal_ability": "Grenade",
		"movement_ability": "Double Jump",
		"armor_vest": "standard"
	}

##############################################################################
# LOADOUT MANAGEMENT
##############################################################################

func set_weapon(slot: int, weapon: String):
	"""Set weapon for a specific slot (1-3) - Initializes with default attachments"""
	var slot_key = "slot_%d" % slot

	# Get default attachments from weapon config
	var default_config = WeaponDefaults.create_default_config(weapon)
	var default_attachments = {}
	if default_config:
		default_attachments = default_config.equipped_attachments.duplicate()

	# Set weapon with default attachments
	current_loadout.weapons[slot_key] = {
		"base_weapon": weapon,
		"attachments": default_attachments,  # Initialize with defaults
		"cosmetics": {}
	}

	save_loadout()
	print("Set weapon for ", slot_key, ": ", weapon, " (initialized with ", default_attachments.size(), " default attachments)")

func set_tactical_ability(ability: String):
	"""Set tactical ability"""
	if ability in TACTICAL_ABILITIES:
		current_loadout.tactical_ability = ability
		save_loadout()
		print("Set tactical ability: ", ability)

func set_lethal_ability(ability: String):
	"""Set lethal ability"""
	if ability in LETHAL_ABILITIES:
		current_loadout.lethal_ability = ability
		save_loadout()
		print("Set lethal ability: ", ability)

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
# MULTI-LOADOUT MANAGEMENT (NEW)
##############################################################################

func get_all_loadouts() -> Array:
	"""Get all loadouts for display"""
	return loadouts

func get_loadout_by_id(loadout_id: int) -> Dictionary:
	"""Get specific loadout by ID"""
	for loadout in loadouts:
		if loadout.get("id") == loadout_id:
			return loadout
	return {}

func create_loadout(name: String) -> int:
	"""Create new loadout with default values"""
	var new_loadout = _get_default_loadout()
	new_loadout["id"] = next_loadout_id
	new_loadout["name"] = name
	loadouts.append(new_loadout)
	var created_id = next_loadout_id
	next_loadout_id += 1
	save_loadout()
	print("Created new loadout: ", name, " (ID: ", created_id, ")")
	return created_id

func delete_loadout(loadout_id: int) -> bool:
	"""Delete loadout by ID - prevents deleting last loadout"""
	if loadouts.size() <= 1:
		print("Cannot delete last loadout!")
		return false

	for i in range(loadouts.size()):
		if loadouts[i].get("id") == loadout_id:
			loadouts.remove_at(i)
			# Adjust active index if needed
			if active_loadout_index >= loadouts.size():
				active_loadout_index = loadouts.size() - 1
			save_loadout()
			print("Deleted loadout ID: ", loadout_id)
			return true

	print("Loadout not found: ", loadout_id)
	return false

func rename_loadout(loadout_id: int, new_name: String):
	"""Rename existing loadout"""
	for loadout in loadouts:
		if loadout.get("id") == loadout_id:
			loadout["name"] = new_name
			save_loadout()
			print("Renamed loadout ID ", loadout_id, " to: ", new_name)
			return
	print("Loadout not found: ", loadout_id)

func set_active_loadout(loadout_id: int):
	"""Switch active loadout by ID"""
	for i in range(loadouts.size()):
		if loadouts[i].get("id") == loadout_id:
			active_loadout_index = i
			save_loadout()
			print("Switched to loadout: ", loadouts[i].get("name"))
			return
	print("Loadout not found: ", loadout_id)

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
			"base_weapon": "Test AR-15",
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
			"base_weapon": "Test AR-15",
			"attachments": {},
			"cosmetics": {}
		}

	# Set cosmetic
	current_loadout.weapons[slot_key]["cosmetics"][cosmetic_type] = value
	save_loadout()
	print("Set cosmetic for ", slot_key, " ", cosmetic_type, ": ", value)

func set_material(slot: int, material_type: String, material_id):
	"""Set material preset ID for a weapon slot (supports both String IDs and Color for backward compatibility)"""
	set_cosmetic(slot, material_type + "_material", material_id)

func get_material(slot: int, material_type: String):
	"""Get material preset ID for a weapon slot (returns String ID or Color for backward compatibility)"""
	var cosmetics = get_cosmetic_config(slot)
	var key = material_type + "_material"
	if cosmetics.has(key):
		return cosmetics[key]
	# Return default material IDs
	if material_type == "primary":
		return "white"
	elif material_type == "secondary":
		return "black"
	elif material_type == "emissive":
		return "orange"
	return "white"

func get_weapon_config_for_slot(slot: int) -> WeaponConfig:
	"""Get complete WeaponConfig for a slot (with attachments)"""
	var weapon_name = get_weapon_for_slot(slot)
	var attachment_config = get_attachment_config(slot)
	var cosmetic_config = get_cosmetic_config(slot)

	# Modular weapons that ALWAYS use BaseWeapon system (even with no attachments)
	var modular_weapons = [
		"Test AR-15", "AK-47", "M4A1", "Scorpion", "Pump Shotgun", "SPR", "QBZ", "LMG", "DMR", "Striker",
		"Mac", "Rapid Shotgun", "Heavy Sniper",
		"Revolver", "Cappa", "Double Barrel", "Deagle", "Auto Pistol", "Burst Pistol", # Sidearms
		"Knife", "Katana"  # Melee
		]
	var is_modular = weapon_name in modular_weapons

	# If no attachments configured and not a modular weapon, return null (use legacy weapon)
	if attachment_config.is_empty() and not is_modular:
		return null

	# Create WeaponConfig with attachments
	var config = WeaponDefaults.create_default_config(weapon_name)
	if config:
		# Merge loadout attachments with defaults (loadout overrides defaults)
		for slot_name in attachment_config:
			config.equipped_attachments[slot_name] = attachment_config[slot_name]

		# Apply cosmetics
		if cosmetic_config.has("primary_material"):
			config.primary_material = cosmetic_config["primary_material"]
		if cosmetic_config.has("secondary_material"):
			config.secondary_material = cosmetic_config["secondary_material"]
		if cosmetic_config.has("emissive_material"):
			config.emissive_material = cosmetic_config["emissive_material"]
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
	"""Save all loadouts to file (new v2 format)"""
	var save_data = {
		"version": 2,
		"loadouts": loadouts,
		"active_loadout_index": active_loadout_index,
		"next_loadout_id": next_loadout_id
	}
	var file = FileAccess.open(LOADOUT_SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_var(save_data)
		file.close()
		print("Loadouts saved (v2) to: ", LOADOUT_SAVE_PATH)
	else:
		print("Failed to save loadouts")

func reset_loadout():
	"""Delete saved loadout to force fresh defaults"""
	if FileAccess.file_exists(LOADOUT_SAVE_PATH):
		DirAccess.remove_absolute(LOADOUT_SAVE_PATH)
		print("Loadout reset! Restart game to use new defaults.")
	else:
		print("No saved loadout found.")

func load_loadout():
	"""Load loadouts from file with migration support"""
	if not FileAccess.file_exists(LOADOUT_SAVE_PATH):
		print("No saved loadout found, initializing defaults")
		_initialize_default_loadouts()
		return

	var file = FileAccess.open(LOADOUT_SAVE_PATH, FileAccess.READ)
	if not file:
		print("Failed to open loadout file, initializing defaults")
		_initialize_default_loadouts()
		return

	var loaded_data = file.get_var()
	file.close()

	# Check version and handle accordingly
	if loaded_data is Dictionary:
		if loaded_data.has("version") and loaded_data["version"] == 2:
			# New format (v2) - load directly
			loadouts = loaded_data.get("loadouts", [])
			active_loadout_index = loaded_data.get("active_loadout_index", 0)
			next_loadout_id = loaded_data.get("next_loadout_id", 1)

			# Ensure all loadouts have slot_4 (melee)
			for loadout in loadouts:
				if not loadout.get("weapons", {}).has("slot_4"):
					var slot4_config = WeaponDefaults.create_default_config("Knife")
					loadout["weapons"]["slot_4"] = {
						"base_weapon": "Knife",
						"attachments": slot4_config.equipped_attachments.duplicate() if slot4_config else {},
						"cosmetics": {}
					}
					print("Added slot_4 (Knife) to existing loadout: ", loadout.get("name", "Unknown"))

			save_loadout()  # Save the updated loadouts
			print("Loaded v2 loadout format with ", loadouts.size(), " loadouts")
		elif loaded_data.has("weapons"):
			# Old format (v1) - migrate
			print("Detected v1 loadout format, migrating...")
			_migrate_from_v1(loaded_data)
		else:
			print("Unknown loadout format, using defaults")
			_initialize_default_loadouts()
	else:
		print("Invalid loadout data, using defaults")
		_initialize_default_loadouts()

func _initialize_default_loadouts():
	"""Initialize with one default loadout"""
	var default_loadout = _get_default_loadout()
	default_loadout["id"] = 1
	default_loadout["name"] = "Loadout 1"
	loadouts = [default_loadout]
	active_loadout_index = 0
	next_loadout_id = 2
	save_loadout()
	print("Initialized default loadout")

func _migrate_from_v1(old_data: Dictionary):
	"""Migrate old single-loadout format to new multi-loadout format"""
	print("Migrating loadout from v1 to v2...")

	# Create first loadout from old data
	var migrated_loadout = old_data.duplicate(true)
	migrated_loadout["id"] = 1
	migrated_loadout["name"] = "Loadout 1"

	# Migrate old tactical abilities to "Stim"
	var old_tactical = migrated_loadout.get("tactical_ability", "")
	if old_tactical in ["Speed Boost", "Frag Grenade", "Flash Grenade", "Smoke Grenade", "Tactical Scanner", "Deployable Shield"]:
		migrated_loadout["tactical_ability"] = "Stim"
		print("Migrated old tactical ability '", old_tactical, "' to Stim")

	# Add slot_4 (melee) if it doesn't exist
	if not migrated_loadout.get("weapons", {}).has("slot_4"):
		var slot4_config = WeaponDefaults.create_default_config("Knife")
		migrated_loadout["weapons"]["slot_4"] = {
			"base_weapon": "Knife",
			"attachments": slot4_config.equipped_attachments.duplicate() if slot4_config else {},
			"cosmetics": {}
		}
		print("Added slot_4 (Knife) to migrated loadout")

	# Migrate old weapon format (string) to new format (dictionary)
	for slot_key in ["slot_1", "slot_2", "slot_3"]:
		if migrated_loadout.get("weapons", {}).has(slot_key):
			var slot_data = migrated_loadout["weapons"][slot_key]
			if slot_data is String:
				migrated_loadout["weapons"][slot_key] = {
					"base_weapon": slot_data,
					"attachments": {},
					"cosmetics": {}
				}
				print("Migrated ", slot_key, " from string to dictionary format")

	loadouts = [migrated_loadout]
	active_loadout_index = 0
	next_loadout_id = 2

	save_loadout()  # Save in new format
	print("Migration complete! Loadout is now v2 format.")

func reset_to_defaults():
	"""Reset all loadouts to default values"""
	_initialize_default_loadouts()
	print("All loadouts reset to defaults")
