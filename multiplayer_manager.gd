##############################################################################
# Multiplayer Manager
# Handles all network connections, player spawning, and synchronization
##############################################################################

extends Node

# Network configuration
const DEFAULT_PORT = 7777  # Changed from 7654 to test if port is blocked
const MAX_PLAYERS = 8

# Player spawn points (we'll set these up later)
var spawn_points = []

# Track connected players
var players = {}  # Dictionary of peer_id -> player_info

# UPnP for automatic port forwarding
var upnp: UPNP = null
var upnp_thread: Thread = null
var public_ip: String = ""
var local_ip: String = ""

# Signals for network events
signal player_connected(peer_id, player_info)
signal player_disconnected(peer_id)
signal server_started
signal server_stopped
signal connected_to_server
signal connection_failed
signal disconnected_from_server
signal upnp_completed(success: bool)

##############################################################################
# NETWORK SETUP
##############################################################################

func create_server(port: int = DEFAULT_PORT):
	"""Create a server (host)"""
	print("Attempting to create server on port ", port)

	var peer = ENetMultiplayerPeer.new()

	# Try to create server with better error handling
	var error = peer.create_server(port, MAX_PLAYERS)

	if error != OK:
		var error_msg = "Failed to create server on port " + str(port) + ". Error code: " + str(error)
		if error == ERR_ALREADY_IN_USE:
			error_msg += " (Port already in use)"
		elif error == ERR_CANT_CREATE:
			error_msg += " (Cannot create - check firewall/permissions)"
		push_error(error_msg)
		print(error_msg)
		return false

	multiplayer.multiplayer_peer = peer

	# Verify peer is valid
	if not multiplayer.multiplayer_peer:
		push_error("Failed to set multiplayer peer")
		return false

	# Connect signals (disconnect first to avoid duplicate connections)
	if multiplayer.peer_connected.is_connected(_on_player_connected):
		multiplayer.peer_connected.disconnect(_on_player_connected)
	if multiplayer.peer_disconnected.is_connected(_on_player_disconnected):
		multiplayer.peer_disconnected.disconnect(_on_player_disconnected)

	multiplayer.peer_connected.connect(_on_player_connected)
	multiplayer.peer_disconnected.connect(_on_player_disconnected)

	print("✓ Server successfully started on port ", port)
	print("✓ Server ID: ", multiplayer.get_unique_id())

	# Get local IP
	local_ip = _get_local_ip()
	print("✓ Local IP: ", local_ip)
	print("  → Players on same WiFi use: ", local_ip)

	# Print all available IPs for debugging
	print("\n=== ALL NETWORK ADDRESSES ===")
	var all_ips = IP.get_local_addresses()
	for ip in all_ips:
		print("  - ", ip)
	print("=============================\n")

	# Setup UPnP for port forwarding
	_setup_upnp(port)

	# Print firewall reminder
	print("\n=== IMPORTANT: FIREWALL CHECK ===")
	print("If players can't connect, check Windows Firewall:")
	print("1. Open Windows Security")
	print("2. Go to Firewall & network protection")
	print("3. Click 'Allow an app through firewall'")
	print("4. Make sure this game is allowed on Private networks")
	print("=================================\n")

	server_started.emit()

	# Add host as player
	_register_player(1)

	return true

func join_server(address: String, port: int = DEFAULT_PORT):
	"""Join a server as client"""
	print("\n=== JOINING SERVER ===")
	print("Target address: ", address)
	print("Target port: ", port)
	print("======================\n")

	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(address, port)

	if error != OK:
		var error_msg = "Failed to connect to " + address + ":" + str(port) + ". Error code: " + str(error)
		if error == ERR_CANT_CREATE:
			error_msg += "\n  Possible causes:"
			error_msg += "\n  - Host is not running a server"
			error_msg += "\n  - Wrong IP address"
			error_msg += "\n  - Firewall blocking connection"
			error_msg += "\n  - Host and client not on same network (if using local IP)"
		push_error(error_msg)
		print(error_msg)
		connection_failed.emit()
		return false

	multiplayer.multiplayer_peer = peer

	# Verify peer is valid
	if not multiplayer.multiplayer_peer:
		push_error("Failed to set multiplayer peer")
		connection_failed.emit()
		return false

	# Connect signals (disconnect first to avoid duplicate connections)
	if multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.disconnect(_on_connected_to_server)
	if multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.disconnect(_on_connection_failed)
	if multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.disconnect(_on_server_disconnected)

	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

	print("✓ Connection initiated to ", address, ":", port)
	print("Waiting for server response...")
	return true

func disconnect_from_network():
	"""Disconnect from current network session"""
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
		players.clear()
		print("Disconnected from network")
		disconnected_from_server.emit()

	# Clean up UPnP
	_cleanup_upnp()

##############################################################################
# UPNP PORT FORWARDING
##############################################################################

func _setup_upnp(port: int):
	"""Setup UPnP port forwarding in background thread"""
	print("Setting up UPnP for automatic port forwarding...")

	upnp = UPNP.new()
	upnp_thread = Thread.new()
	upnp_thread.start(_upnp_setup.bind(port))

