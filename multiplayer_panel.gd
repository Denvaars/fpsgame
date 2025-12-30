##############################################################################
# Multiplayer Panel Controller - Steam Lobby Browser
# Handles Steam lobby creation, browsing, joining, and friend invites
##############################################################################

extends Panel

# UI References
@onready var steam_button = $VBoxContainer/NetworkTypeContainer/SteamButton
@onready var enet_button = $VBoxContainer/NetworkTypeContainer/ENetButton
@onready var create_lobby_button = $VBoxContainer/CreateLobbyButton
@onready var join_local_button = $VBoxContainer/JoinLocalButton
@onready var lobby_list = $VBoxContainer/HBoxContainer/LobbyList
@onready var refresh_button = $VBoxContainer/ButtonsContainer/RefreshButton
@onready var join_button = $VBoxContainer/ButtonsContainer/JoinButton
@onready var invite_friend_button = $VBoxContainer/ButtonsContainer/InviteFriendButton
@onready var leave_lobby_button = $VBoxContainer/ButtonsContainer/LeaveLobbyButton
@onready var map_selector = $VBoxContainer/MapSelector
@onready var gamemode_selector = $VBoxContainer/GamemodeSelector
@onready var team_label = $VBoxContainer/TeamLabel
@onready var team_selector = $VBoxContainer/TeamSelector
@onready var status_label = $VBoxContainer/StatusLabel
@onready var start_game_button = $VBoxContainer/StartGameButton

# Network type selection
enum NetworkType { STEAM, ENET }
var selected_network_type: NetworkType = NetworkType.STEAM

# Lobby data
var lobby_data_list = []  # Array of lobby info dictionaries
var selected_lobby_index = -1

func _ready():
	# Wait for Steam to initialize
	if not SteamManager.is_initialized():
		status_label.text = "Waiting for Steam..."
		var _steam_result = await SteamManager.steam_initialized
		if not SteamManager.is_initialized():
			status_label.text = "ERROR: Steam not initialized!"
			_disable_all_buttons()
			return

	status_label.text = "Connected to Steam as " + SteamManager.get_username()

	# Populate map selector
	_populate_map_selector()

	# Populate gamemode selector
	_populate_gamemode_selector()

	# Populate team selector
	_populate_team_selector()

	# Connect UI signals
	steam_button.pressed.connect(_on_steam_button_pressed)
	enet_button.pressed.connect(_on_enet_button_pressed)
	create_lobby_button.pressed.connect(_on_create_lobby_pressed)
	join_local_button.pressed.connect(_on_join_local_pressed)
	refresh_button.pressed.connect(_on_refresh_pressed)
	join_button.pressed.connect(_on_join_pressed)
	invite_friend_button.pressed.connect(_on_invite_friend_pressed)
	leave_lobby_button.pressed.connect(_on_leave_lobby_pressed)
	start_game_button.pressed.connect(_on_start_game_pressed)
	map_selector.item_selected.connect(_on_map_selected)
	gamemode_selector.item_selected.connect(_on_gamemode_selected)
	team_selector.item_selected.connect(_on_team_selected)
	lobby_list.item_selected.connect(_on_lobby_selected)

	# Connect MultiplayerManager signals
	print("Connecting to MultiplayerManager signals...")
	MultiplayerManager.lobby_created.connect(_on_lobby_created)
	print("✓ Connected to lobby_created signal")
	MultiplayerManager.lobby_joined.connect(_on_lobby_joined)
	MultiplayerManager.lobby_left.connect(_on_lobby_left)
	MultiplayerManager.lobby_match_list_received.connect(_on_lobby_match_list_received)
	MultiplayerManager.lobby_creation_failed.connect(_on_lobby_creation_failed)
	MultiplayerManager.lobby_join_failed.connect(_on_lobby_join_failed)
	MultiplayerManager.lobby_join_requested.connect(_on_lobby_join_requested)
	MultiplayerManager.player_connected.connect(_on_player_connected)
	MultiplayerManager.player_disconnected.connect(_on_player_disconnected)
	MultiplayerManager.game_start_requested.connect(_on_game_start_requested)

	# Auto-refresh lobby list
	_on_refresh_pressed()

	print("✓ Multiplayer Panel initialized")

##############################################################################
# MAP SELECTION
##############################################################################

