##############################################################################
# Network Menu
# UI for hosting and joining multiplayer games
##############################################################################

extends Control

@onready var host_button = $Panel/VBoxContainer/HostButton
@onready var join_button = $Panel/VBoxContainer/JoinButton
@onready var address_input = $Panel/VBoxContainer/AddressInput
@onready var status_label = $Panel/VBoxContainer/StatusLabel
@onready var start_game_button = $Panel/VBoxContainer/StartGameButton

func _ready():
	# Connect UI signals
	host_button.pressed.connect(_on_host_pressed)
	join_button.pressed.connect(_on_join_pressed)
	start_game_button.pressed.connect(_on_start_game_pressed)

	# Connect MultiplayerManager signals
	MultiplayerManager.server_started.connect(_on_server_started)
	MultiplayerManager.connected_to_server.connect(_on_connected_to_server)
	MultiplayerManager.connection_failed.connect(_on_connection_failed)
	MultiplayerManager.player_connected.connect(_on_player_connected)
	MultiplayerManager.player_disconnected.connect(_on_player_disconnected)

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
	"""Load the test level (called on all peers)"""
	get_tree().change_scene_to_file("res://test_level.tscn")

func _on_server_started():
	"""Called when server successfully starts"""
	var my_id = MultiplayerManager.get_my_id()
	status_label.text = "Server started! (ID: " + str(my_id) + ") Waiting for players..."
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
