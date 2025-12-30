##############################################################################
# Steam Manager
# Handles Steam initialization and provides Steam API access
##############################################################################

extends Node

# Steam initialization
var is_steam_initialized: bool = false
var steam_id: int = 0
var steam_username: String = ""

# Signals
signal steam_initialized(success)

func _ready():
	_initialize_steam()

func _initialize_steam():
	"""Initialize Steam API"""
	# Check if Steam is available
	if not Steam.isSteamRunning():
		push_error("Steam is not running!")
		print("ERROR: Steam client must be running")
		steam_initialized.emit(false)
		return

	# Initialize Steam with App ID 480 (SpaceWar - test app)
	# Replace with your real App ID when you have one
	var init_result = Steam.steamInit()

	if not init_result:
		push_error("Failed to initialize Steam.")
		print("Steam initialization failed")
		steam_initialized.emit(false)
		return

	is_steam_initialized = true

	# Get Steam user info
	steam_id = Steam.getSteamID()
	steam_username = Steam.getPersonaName()

	print("✓ Steam initialized successfully!")
	print("✓ Steam ID: ", steam_id)
	print("✓ Username: ", steam_username)

	steam_initialized.emit(true)

func _process(_delta):
	"""Run Steam callbacks every frame"""
	if is_steam_initialized:
		Steam.run_callbacks()

func get_steam_id() -> int:
	"""Get current user's Steam ID"""
	return steam_id

func get_username() -> String:
	"""Get current user's Steam username"""
	return steam_username

func is_initialized() -> bool:
	"""Check if Steam is initialized"""
	return is_steam_initialized
