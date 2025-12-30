##############################################################################
# Multiplayer Manager - Hybrid Networking (Steam + ENet)
# Handles lobby creation, browsing, joining with both Steam and ENet
##############################################################################

extends Node

# Network configuration
const MAX_PLAYERS = 8
const DEFAULT_PORT = 7777
const LOBBY_SEARCH_DISTANCE = Steam.LOBBY_DISTANCE_FILTER_WORLDWIDE

# Network type selection
enum NetworkType { STEAM, ENET }
var current_network_type: NetworkType = NetworkType.STEAM

# Current lobby
var current_lobby_id: int = 0
var is_hosting: bool = false
var running_server: bool = false  # NEW: True if this instance is running server logic
var running_client: bool = false  # NEW: True if this instance has a client player

# Server authority - The server (peer ID 1) has ultimate authority
# Host runs both server AND client, but they're treated separately
const SERVER_PEER_ID = 1

# Track connected players
var players = {}  # Dictionary of peer_id -> player_info
var lobby_members = []  # Array of Steam IDs in current lobby

# Signals for network events
signal player_connected(peer_id, player_info)
signal player_disconnected(peer_id)
signal lobby_created(lobby_id)
signal lobby_join_requested(lobby_id)
signal lobby_joined(lobby_id)
signal lobby_creation_failed
signal lobby_join_failed
signal lobby_left
signal lobby_match_list_received(lobbies)
signal connected_to_server
signal connection_failed
signal disconnected_from_server

##############################################################################
# INITIALIZATION
##############################################################################

func _ready():
	# Initialize based on network type
	if current_network_type == NetworkType.STEAM:
		# Wait for Steam to be initialized
		if not SteamManager.is_initialized():
			var _steam_result = await SteamManager.steam_initialized
			if not SteamManager.is_initialized():
				push_error("Steam not initialized - falling back to ENet!")
				current_network_type = NetworkType.ENET
				print("✓ Multiplayer Manager initialized with ENet (Steam fallback)")
				return

		_connect_steam_signals()
		print("✓ Multiplayer Manager initialized with Steam")
	else:
		print("✓ Multiplayer Manager initialized with ENet")

func set_network_type(network_type: NetworkType):
	"""Switch between Steam and ENet networking"""
	if is_in_lobby():
		push_error("Cannot change network type while in a lobby!")
		return

	current_network_type = network_type

	# Reconnect appropriate signals when switching network types
	if network_type == NetworkType.STEAM:
		_connect_steam_signals()

	print("Network type changed to: ", "Steam" if network_type == NetworkType.STEAM else "ENet")

func _connect_steam_signals():
	"""Connect to Steam lobby and networking callbacks"""
	# Disconnect first to prevent duplicates
	if Steam.lobby_created.is_connected(_on_lobby_created):
		Steam.lobby_created.disconnect(_on_lobby_created)
	if Steam.lobby_match_list.is_connected(_on_lobby_match_list):
		Steam.lobby_match_list.disconnect(_on_lobby_match_list)
	if Steam.lobby_joined.is_connected(_on_lobby_joined):
		Steam.lobby_joined.disconnect(_on_lobby_joined)
	if Steam.lobby_chat_update.is_connected(_on_lobby_chat_update):
		Steam.lobby_chat_update.disconnect(_on_lobby_chat_update)
	if Steam.lobby_invite.is_connected(_on_lobby_invite):
		Steam.lobby_invite.disconnect(_on_lobby_invite)
	if Steam.p2p_session_request.is_connected(_on_p2p_session_request):
		Steam.p2p_session_request.disconnect(_on_p2p_session_request)
	if Steam.p2p_session_connect_fail.is_connected(_on_p2p_session_connect_fail):
		Steam.p2p_session_connect_fail.disconnect(_on_p2p_session_connect_fail)

	# Lobby callbacks
	Steam.lobby_created.connect(_on_lobby_created)
	Steam.lobby_match_list.connect(_on_lobby_match_list)
	Steam.lobby_joined.connect(_on_lobby_joined)
	Steam.lobby_chat_update.connect(_on_lobby_chat_update)
	Steam.lobby_invite.connect(_on_lobby_invite)

	# P2P networking callbacks
	Steam.p2p_session_request.connect(_on_p2p_session_request)
	Steam.p2p_session_connect_fail.connect(_on_p2p_session_connect_fail)

	print("✓ Steam networking callbacks connected")

func _connect_enet_signals():
	"""Connect to ENet multiplayer peer signals"""
	# Only connect if not already connected
	if not multiplayer.peer_connected.is_connected(_on_enet_peer_connected):
		multiplayer.peer_connected.connect(_on_enet_peer_connected)
	if not multiplayer.peer_disconnected.is_connected(_on_enet_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_enet_peer_disconnected)

	print("✓ ENet networking callbacks connected")

func _on_enet_peer_connected(peer_id: int):
	"""Called when a peer connects to the ENet session"""
	print("ENet peer connected: ", peer_id)
	_register_player(peer_id)

func _on_enet_peer_disconnected(peer_id: int):
	"""Called when a peer disconnects from the ENet session"""
	print("ENet peer disconnected: ", peer_id)
	if players.has(peer_id):
		players.erase(peer_id)
		player_disconnected.emit(peer_id)

##############################################################################
# LOBBY CREATION (HOSTING)
##############################################################################

func create_lobby(lobby_name: String = ""):
	"""Create a new lobby/server (works with both Steam and ENet)"""
	if current_network_type == NetworkType.STEAM:
		return _create_steam_lobby(lobby_name)
	else:
		return _create_enet_server()