func _populate_map_selector():
	"""Populate the map dropdown with available maps"""
	map_selector.clear()

	var maps = MapManager.get_available_maps()
	var selected_id = MapManager.get_selected_map_id()
	var selected_index = 0

	for i in range(maps.size()):
		var map_id = maps[i]
		var map_name = MapManager.get_map_name(map_id)
		map_selector.add_item(map_name)
		map_selector.set_item_metadata(i, map_id)

		if map_id == selected_id:
			selected_index = i

	map_selector.select(selected_index)

func _on_map_selected(index: int):
	"""Called when user selects a map"""
	var map_id = map_selector.get_item_metadata(index)
	MapManager.set_selected_map(map_id)
	print("Map selected: ", MapManager.get_map_name(map_id))

##############################################################################
# GAMEMODE SELECTION
##############################################################################

func _populate_gamemode_selector():
	"""Populate the gamemode dropdown with available gamemodes"""
	gamemode_selector.clear()

	var gamemodes = GameManager.get_available_gamemodes()
	var current_gamemode = GameManager.get_gamemode()
	var selected_index = 0

	for i in range(gamemodes.size()):
		var gamemode = gamemodes[i]
		var gamemode_name = GameManager.get_gamemode_name(gamemode)
		gamemode_selector.add_item(gamemode_name)
		gamemode_selector.set_item_metadata(i, gamemode)

		if gamemode == current_gamemode:
			selected_index = i

	gamemode_selector.select(selected_index)

func _on_gamemode_selected(index: int):
	"""Called when user selects a gamemode"""
	var gamemode = gamemode_selector.get_item_metadata(index)
	GameManager.set_gamemode(gamemode)
	print("Gamemode selected: ", GameManager.get_gamemode_name(gamemode))

	# Show/hide team selector based on gamemode
	var is_team_based = GameManager.is_team_based()
	team_label.visible = is_team_based
	team_selector.visible = is_team_based

##############################################################################
# TEAM SELECTION
##############################################################################

func _populate_team_selector():
	"""Populate the team dropdown with available teams"""
	team_selector.clear()

	# Add Team A and Team B
	team_selector.add_item(GameManager.get_team_name(GameManager.Team.TEAM_A))
	team_selector.set_item_metadata(0, GameManager.Team.TEAM_A)

	team_selector.add_item(GameManager.get_team_name(GameManager.Team.TEAM_B))
	team_selector.set_item_metadata(1, GameManager.Team.TEAM_B)

	# Default to Team A
	team_selector.select(0)

	# Set local player's team
	var local_peer_id = multiplayer.get_unique_id()
	GameManager.set_player_team(local_peer_id, GameManager.Team.TEAM_A)

func _on_team_selected(index: int):
	"""Called when user selects a team"""
	var team = team_selector.get_item_metadata(index)
	var local_peer_id = multiplayer.get_unique_id()
	GameManager.set_player_team(local_peer_id, team)
	print("Team selected: ", GameManager.get_team_name(team))

##############################################################################
# LOBBY CREATION
##############################################################################

func _on_create_lobby_pressed():
	"""Create a new lobby/server"""
	print("\n========================================")
	print("🏠 CREATE LOBBY BUTTON PRESSED!")
	print("========================================")
	status_label.text = "Creating lobby..."

	var result = MultiplayerManager.create_lobby()
	print("Create lobby returned: ", result)

	if result:
		print("Disabling buttons...")
		create_lobby_button.disabled = true
		join_local_button.disabled = true
		refresh_button.disabled = true
		join_button.disabled = true
	else:
		print("ERROR: create_lobby returned false!")
		status_label.text = "Failed to create lobby!"

func _on_join_local_pressed():
	"""Join local ENet server at 127.0.0.1"""
	print("Joining local server...")
	status_label.text = "Joining local server..."

	MultiplayerManager.join_lobby(0, "127.0.0.1")

	# Disable buttons while joining
	create_lobby_button.disabled = true
	join_local_button.disabled = true

