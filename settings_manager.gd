##############################################################################
# Settings Manager - Singleton
# Manages game settings persistence and application
##############################################################################

extends Node

const SETTINGS_PATH = "user://settings.cfg"

# Default settings
var settings = {
	"mouse_sensitivity": 0.003,
	"master_volume": 1.0,
	"display_mode": "windowed",  # windowed, fullscreen, borderless
	"fov": 75.0
}

func _ready():
	load_settings()
	apply_settings()
	print("SettingsManager initialized with settings: ", settings)

##############################################################################
# SETTINGS PERSISTENCE
##############################################################################

func load_settings():
	"""Load settings from config file"""
	var config = ConfigFile.new()
	var err = config.load(SETTINGS_PATH)
	if err == OK:
		for key in settings.keys():
			settings[key] = config.get_value("settings", key, settings[key])
		print("Settings loaded from: ", SETTINGS_PATH)
	else:
		print("No saved settings found, using defaults")

func save_settings():
	"""Save settings to config file"""
	var config = ConfigFile.new()
	for key in settings.keys():
		config.set_value("settings", key, settings[key])
	var err = config.save(SETTINGS_PATH)
	if err == OK:
		print("Settings saved to: ", SETTINGS_PATH)
	else:
		print("Failed to save settings: ", err)

##############################################################################
# SETTINGS APPLICATION
##############################################################################

func apply_settings():
	"""Apply all settings to the game"""
	# Apply volume
	var volume_db = linear_to_db(settings.master_volume)
	AudioServer.set_bus_volume_db(0, volume_db)

	# Apply display mode
	match settings.display_mode:
		"fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		"borderless":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		"windowed":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

	# FOV and mouse sensitivity are applied by player.gd on _ready
	print("Settings applied")

##############################################################################
# SETTINGS ACCESS
##############################################################################

func get_setting(key: String):
	"""Get a specific setting value"""
	return settings.get(key)

func set_setting(key: String, value):
	"""Set a specific setting value and save"""
	if settings.has(key):
		settings[key] = value
		save_settings()
		apply_settings()
		print("Setting '", key, "' changed to: ", value)
	else:
		push_warning("Unknown setting key: ", key)