func _create_steam_lobby(lobby_name: String = ""):
	"""Create a new Steam lobby (host a game)"""
	print("[STEAM LOBBY] Creating Steam lobby...")

	# Check if Steam is initialized
	if not SteamManager.is_initialized():
		push_error("[STEAM LOBBY] ERROR: Steam is not initialized!")
		lobby_creation_failed.emit()
		return false

	if current_lobby_id != 0:
		push_error("[STEAM LOBBY] ERROR: Already in a lobby! Leave first. Current lobby ID: " + str(current_lobby_id))
		lobby_creation_failed.emit()
		return false

	# Set default lobby name if not provided
	if lobby_name.is_empty():
		lobby_name = SteamManager.get_username() + "'s Game"

	print("[STEAM LOBBY] Calling Steam.createLobby with type PUBLIC, max players: ", MAX_PLAYERS)
	print("[STEAM LOBBY] Lobby name will be: ", lobby_name)

	# Create lobby
	# LOBBY_TYPE_PUBLIC = anyone can find and join
	# LOBBY_TYPE_FRIENDS_ONLY = only friends can join
	# LOBBY_TYPE_PRIVATE = only invites work
	Steam.createLobby(Steam.LOBBY_TYPE_PUBLIC, MAX_PLAYERS)

	print("[STEAM LOBBY] Steam.createLobby called, waiting for callback...")
	is_hosting = true
	return true

func _create_enet_server():
	"""Create an ENet server"""
	print("Creating ENet server on port ", DEFAULT_PORT, "...")

	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(DEFAULT_PORT, MAX_PLAYERS)

	if error != OK:
		push_error("Failed to create ENet server: " + str(error))
		lobby_creation_failed.emit()
		return false

	multiplayer.multiplayer_peer = peer
	is_hosting = true
	running_server = true  # NEW: Host runs the server
	running_client = true  # NEW: Host also plays as a client

	# Connect to ENet multiplayer signals
	_connect_enet_signals()

	print("✓ ENet server created successfully!")
	print("✓ Listening on port: ", DEFAULT_PORT)
	print("✓ Host is running as both SERVER and CLIENT")

	# Register self as player (the host's client)
	var my_id = multiplayer.get_unique_id()
	_register_player(my_id)

	# Emit lobby created signal (even though it's not technically a lobby for ENet)
	current_lobby_id = 1  # Fake lobby ID for ENet
	lobby_created.emit(current_lobby_id)

	return true

func _on_lobby_created(result: int, lobby_id: int):
	"""Called when lobby creation completes"""
	print("[STEAM LOBBY] _on_lobby_created callback triggered!")
	print("[STEAM LOBBY] Result: ", result, " (1 = OK)")
	print("[STEAM LOBBY] Lobby ID: ", lobby_id)

	if result != 1:  # 1 = k_EResultOK
		push_error("[STEAM LOBBY] Failed to create lobby. Result code: " + str(result))
		lobby_creation_failed.emit()
		is_hosting = false
		return

	print("[STEAM LOBBY] ✓ Lobby created successfully!")
	current_lobby_id = lobby_id
	running_server = true  # NEW: Host runs the server (on Steam's infrastructure)
	running_client = true  # NEW: Host also plays as a client

	print("[STEAM LOBBY] Set running_server = ", running_server)
	print("[STEAM LOBBY] Set running_client = ", running_client)

	# Set lobby data (metadata for lobby browser)
	Steam.setLobbyData(lobby_id, "name", SteamManager.get_username() + "'s Game")
	Steam.setLobbyData(lobby_id, "mode", "FFA")  # You can customize this
	Steam.setLobbyData(lobby_id, "version", "1.0")  # Game version for compatibility
	Steam.setLobbyData(lobby_id, "game_id", "fpstest_godot")  # Unique identifier for your game

	# Mark as joinable
	Steam.setLobbyJoinable(lobby_id, true)

	print("✓ Lobby created successfully!")
	print("✓ Lobby ID: ", lobby_id)
	print("✓ Host Steam ID: ", SteamManager.get_steam_id())
	print("✓ Host is running as both SERVER and CLIENT")

	# Connect to lobby data update signal to detect game start
	if not Steam.lobby_data_update.is_connected(_on_lobby_data_update):
		Steam.lobby_data_update.connect(_on_lobby_data_update)

	# Register host as player
	_register_player(SteamManager.get_steam_id())

	lobby_created.emit(lobby_id)

##############################################################################
# LOBBY BROWSING
##############################################################################

func refresh_lobby_list():
	"""Request list of available lobbies"""
	print("Requesting lobby list...")

	# Add filters for lobby search
	Steam.addRequestLobbyListDistanceFilter(LOBBY_SEARCH_DISTANCE)
	Steam.addRequestLobbyListResultCountFilter(50)  # Max 50 lobbies

	# IMPORTANT: Filter to only show lobbies from OUR game (not other SpaceWar test lobbies)
	Steam.addRequestLobbyListStringFilter("game_id", "fpstest_godot", Steam.LOBBY_COMPARISON_EQUAL)

	# Optional: Filter by game version to avoid incompatible lobbies
	# Steam.addRequestLobbyListStringFilter("version", "1.0", Steam.LOBBY_COMPARISON_EQUAL)

	# Request the lobby list
	Steam.requestLobbyList()