func _upnp_setup(port: int):
	"""Background thread function for UPnP discovery and port mapping"""
	var discover_result = upnp.discover()

	if discover_result != UPNP.UPNP_RESULT_SUCCESS:
		print("UPnP discovery failed (code: ", discover_result, ")")
		print("You may need to manually forward port ", port)
		call_deferred("_upnp_setup_complete", false, port)
		return

	print("UPnP discovered gateway: ", upnp.get_gateway())

	# Try to add port mapping for both UDP and TCP
	var udp_result = upnp.add_port_mapping(port, port, "FPS Game", "UDP")
	var tcp_result = upnp.add_port_mapping(port, port, "FPS Game", "TCP")

	if udp_result != UPNP.UPNP_RESULT_SUCCESS and tcp_result != UPNP.UPNP_RESULT_SUCCESS:
		print("UPnP port mapping failed (UDP: ", udp_result, ", TCP: ", tcp_result, ")")
		print("You may need to manually forward port ", port)
		call_deferred("_upnp_setup_complete", false, port)
		return

	if udp_result == UPNP.UPNP_RESULT_SUCCESS:
		print("✓ UDP port ", port, " mapped successfully")
	if tcp_result == UPNP.UPNP_RESULT_SUCCESS:
		print("✓ TCP port ", port, " mapped successfully")

	# Get external IP
	public_ip = upnp.query_external_address()
	print("✓ UPnP port forwarding successful!")
	print("✓ Public IP: ", public_ip)
	print("✓ Port ", port, " is now accessible from the internet")
	print("Share this IP with players: ", public_ip)

	call_deferred("_upnp_setup_complete", true, port)

func _upnp_setup_complete(success: bool, port: int):
	"""Called when UPnP setup completes (on main thread)"""
	if upnp_thread and upnp_thread.is_alive():
		upnp_thread.wait_to_finish()

	upnp_completed.emit(success)

	if not success:
		print("\n=== MANUAL PORT FORWARDING REQUIRED ===")
		print("For INTERNET play (not same WiFi):")
		print("1. Open your router's admin page (usually 192.168.1.1 or 192.168.0.1)")
		print("2. Find 'Port Forwarding' or 'Virtual Server' settings")
		print("3. Forward UDP port ", port, " to this computer")
		print("4. Share your public IP with players")
		print("   (Find it at: https://whatismyipaddress.com/)")
		print("\n=== FIREWALL WARNING ===")
		print("Make sure Windows Firewall allows this game!")
		print("Check: Windows Security → Firewall → Allow an app")
		print("=====================================\n")

func _cleanup_upnp():
	"""Remove UPnP port mapping when disconnecting"""
	if upnp:
		upnp.delete_port_mapping(DEFAULT_PORT)
		print("UPnP port mapping removed")
		upnp = null

	if upnp_thread and upnp_thread.is_alive():
		upnp_thread.wait_to_finish()
		upnp_thread = null

func get_public_ip() -> String:
	"""Get the public IP address (only available after UPnP setup)"""
	return public_ip

func get_local_ip() -> String:
	"""Get the local IP address"""
	return local_ip

func _get_local_ip() -> String:
	"""Detect the local IP address of this machine"""
	var addresses = IP.get_local_addresses()

	# Try to find a local network IP (192.168.x.x or 10.x.x.x)
	for address in addresses:
		# Skip localhost
		if address.begins_with("127."):
			continue
		# Prefer 192.168.x.x addresses (most common for home networks)
		if address.begins_with("192.168."):
			return address
		# Also accept 10.x.x.x and 172.16-31.x.x (other private ranges)
		if address.begins_with("10."):
			return address
		var parts = address.split(".")
		if parts.size() >= 2 and parts[0] == "172":
			var second = int(parts[1])
			if second >= 16 and second <= 31:
				return address

	# If no private IP found, return first non-localhost address
	for address in addresses:
		if not address.begins_with("127."):
			return address

	return "Unknown"

##############################################################################
# NETWORK CALLBACKS
##############################################################################

func _on_player_connected(id: int):
	"""Called when a player connects to the server"""
	print("Player ", id, " connected")

	# Don't register the host again (they're already registered)
	if id == 1:
		return

	_register_player(id)

func _on_player_disconnected(id: int):
	"""Called when a player disconnects from the server"""
	print("Player ", id, " disconnected")

	if players.has(id):
		players.erase(id)
		player_disconnected.emit(id)

func _on_connected_to_server():
	"""Called when this client successfully connects to server"""
	print("Successfully connected to server")
	connected_to_server.emit()

	# Register this client
	var my_id = multiplayer.get_unique_id()
	_register_player(my_id)

func _on_connection_failed():
	"""Called when connection attempt fails"""
	print("Failed to connect to server")
	connection_failed.emit()

func _on_server_disconnected():
	"""Called when disconnected from server"""
	print("Disconnected from server")
	multiplayer.multiplayer_peer = null
	players.clear()
	disconnected_from_server.emit()

##############################################################################
# PLAYER MANAGEMENT
##############################################################################

func _register_player(id: int):
	"""Register a new player"""
	var player_info = {
		"id": id,
		"name": "Player " + str(id)
	}

	players[id] = player_info
	player_connected.emit(id, player_info)

	print("Registered player: ", player_info)

func is_server() -> bool:
	"""Check if this instance is the server"""
	return multiplayer.is_server()

func get_player_count() -> int:
	"""Get number of connected players"""
	return players.size()

func get_my_id() -> int:
	"""Get this peer's unique ID"""
	return multiplayer.get_unique_id()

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
	player.name = str(peer_id)  # Name the player node with their peer ID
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