func _on_lobby_created(lobby_id: int):
	"""Called when lobby is successfully created"""
	status_label.text = "Lobby created! Lobby ID: " + str(lobby_id)
	print("✓ Lobby created successfully in UI")
	print("✓ Enabling host controls...")

	# Check if start_game_button exists
	if start_game_button == null:
		push_error("ERROR: start_game_button is null!")
		return

	# Enable host controls
	invite_friend_button.disabled = false
	leave_lobby_button.disabled = false
	start_game_button.disabled = false

	# Force update (sometimes needed for UI to refresh)
	start_game_button.set_deferred("disabled", false)

	print("✓ Start game button enabled: ", not start_game_button.disabled)
	print("✓ Start game button visible: ", start_game_button.visible)
	print("✓ Is server: ", MultiplayerManager.is_server())

	# Update player count
	_update_player_count()

func _on_lobby_creation_failed():
	"""Called when lobby creation fails"""
	status_label.text = "Failed to create lobby!"
	create_lobby_button.disabled = false
	refresh_button.disabled = false

##############################################################################
# LOBBY BROWSING
##############################################################################

func _on_refresh_pressed():
	"""Refresh the lobby list"""
	status_label.text = "Refreshing lobbies..."
	lobby_list.clear()
	lobby_data_list.clear()
	selected_lobby_index = -1
	join_button.disabled = true

	MultiplayerManager.refresh_lobby_list()

func _on_lobby_match_list_received(lobbies: Array):
	"""Called when lobby list is received from Steam"""
	lobby_list.clear()
	lobby_data_list = lobbies
	selected_lobby_index = -1
	join_button.disabled = true

	if lobbies.size() == 0:
		status_label.text = "No lobbies found"
		lobby_list.add_item("No lobbies available")
		return

	status_label.text = "Found " + str(lobbies.size()) + " lobbies"

	for lobby in lobbies:
		var lobby_text = "%s (%d/%d) - Host: %s" % [
			lobby.name,
			lobby.num_members,
			lobby.max_members,
			lobby.host_name
		]
		lobby_list.add_item(lobby_text)

func _on_lobby_selected(index: int):
	"""Called when user selects a lobby from the list"""
	if index < 0 or index >= lobby_data_list.size():
		selected_lobby_index = -1
		join_button.disabled = true
		return

	selected_lobby_index = index
	join_button.disabled = false

	var lobby = lobby_data_list[index]
	status_label.text = "Selected: " + lobby.name

##############################################################################
# LOBBY JOINING
##############################################################################

func _on_join_pressed():
	"""Join the selected lobby"""
	if selected_lobby_index < 0 or selected_lobby_index >= lobby_data_list.size():
		status_label.text = "Please select a lobby first"
		return

	var lobby = lobby_data_list[selected_lobby_index]
	status_label.text = "Joining " + lobby.name + "..."

	MultiplayerManager.join_lobby(lobby.id)

	# Disable buttons while joining
	create_lobby_button.disabled = true
	refresh_button.disabled = true
	join_button.disabled = true

func _on_lobby_joined(lobby_id: int):
	"""Called when successfully joined a lobby"""
	status_label.text = "Joined lobby! Lobby ID: " + str(lobby_id)
	print("Successfully joined lobby")

	# Enable client controls
	leave_lobby_button.disabled = false
	invite_friend_button.disabled = false

	# Only disable start game button if you're NOT the host
	if MultiplayerManager.is_server():
		print("You're the host - keeping start game button enabled")
		start_game_button.disabled = false
	else:
		print("You're a client - disabling start game button")
		start_game_button.disabled = true

	# Update player count
	_update_player_count()

func _on_lobby_join_failed():
	"""Called when joining a lobby fails"""
	status_label.text = "Failed to join lobby!"
	create_lobby_button.disabled = false
	refresh_button.disabled = false
	join_button.disabled = false

func _on_lobby_join_requested(lobby_id: int):
	"""Called when user accepts Steam invite"""
	status_label.text = "Joining lobby via invite..."
	# The join is handled automatically by MultiplayerManager

##############################################################################
# LOBBY MANAGEMENT
##############################################################################

func _on_leave_lobby_pressed():
	"""Leave the current lobby"""
	MultiplayerManager.leave_lobby()

func _on_lobby_left():
	"""Called when left the lobby"""
	status_label.text = "Left lobby"

	# Reset UI
	create_lobby_button.disabled = false
	join_local_button.disabled = false
	refresh_button.disabled = false
	join_button.disabled = false
	invite_friend_button.disabled = true
	leave_lobby_button.disabled = true
	start_game_button.disabled = true

	# Refresh lobby list (only for Steam)
	if selected_network_type == NetworkType.STEAM:
		_on_refresh_pressed()