func _on_lobby_match_list(lobbies: Array):
	"""Called when lobby list is received"""
	print("Received ", lobbies.size(), " lobbies")

	var lobby_data = []

	for lobby_id in lobbies:
		var data = {
			"id": lobby_id,
			"name": Steam.getLobbyData(lobby_id, "name"),
			"mode": Steam.getLobbyData(lobby_id, "mode"),
			"num_members": Steam.getNumLobbyMembers(lobby_id),
			"max_members": MAX_PLAYERS,
			"host_name": _get_lobby_host_name(lobby_id)
		}
		lobby_data.append(data)
		print("  → ", data.name, " (", data.num_members, "/", data.max_members, ") - Host: ", data.host_name)

	lobby_match_list_received.emit(lobby_data)

func _get_lobby_host_name(lobby_id: int) -> String:
	"""Get the name of the lobby host"""
	var owner_id = Steam.getLobbyOwner(lobby_id)
	return Steam.getFriendPersonaName(owner_id)

##############################################################################
# JOINING LOBBIES
##############################################################################

func join_lobby(lobby_id: int, ip: String = "127.0.0.1"):
	"""Join a specific lobby/server (works with both Steam and ENet)"""
	if current_network_type == NetworkType.STEAM:
		return _join_steam_lobby(lobby_id)
	else:
		return await _join_enet_server(ip)

func _join_steam_lobby(lobby_id: int):
	"""Join a specific Steam lobby"""
	print("Attempting to join Steam lobby ", lobby_id, "...")

	if current_lobby_id != 0:
		push_error("Already in a lobby! Leave first.")
		return false

	Steam.joinLobby(lobby_id)
	return true

func _join_enet_server(ip: String = "127.0.0.1"):
	"""Join an ENet server"""
	print("Attempting to join ENet server at ", ip, ":", DEFAULT_PORT, "...")

	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(ip, DEFAULT_PORT)

	if error != OK:
		push_error("Failed to connect to ENet server: " + str(error))
		lobby_join_failed.emit()
		return false

	multiplayer.multiplayer_peer = peer
	running_server = false  # NEW: Clients don't run server logic
	running_client = true   # NEW: This is a client player

	# Connect to ENet multiplayer signals
	_connect_enet_signals()

	print("✓ Connecting to ENet server...")

	# Wait for connection
	await get_tree().create_timer(0.5).timeout

	# Register self as player
	var my_id = multiplayer.get_unique_id()
	_register_player(my_id)

	# Emit lobby joined signal
	current_lobby_id = 1  # Fake lobby ID for ENet
	lobby_joined.emit(current_lobby_id)
	connected_to_server.emit()

	print("✓ Connected as CLIENT only (server authority)")

	return true

func _on_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int):
	"""Called when joining a lobby completes"""
	if response != 1:  # 1 = k_EChatRoomEnterResponseSuccess
		push_error("Failed to join lobby. Response: " + str(response))
		lobby_join_failed.emit()
		return

	current_lobby_id = lobby_id
	running_server = false  # NEW: Clients don't run server logic (Steam runs it)
	running_client = true   # NEW: This is a client player

	print("✓ Successfully joined lobby!")
	print("✓ Lobby ID: ", lobby_id)

	# Get lobby members
	var num_members = Steam.getNumLobbyMembers(lobby_id)
	print("✓ Players in lobby: ", num_members)

	lobby_members.clear()
	for i in range(num_members):
		var member_id = Steam.getLobbyMemberByIndex(lobby_id, i)
		lobby_members.append(member_id)
		var member_name = Steam.getFriendPersonaName(member_id)
		print("  → ", member_name, " (", member_id, ")")

		# Register existing players
		if member_id != SteamManager.get_steam_id():
			_register_player(member_id)

	# Register self
	_register_player(SteamManager.get_steam_id())

	# Connect to lobby data update signal to detect game start
	if not Steam.lobby_data_update.is_connected(_on_lobby_data_update):
		Steam.lobby_data_update.connect(_on_lobby_data_update)

	# Start polling for game start (backup method in case callback doesn't fire)
	print("✓ Starting game start polling for client...")
	_start_game_start_polling()

	# Connect to host via P2P
	var host_id = Steam.getLobbyOwner(lobby_id)
	if host_id != SteamManager.get_steam_id():
		_connect_to_peer(host_id)

	print("✓ Connected as CLIENT only (server authority)")

	lobby_joined.emit(lobby_id)
	connected_to_server.emit()

##############################################################################
# LOBBY MANAGEMENT
##############################################################################

func leave_lobby():
	"""Leave the current lobby/server"""
	if current_lobby_id == 0:
		return

	print("Leaving lobby...")

	if current_network_type == NetworkType.STEAM:
		# Close all P2P sessions
		for member_id in lobby_members:
			if member_id != SteamManager.get_steam_id():
				Steam.closeP2PSessionWithUser(member_id)

		Steam.leaveLobby(current_lobby_id)
	else:
		# Close ENet connection
		if multiplayer.multiplayer_peer:
			multiplayer.multiplayer_peer.close()
			multiplayer.multiplayer_peer = null

	current_lobby_id = 0
	is_hosting = false
	lobby_members.clear()
	players.clear()
	game_has_started = false

	# Stop polling if active
	_stop_game_start_polling()

	print("✓ Left lobby")
	lobby_left.emit()
	disconnected_from_server.emit()

