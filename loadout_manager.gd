##############################################################################
# Loadout Manager - Singleton
# Manages player loadout (weapons, abilities) and persistence
##############################################################################

extends Node

# Loadout save file path
const LOADOUT_SAVE_PATH = "user://loadout.save"

# Available weapons for each slot
const ALL_PRIMARY_WEAPONS = [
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

# Current loadout (default values)
var current_loadout = {
	"weapons": {
		"slot_1": "AR-15",      # Primary
		"slot_2": "Shotgun",    # Secondary
		"slot_3": "Pistol"      # Sidearm
	},
	"tactical_ability": "Stim",
	"movement_ability": "Double Jump"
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
	"""Set weapon for a specific slot (1-4)"""
	var slot_key = "slot_%d" % slot
	current_loadout.weapons[slot_key] = weapon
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

func get_loadout() -> Dictionary:
	"""Get current loadout"""
	return current_loadout.duplicate(true)

func get_weapon_for_slot(slot: int) -> String:
	"""Get weapon name for a specific slot"""
	var slot_key = "slot_%d" % slot
	return current_loadout.weapons.get(slot_key, "Pistol")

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
			"slot_1": "AR-15",      # Primary
			"slot_2": "Shotgun",    # Secondary
			"slot_3": "Pistol"      # Sidearm
		},
		"tactical_ability": "Stim",
		"movement_ability": "Double Jump"
	}
	save_loadout()
	print("Loadout reset to defaults")