##############################################################################
# FRIEND INVITES
##############################################################################

func _on_invite_friend_pressed():
	"""Open Steam overlay to invite friends"""
	print("Invite friend button pressed")

	if not MultiplayerManager.is_in_lobby():
		status_label.text = "Not in a lobby!"
		print("ERROR: Not in a lobby")
		return

	var lobby_id = MultiplayerManager.get_lobby_id()
	print("Opening Steam overlay for lobby: ", lobby_id)

	# Open Steam overlay friend invite dialog (no check, just try to open it)
	Steam.activateGameOverlayInviteDialog(lobby_id)

	status_label.text = "Opening Steam overlay..."
	print("Steam overlay invite dialog activated")

##############################################################################
# GAME START
##############################################################################

func _on_start_game_pressed():
	"""Start the game (load level) - only host can do this"""
	print("\n========================================")
	print("🎮 START GAME BUTTON PRESSED!")
	print("========================================")
	print("Is server: ", MultiplayerManager.is_server())
	print("Is hosting: ", MultiplayerManager.is_hosting)
	print("Player count: ", MultiplayerManager.get_player_count())
	print("Is in lobby: ", MultiplayerManager.is_in_lobby())
	print("Lobby ID: ", MultiplayerManager.get_lobby_id())

	# Check if this player is the host (for Steam lobbies, check is_hosting instead of is_server)
	if not MultiplayerManager.is_hosting:
		status_label.text = "Only the host can start the game!"
		print("ERROR: Not the host - is_hosting = ", MultiplayerManager.is_hosting)
		return

	status_label.text = "Starting game..."
	print("Loading level via Steam lobby data...")

	# Get selected map and start game (will notify all clients via Steam lobby data)
	var map_path = MapManager.get_selected_map_path()
	MultiplayerManager.start_game(map_path)

func _on_game_start_requested(map_path: String):
	"""Called when game start is requested (on all clients including host)"""
	print("Game start requested! Loading map: ", map_path)
	get_tree().change_scene_to_file(map_path)

##############################################################################
# PLAYER TRACKING
##############################################################################

func _on_player_connected(peer_id, player_info):
	"""Called when a player connects"""
	print("Player connected: ", player_info.name)
	_update_player_count()

func _on_player_disconnected(peer_id):
	"""Called when a player disconnects"""
	print("Player disconnected: ", peer_id)
	_update_player_count()

func _update_player_count():
	"""Update the status label with current player count"""
	var player_count = MultiplayerManager.get_player_count()
	var current_status = status_label.text

	# Don't override important status messages
	if not current_status.contains("ERROR") and not current_status.contains("Failed"):
		if MultiplayerManager.is_in_lobby():
			var role = "Host" if MultiplayerManager.is_server() else "Client"
			status_label.text = "In lobby (%s) - Players: %d/%d" % [role, player_count, MultiplayerManager.MAX_PLAYERS]

##############################################################################
# NETWORK TYPE SELECTION
##############################################################################

func _on_steam_button_pressed():
	"""Switch to Steam networking"""
	selected_network_type = NetworkType.STEAM
	MultiplayerManager.set_network_type(MultiplayerManager.NetworkType.STEAM)
	print("Network type set to: STEAM")
	status_label.text = "Network: Steam - Ready to create or browse lobbies"

	# Show Steam-specific features
	invite_friend_button.visible = true
	lobby_list.visible = true
	refresh_button.visible = true
	join_button.visible = true
	join_local_button.visible = false

func _on_enet_button_pressed():
	"""Switch to ENet networking"""
	selected_network_type = NetworkType.ENET
	MultiplayerManager.set_network_type(MultiplayerManager.NetworkType.ENET)
	print("Network type set to: ENet")
	status_label.text = "Network: ENet - Create server or join localhost"

	# Hide Steam-specific features
	invite_friend_button.visible = false
	lobby_list.visible = false
	refresh_button.visible = false
	join_button.visible = false
	join_local_button.visible = true

##############################################################################
# UTILITY
##############################################################################

func _disable_all_buttons():
	"""Disable all buttons (used when Steam fails to initialize)"""
	create_lobby_button.disabled = true
	refresh_button.disabled = true
	join_button.disabled = true
	invite_friend_button.disabled = true
	leave_lobby_button.disabled = true
	start_game_button.disabled = true