func _on_lobby_chat_update(lobby_id: int, changed_id: int, making_change_id: int, chat_state: int):
	"""Called when someone joins or leaves the lobby"""
	# chat_state values:
	# 0x0001 = Entered
	# 0x0002 = Left
	# 0x0004 = Disconnected
	# 0x0008 = Kicked
	# 0x0010 = Banned

	var player_name = Steam.getFriendPersonaName(changed_id)

	if chat_state == 0x0001:  # Player joined
		print("Player joined lobby: ", player_name, " (", changed_id, ")")

		if changed_id not in lobby_members:
			lobby_members.append(changed_id)

		# Host accepts P2P connection from new player
		if is_hosting:
			_accept_p2p_session(changed_id)

		# Register the new player
		if changed_id != SteamManager.get_steam_id():
			_register_player(changed_id)

	elif (chat_state & 0x0002) != 0 or (chat_state & 0x0004) != 0:  # Player left or disconnected
		print("Player left lobby: ", player_name, " (", changed_id, ")")

		if changed_id in lobby_members:
			lobby_members.erase(changed_id)

		# Close P2P session
		Steam.closeP2PSessionWithUser(changed_id)

		# Unregister player
		if players.has(changed_id):
			players.erase(changed_id)
			player_disconnected.emit(changed_id)

func _on_lobby_invite(inviter_id: int, lobby_id: int, game_id: int):
	"""Called when receiving a lobby invite from a friend"""
	var inviter_name = Steam.getFriendPersonaName(inviter_id)
	print("Received lobby invite from ", inviter_name)
	print("Lobby ID: ", lobby_id)

	# Leave current lobby if in one
	if current_lobby_id != 0:
		leave_lobby()

	# Emit our signal and auto-join
	lobby_join_requested.emit(lobby_id)
	join_lobby(lobby_id)

##############################################################################
# STEAM P2P NETWORKING
##############################################################################

func _connect_to_peer(peer_id: int):
	"""Initiate P2P connection to another player"""
	print("Initiating P2P connection to ", peer_id)

	# Send a dummy packet to establish connection
	# Steam will call p2p_session_request on the remote peer
	var data = PackedByteArray([0])
	Steam.sendP2PPacket(peer_id, data, Steam.P2P_SEND_RELIABLE, 0)

func _accept_p2p_session(peer_id: int):
	"""Accept incoming P2P session request"""
	print("Accepting P2P session from ", peer_id)
	Steam.acceptP2PSessionWithUser(peer_id)

func _on_p2p_session_request(remote_id: int):
	"""Called when another player wants to connect via P2P"""
	var requester_name = Steam.getFriendPersonaName(remote_id)
	print("P2P session request from ", requester_name, " (", remote_id, ")")

	# Accept if they're in our lobby
	if remote_id in lobby_members:
		_accept_p2p_session(remote_id)
	else:
		print("Rejected P2P session - not in our lobby")

func _on_p2p_session_connect_fail(steam_id: int, session_error: int):
	"""Called when P2P connection fails"""
	push_error("P2P connection failed with " + str(steam_id) + ". Error: " + str(session_error))
	connection_failed.emit()

##############################################################################
# PLAYER MANAGEMENT
##############################################################################

func _register_player(player_id: int):
	"""Register a new player (works with both Steam ID and ENet peer ID)"""
	var player_name: String

	if current_network_type == NetworkType.STEAM:
		player_name = Steam.getFriendPersonaName(player_id)
	else:
		# For ENet, use peer ID as name (or could be customized later)
		player_name = "Player " + str(player_id)

	var player_info = {
		"id": player_id,
		"name": player_name
	}

	players[player_id] = player_info
	player_connected.emit(player_id, player_info)

	print("Registered player: ", player_name, " (", player_id, ")")

func is_server() -> bool:
	"""Check if this instance is running server logic (has authority)"""
	print("[DEBUG] is_server() called - running_server = ", running_server)
	return running_server

func is_host() -> bool:
	"""Check if this instance is hosting the lobby"""
	return is_hosting

func has_server_authority() -> bool:
	"""Check if we can execute server-authoritative actions"""
	return running_server

func get_player_count() -> int:
	"""Get number of connected players"""
	return players.size()

func get_my_id() -> int:
	"""Get this peer's ID (Steam ID or ENet peer ID)"""
	if current_network_type == NetworkType.STEAM:
		return SteamManager.get_steam_id()
	else:
		return multiplayer.get_unique_id()

func get_lobby_id() -> int:
	"""Get current lobby ID"""
	return current_lobby_id

func is_in_lobby() -> bool:
	"""Check if currently in a lobby"""
	return current_lobby_id != 0

##############################################################################
# PLAYER SPAWNING
##############################################################################

# This will be set by the level when it loads
var player_scene: PackedScene = null
var spawn_container: Node = null

func set_player_scene(scene: PackedScene):
	"""Set the player scene to use for spawning"""
	player_scene = scene

func set_spawn_container(container: Node):
	"""Set the node where players will be spawned as children"""
	spawn_container = container

func spawn_player(peer_id: int, spawn_position: Vector3 = Vector3.ZERO):
	"""Spawn a player for the given peer ID"""
	if not player_scene or not spawn_container:
		push_error("Player scene or spawn container not set!")
		return

	var player = player_scene.instantiate()
	player.name = str(peer_id)  # Name the player node with their Steam ID
	player.position = spawn_position

	# Set network authority - each player controls their own character
	player.set_multiplayer_authority(peer_id)

	spawn_container.add_child(player)

	print("Spawned player for peer ", peer_id, " at ", spawn_position)

