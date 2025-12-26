##############################################################################
# Multiplayer Panel Controller
# Handles multiplayer networking UI (host/join/connect)
##############################################################################

extends Panel

@onready var host_button = $VBoxContainer/HostButton
@onready var join_button = $VBoxContainer/JoinButton
@onready var address_input = $VBoxContainer/AddressInput
@onready var map_selector = $VBoxContainer/MapSelector
@onready var status_label = $VBoxContainer/StatusLabel
@onready var start_game_button = $VBoxContainer/StartGameButton

func _ready():
	# Populate map selector
	_populate_map_selector()

	# Connect UI signals
	host_button.pressed.connect(_on_host_pressed)
	join_button.pressed.connect(_on_join_pressed)
	start_game_button.pressed.connect(_on_start_game_pressed)
	map_selector.item_selected.connect(_on_map_selected)

	# Connect MultiplayerManager signals
	MultiplayerManager.server_started.connect(_on_server_started)
	MultiplayerManager.connected_to_server.connect(_on_connected_to_server)
	MultiplayerManager.connection_failed.connect(_on_connection_failed)
	MultiplayerManager.player_connected.connect(_on_player_connected)
	MultiplayerManager.player_disconnected.connect(_on_player_disconnected)
	MultiplayerManager.upnp_completed.connect(_on_upnp_completed)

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
# NETWORKING
##############################################################################

func _on_host_pressed():
	"""Host a new game"""
	status_label.text = "Starting server..."
	print("User clicked Host Game button")

	if MultiplayerManager.create_server():
		host_button.disabled = true
		join_button.disabled = true
		address_input.editable = false
		print("Host button: Server created successfully")
	else:
		status_label.text = "Failed to start server! Check console for details."
		print("Host button: Failed to create server")

func _on_join_pressed():
	"""Join an existing game"""
	var address = address_input.text.strip_edges()

	if address.is_empty():
		status_label.text = "Please enter server address"
		return

	status_label.text = "Connecting to " + address + "..."

	if MultiplayerManager.join_server(address):
		host_button.disabled = true
		join_button.disabled = true
		address_input.editable = false
	else:
		status_label.text = "Failed to connect"

func _on_start_game_pressed():
	"""Start the game (load level) - only host can do this"""
	if not MultiplayerManager.is_server():
		return

	# Tell all clients to load the level
	_load_level.rpc()

@rpc("authority", "call_local", "reliable")
func _load_level():
	"""Load the level (called on all peers)"""
	var map_path = MapManager.get_selected_map_path()
	print("Loading map: ", map_path)
	get_tree().change_scene_to_file(map_path)

##############################################################################
# SIGNAL HANDLERS
##############################################################################

func _on_server_started():
	"""Called when server successfully starts"""
	var my_id = MultiplayerManager.get_my_id()
	var local_ip = MultiplayerManager.get_local_ip()
	status_label.text = "Server started! Local IP: " + local_ip + " (Getting public IP...)"
	start_game_button.disabled = false
	print("Server started callback received")

func _on_connected_to_server():
	"""Called when successfully connected to server"""
	var my_id = MultiplayerManager.get_my_id()
	status_label.text = "Connected to server! (ID: " + str(my_id) + ")"
	print("Successfully connected to server")

	# Client waits for host to start game
	start_game_button.disabled = true

func _on_connection_failed():
	"""Called when connection fails"""
	status_label.text = "Connection failed"
	host_button.disabled = false
	join_button.disabled = false
	address_input.editable = true

func _on_player_connected(peer_id, player_info):
	"""Called when a player connects"""
	var player_count = MultiplayerManager.get_player_count()
	status_label.text = "Players connected: " + str(player_count)

func _on_player_disconnected(peer_id):
	"""Called when a player disconnects"""
	var player_count = MultiplayerManager.get_player_count()
	status_label.text = "Players connected: " + str(player_count)

func _on_upnp_completed(success: bool):
	"""Called when UPnP setup completes"""
	var local_ip = MultiplayerManager.get_local_ip()

	if success:
		var public_ip = MultiplayerManager.get_public_ip()
		status_label.text = "Ready! Same WiFi: " + local_ip + " | Internet: " + public_ip
		print("UPnP successful - Public IP: ", public_ip)
		print("\n=== CONNECTION INFO ===")
		print("Same WiFi/LAN: ", local_ip)
		print("Internet: ", public_ip)
		print("=====================\n")
	else:
		status_label.text = "Ready! Same WiFi: " + local_ip + " | Internet: needs port forwarding"
		print("UPnP failed - manual port forwarding required for internet play")
		print("\n=== CONNECTION INFO ===")
		print("Same WiFi/LAN: ", local_ip)
		print("Internet: Setup port forwarding (see console)")
		print("=====================\n")