func despawn_player(peer_id: int):
	"""Remove a player when they disconnect"""
	if not spawn_container:
		return

	var player_node = spawn_container.get_node_or_null(str(peer_id))
	if player_node:
		player_node.queue_free()
		print("Despawned player ", peer_id)

##############################################################################
# GAME START
##############################################################################

signal game_start_requested(map_path)

# Polling system for game start detection
var game_start_poll_timer: Timer = null
var game_has_started: bool = false

func _start_game_start_polling():
	"""Start polling lobby data for game start (backup for unreliable callback)"""
	if game_start_poll_timer:
		return  # Already polling

	game_start_poll_timer = Timer.new()
	game_start_poll_timer.wait_time = 0.5  # Check every 0.5 seconds
	game_start_poll_timer.timeout.connect(_check_game_start)
	add_child(game_start_poll_timer)
	game_start_poll_timer.start()
	print("[POLLING] Started game start polling")

func _stop_game_start_polling():
	"""Stop polling for game start"""
	if game_start_poll_timer:
		game_start_poll_timer.stop()
		game_start_poll_timer.queue_free()
		game_start_poll_timer = null
		print("[POLLING] Stopped game start polling")

func _check_game_start():
	"""Periodically check if game has started (for clients)"""
	if game_has_started:
		return  # Already started

	if current_lobby_id == 0 or is_hosting:
		return  # Not in lobby or we're the host

	# Check lobby data
	var game_started = Steam.getLobbyData(current_lobby_id, "game_started")
	if game_started == "true":
		var map_path = Steam.getLobbyData(current_lobby_id, "map_path")
		print("[POLLING] ✓ GAME START DETECTED via polling! Map: ", map_path)
		game_has_started = true
		_stop_game_start_polling()
		game_start_requested.emit(map_path)

func start_game(map_path: String):
	"""Host starts the game by setting lobby data or using RPC"""
	print("=== START GAME CALLED ===")
	print("Is hosting: ", is_hosting)
	print("Current lobby ID: ", current_lobby_id)
	print("Map path: ", map_path)

	if not is_hosting or current_lobby_id == 0:
		push_error("Only the host can start the game!")
		return

	if current_network_type == NetworkType.STEAM:
		print("[GAME START] Setting Steam lobby data...")
		var set_result_1 = Steam.setLobbyData(current_lobby_id, "game_started", "true")
		var set_result_2 = Steam.setLobbyData(current_lobby_id, "map_path", map_path)
		print("[GAME START] Lobby data set - game_started: ", set_result_1, ", map_path: ", set_result_2)

		# Verify the data was set
		var verify_started = Steam.getLobbyData(current_lobby_id, "game_started")
		var verify_map = Steam.getLobbyData(current_lobby_id, "map_path")
		print("[GAME START] Verified lobby data - game_started: '", verify_started, "', map_path: '", verify_map, "'")
	else:
		# For ENet, use RPC to notify all clients
		print("Using RPC to start game for all clients...")
		_rpc_start_game.rpc(map_path)

	# Immediately trigger game start for host
	print("[GAME START] Host triggering game start locally...")
	game_start_requested.emit(map_path)

@rpc("authority", "call_local", "reliable")
func _rpc_start_game(map_path: String):
	"""RPC called on all clients (including host) to start the game"""
	print("RPC: Received game start request for map: ", map_path)
	if not is_hosting:  # Only clients emit, host already emitted above
		game_start_requested.emit(map_path)

func _on_lobby_data_update(success: int, lobby_id: int, member_id: int, key: int):
	"""Called when lobby data is updated"""
	print("\n=== LOBBY DATA UPDATE CALLBACK ===")
	print("[LOBBY DATA] Success: ", success)
	print("[LOBBY DATA] Lobby ID: ", lobby_id, " (current: ", current_lobby_id, ")")
	print("[LOBBY DATA] Member ID: ", member_id)
	print("[LOBBY DATA] Key: ", key)
	print("[LOBBY DATA] Is hosting: ", is_hosting)

	if lobby_id != current_lobby_id:
		print("[LOBBY DATA] Not our lobby, ignoring")
		return

	# Check if game has started
	var game_started = Steam.getLobbyData(lobby_id, "game_started")
	var map_path = Steam.getLobbyData(lobby_id, "map_path")
	print("[LOBBY DATA] game_started = '", game_started, "'")
	print("[LOBBY DATA] map_path = '", map_path, "'")

	if game_started == "true":
		print("[LOBBY DATA] ✓ GAME START DETECTED! Emitting game_start_requested signal...")
		game_start_requested.emit(map_path)
	else:
		print("[LOBBY DATA] Game not started yet")

##############################################################################
# SERVER AUTHORITY - VALIDATED SPAWNING
##############################################################################

# Clients request to spawn objects, server validates and spawns for everyone

func request_spawn_grenade(grenade_scene_path: String, position: Vector3, velocity: Vector3, thrower_id: int):
	"""Client requests to spawn a grenade - server validates and spawns"""
	if running_server:
		# We ARE the server, spawn immediately
		_server_spawn_grenade(grenade_scene_path, position, velocity, thrower_id)
	else:
		# We're a client, ask server for permission
		_rpc_request_spawn_grenade.rpc_id(SERVER_PEER_ID, grenade_scene_path, position, velocity, thrower_id)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_spawn_grenade(grenade_scene_path: String, position: Vector3, velocity: Vector3, thrower_id: int):
	"""RPC: Client requests to spawn grenade"""
	if not running_server:
		push_error("Only server can validate grenade spawns!")
		return

	# Server validates the request (could add cooldown checks, etc.)
	var sender_id = multiplayer.get_remote_sender_id()
	if sender_id != thrower_id:
		push_error("Player ", sender_id, " trying to spawn grenade as player ", thrower_id, "!")
		return

	# Spawn the grenade on server and all clients
	_server_spawn_grenade(grenade_scene_path, position, velocity, thrower_id)

func _server_spawn_grenade(grenade_scene_path: String, position: Vector3, velocity: Vector3, thrower_id: int):
	"""Server spawns grenade for everyone"""
	if not running_server:
		push_error("Only server can spawn grenades!")
		return

	# Tell all clients to spawn the grenade
	_rpc_spawn_grenade.rpc(grenade_scene_path, position, velocity, thrower_id)

@rpc("authority", "call_local", "reliable")
func _rpc_spawn_grenade(grenade_scene_path: String, position: Vector3, velocity: Vector3, thrower_id: int):
	"""RPC: Server tells everyone to spawn a grenade"""
	var grenade_scene = load(grenade_scene_path)
	if not grenade_scene:
		push_error("Failed to load grenade scene: ", grenade_scene_path)
		return

	var grenade = grenade_scene.instantiate()
	grenade.global_position = position
	grenade.linear_velocity = velocity

	if grenade.has_method("set_thrower"):
		grenade.set_thrower(thrower_id)

	# Add to the level (assumes get_tree().current_scene is the level)
	get_tree().current_scene.add_child(grenade)

	print("[SERVER AUTH] Spawned grenade for player ", thrower_id)

# Similar pattern for weapon pickups
func request_spawn_weapon_pickup(weapon_id: String, position: Vector3, rotation: Vector3, velocity: Vector3, ammo: int, attachments: Dictionary = {}, cosmetics: Dictionary = {}):
	"""Client requests to spawn a weapon pickup - server validates and spawns"""
	if running_server:
		_server_spawn_weapon_pickup(weapon_id, position, rotation, velocity, ammo, attachments, cosmetics)
	else:
		_rpc_request_spawn_weapon_pickup.rpc_id(SERVER_PEER_ID, weapon_id, position, rotation, velocity, ammo, attachments, cosmetics)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_spawn_weapon_pickup(weapon_id: String, position: Vector3, rotation: Vector3, velocity: Vector3, ammo: int, attachments: Dictionary, cosmetics: Dictionary):
	"""RPC: Client requests to spawn weapon pickup"""
	if not running_server:
		push_error("Only server can validate weapon pickups!")
		return

	# Server validates (could check if player actually has this weapon, etc.)
	_server_spawn_weapon_pickup(weapon_id, position, rotation, velocity, ammo, attachments, cosmetics)

func _server_spawn_weapon_pickup(weapon_id: String, position: Vector3, rotation: Vector3, velocity: Vector3, ammo: int, attachments: Dictionary, cosmetics: Dictionary):
	"""Server spawns weapon pickup for everyone"""
	if not running_server:
		push_error("Only server can spawn weapon pickups!")
		return

	# Generate unique network ID on server FIRST (before RPC)
	var network_id = _generate_pickup_id()
	print("[SERVER AUTH] Spawning weapon pickup: ", weapon_id, " with network ID: ", network_id)

	# Tell all clients to spawn the pickup with the network ID
	_rpc_spawn_weapon_pickup.rpc(weapon_id, position, rotation, velocity, ammo, attachments, cosmetics, network_id)

@rpc("authority", "call_local", "reliable")
func _rpc_spawn_weapon_pickup(weapon_id: String, position: Vector3, rotation: Vector3, velocity: Vector3, ammo: int, attachments: Dictionary, cosmetics: Dictionary, network_id: int):
	"""RPC: Server tells everyone to spawn a weapon pickup"""
	var pickup_scene = load("res://weapon_pickup.tscn")
	if not pickup_scene:
		push_error("Failed to load weapon_pickup.tscn")
		return

	var pickup = pickup_scene.instantiate()

	# Add to the level first (so get_tree() works in set_weapon_data)
	get_tree().current_scene.add_child(pickup)

	# Set position AFTER adding to tree (RigidBody3D needs to be in tree first)
	pickup.global_position = position
	pickup.global_rotation = rotation

	# Apply throw velocity (RigidBody3D)
	if pickup is RigidBody3D:
		pickup.linear_velocity = velocity

	# Set weapon data on the pickup (with attachments and cosmetics)
	if pickup.has_method("set_weapon_data"):
		pickup.set_weapon_data(weapon_id, ammo, attachments, cosmetics)

	# Set the network ID (synced from server)
	if pickup.has_method("set_network_id"):
		pickup.set_network_id(network_id)
		weapon_pickups[network_id] = pickup
		print("[WEAPON PICKUP] Spawned with network ID: ", network_id, " at position: ", position)

	return pickup

# Track all weapon pickups by unique ID
var weapon_pickups = {}  # network_id -> weapon_pickup node
var next_pickup_id = 1

func _generate_pickup_id() -> int:
	"""Generate unique ID for weapon pickups"""
	var id = next_pickup_id
	next_pickup_id += 1
	return id

##############################################################################
# SERVER AUTHORITY - WEAPON PICKUP
##############################################################################

func request_weapon_pickup(pickup_node: Node3D, player_slot: int):
	"""Client requests to pick up a weapon - server validates and handles"""
	if not pickup_node:
		return

	# Get pickup info before we potentially remove it
	var pickup_id = -1
	if pickup_node.has_method("get_network_id"):
		pickup_id = pickup_node.get_network_id()
	else:
		# Fallback: use position to identify
		pickup_id = -1

	if running_server:
		_server_handle_weapon_pickup(multiplayer.get_unique_id(), pickup_id, pickup_node, player_slot)
	else:
		# Send request to server with pickup position for identification
		_rpc_request_weapon_pickup.rpc_id(SERVER_PEER_ID, pickup_id, pickup_node.global_position, player_slot)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_weapon_pickup(pickup_id: int, pickup_position: Vector3, player_slot: int):
	"""Server receives pickup request from client"""
	if not running_server:
		return

	var requester_id = multiplayer.get_remote_sender_id()

	# Find the pickup node (either by ID or by position)
	var pickup_node = null
	if pickup_id != -1 and weapon_pickups.has(pickup_id):
		pickup_node = weapon_pickups[pickup_id]
	else:
		# Fallback: search by position
		pickup_node = _find_pickup_by_position(pickup_position)

	if pickup_node:
		_server_handle_weapon_pickup(requester_id, pickup_id, pickup_node, player_slot)

func _find_pickup_by_position(position: Vector3) -> Node3D:
	"""Find weapon pickup by position (fallback if no network ID)"""
	var pickups = get_tree().get_nodes_in_group("weapon_pickup")
	for pickup in pickups:
		if pickup.global_position.distance_to(position) < 0.5:  # Within 0.5m
			return pickup
	return null

func _server_handle_weapon_pickup(player_id: int, pickup_id: int, pickup_node: Node3D, player_slot: int):
	"""Server handles the weapon pickup logic"""
	if not pickup_node or not is_instance_valid(pickup_node):
		print("[SERVER AUTH] Pickup node invalid or already removed")
		return

	# CRITICAL: Check if this pickup is already being processed (prevent double-pickup)
	if pickup_node.has_method("is_being_processed") and pickup_node.is_being_processed():
		print("[SERVER AUTH] Pickup already being processed, ignoring duplicate request")
		return

	# Mark as being processed IMMEDIATELY to prevent race conditions
	if pickup_node.has_method("mark_being_processed"):
		pickup_node.mark_being_processed()

	# Remove from tracking dictionary IMMEDIATELY (before any async operations)
	if pickup_id != -1 and weapon_pickups.has(pickup_id):
		weapon_pickups.erase(pickup_id)
		print("[SERVER AUTH] Removed pickup from tracking: ", pickup_id)

	# Validate player exists
	var player = _find_player_by_id(player_id)
	if not player:
		print("[SERVER AUTH] Player not found: ", player_id)
		return

	# Validate player is close enough to pickup
	var distance = player.global_position.distance_to(pickup_node.global_position)
	if distance > 5.0:  # Max pickup range 5 meters
		print("[SERVER AUTH] Player too far from pickup: ", distance, "m")
		return

	# Get weapon info from pickup (BEFORE we potentially queue_free it)
	var weapon_type = pickup_node.get_weapon_type() if pickup_node.has_method("get_weapon_type") else "pistol"
	var ammo = pickup_node.get_ammo() if pickup_node.has_method("get_ammo") else 0
	var attachments = pickup_node.get_attachment_config() if pickup_node.has_method("get_attachment_config") else {}
	var cosmetics = pickup_node.get_cosmetic_config() if pickup_node.has_method("get_cosmetic_config") else {}
	var pickup_position = pickup_node.global_position

	print("[SERVER AUTH] Player ", player_id, " picking up weapon: ", weapon_type, " at slot ", player_slot)

	# Check if player has weapon in that slot (for swapping)
	# GET THE OLD WEAPON DATA BEFORE WE REPLACE IT!
	var old_weapon_data = null
	if player.has_method("has_weapon_in_slot") and player.has_weapon_in_slot(player_slot):
		if player.has_method("get_weapon_in_slot_data"):
			old_weapon_data = player.get_weapon_in_slot_data(player_slot)
			print("[SERVER AUTH] Player has weapon in slot, will swap. Old weapon: ", old_weapon_data.get("weapon_type", "unknown"))

	# Tell the client to add weapon to their inventory FIRST (before removing pickup)
	# Special case: if the player IS the server, call directly (RPC call_remote excludes server)
	if player_id == SERVER_PEER_ID and player.has_method("add_weapon_to_slot"):
		player.add_weapon_to_slot(weapon_type, player_slot, ammo, attachments, cosmetics)
		print("[SERVER] Directly added weapon to server player: ", weapon_type)
	else:
		_rpc_give_weapon_to_player.rpc_id(player_id, weapon_type, player_slot, ammo, attachments, cosmetics)

	# If we swapped a weapon, spawn a new pickup with the old weapon
	if old_weapon_data and not old_weapon_data.is_empty():
		# Spawn pickup with old weapon at same position (no delay needed since we already have the data)
		_server_spawn_weapon_pickup(
			old_weapon_data.get("weapon_type", "pistol"),
			pickup_position,
			Vector3.ZERO,
			Vector3.ZERO,  # No velocity for swapped weapons
			old_weapon_data.get("ammo", 0),
			old_weapon_data.get("attachments", {}),
			old_weapon_data.get("cosmetics", {})
		)
		print("[SERVER AUTH] Spawned swapped weapon pickup: ", old_weapon_data.get("weapon_type", "unknown"))

	# Server removes the pickup directly (we already have the node)
	if is_instance_valid(pickup_node):
		pickup_node.queue_free()
		print("[SERVER AUTH] Removed pickup locally: ", pickup_id)

	# Tell CLIENTS to remove it (call_remote excludes server, avoiding duplicate removal)
	if pickup_id != -1:
		_rpc_remove_weapon_pickup.rpc(pickup_id)

	print("[SERVER AUTH] Pickup complete for player ", player_id)

@rpc("authority", "call_remote", "reliable")
func _rpc_remove_weapon_pickup(pickup_id: int):
	"""Server tells clients to remove a weapon pickup"""
	# Find and remove the pickup by ID
	var pickup_node = null
	if pickup_id != -1 and weapon_pickups.has(pickup_id):
		pickup_node = weapon_pickups[pickup_id]
		weapon_pickups.erase(pickup_id)

		if pickup_node and is_instance_valid(pickup_node):
			pickup_node.queue_free()
			print("[CLIENT] Removed weapon pickup with ID: ", pickup_id)
	else:
		print("[CLIENT] Warning: Pickup ID ", pickup_id, " not found in tracking dictionary")

@rpc("authority", "call_remote", "reliable")
func _rpc_give_weapon_to_player(weapon_type: String, slot: int, ammo: int, attachments: Dictionary, cosmetics: Dictionary):
	"""Server tells client to add weapon to their inventory"""
	# Find local player
	var local_player = _find_player_by_id(multiplayer.get_unique_id())
	if local_player and local_player.has_method("add_weapon_to_slot"):
		local_player.add_weapon_to_slot(weapon_type, slot, ammo, attachments, cosmetics)
		print("[CLIENT] Received weapon from server: ", weapon_type, " in slot ", slot)

func _find_player_by_id(peer_id: int) -> Node:
	"""Find player node by peer ID"""
	var players = get_tree().get_nodes_in_group("players")
	for player in players:
		if player.get_multiplayer_authority() == peer_id:
			return player
	return null

##############################################################################
# SERVER AUTHORITY - MOVEMENT VALIDATION & RECONCILIATION
##############################################################################

# Client sends movement inputs to server, server validates and sends back corrections
# This prevents cheating and ensures server is source of truth

# Server-side: Track last validated positions for each player
var player_positions = {}  # peer_id -> {position: Vector3, timestamp: float}

# Client-side: Track pending move predictions for reconciliation
var pending_moves = []  # Array of {sequence: int, position: Vector3, velocity: Vector3}
var last_move_sequence = 0

func client_send_move_update(position: Vector3, velocity: Vector3):
	"""Client sends their predicted position to server for validation"""
	if running_server:
		# We ARE the server, validate immediately
		_server_validate_player_move(multiplayer.get_unique_id(), position, velocity)
	else:
		# Client sends to server
		last_move_sequence += 1
		pending_moves.append({
			"sequence": last_move_sequence,
			"position": position,
			"velocity": velocity,
			"timestamp": Time.get_ticks_msec() / 1000.0
		})

		# Keep only last 60 moves (1 second at 60fps)
		if pending_moves.size() > 60:
			pending_moves.pop_front()

		_rpc_request_move_validation.rpc_id(SERVER_PEER_ID, position, velocity, last_move_sequence)

@rpc("any_peer", "call_remote", "unreliable")
func _rpc_request_move_validation(position: Vector3, velocity: Vector3, sequence: int):
	"""RPC: Client requests server to validate their movement"""
	if not running_server:
		return

	var peer_id = multiplayer.get_remote_sender_id()
	_server_validate_player_move(peer_id, position, velocity, sequence)

func _server_validate_player_move(peer_id: int, position: Vector3, velocity: Vector3, sequence: int = 0):
	"""Server validates player movement and sends correction if needed"""
	if not running_server:
		return

	# TODO: Add actual validation logic (speed checks, collision checks, etc.)
	# For now, just trust the client and store the position

	# Store validated position
	player_positions[peer_id] = {
		"position": position,
		"velocity": velocity,
		"timestamp": Time.get_ticks_msec() / 1000.0
	}

	# Check if position is valid (basic speed check)
	var is_valid = true
	var max_speed = 10.0  # Maximum allowed movement speed (m/s)

	if velocity.length() > max_speed:
		is_valid = false
		print("[SERVER AUTH] Player ", peer_id, " moving too fast! ", velocity.length(), " m/s")

	# If invalid, send correction to client
	if not is_valid:
		# Rubber band them back to last valid position
		if player_positions.has(peer_id):
			var last_valid = player_positions[peer_id]
			_rpc_movement_correction.rpc_id(peer_id, last_valid.position, Vector3.ZERO, sequence)

	# Note: For a full implementation, we'd also broadcast this position to other clients
	# so they can update their view of this player

@rpc("authority", "call_remote", "unreliable")
func _rpc_movement_correction(corrected_position: Vector3, corrected_velocity: Vector3, sequence: int):
	"""RPC: Server sends movement correction to client (rubber banding)"""
	if running_server:
		return  # Server doesn't need corrections from itself

	print("[CLIENT] Received movement correction from server - rubber banding!")

	# Find all pending moves after this sequence number
	var moves_to_replay = []
	for move in pending_moves:
		if move.sequence > sequence:
			moves_to_replay.append(move)

	# Clear pending moves
	pending_moves.clear()

	# Apply server correction
	# Note: This would need to actually update the player's position in player.gd
	# For now, we just emit a signal that player.gd can listen to
	emit_signal("movement_correction_received", corrected_position, corrected_velocity, moves_to_replay)

# Signal for movement corrections
signal movement_correction_received(position: Vector3, velocity: Vector3, moves_to_replay: Array)
