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

# Loadout UI references (created programmatically)
var loadout_panel: Panel
var weapon_slot_1: OptionButton  # Primary
var weapon_slot_2: OptionButton  # Secondary
var weapon_slot_3: OptionButton  # Sidearm
var tactical_option: OptionButton
var movement_option: OptionButton

func _ready():
	# Connect UI signals
	host_button.pressed.connect(_on_host_pressed)
	join_button.pressed.connect(_on_join_pressed)
	start_game_button.pressed.connect(_on_start_game_pressed)

	# Setup loadout UI
	_setup_loadout_ui()

	# Connect MultiplayerManager signals
	MultiplayerManager.server_started.connect(_on_server_started)
	MultiplayerManager.connected_to_server.connect(_on_connected_to_server)
	MultiplayerManager.connection_failed.connect(_on_connection_failed)
	MultiplayerManager.player_connected.connect(_on_player_connected)
	MultiplayerManager.player_disconnected.connect(_on_player_disconnected)
	MultiplayerManager.upnp_completed.connect(_on_upnp_completed)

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

##############################################################################
# LOADOUT SYSTEM
##############################################################################

func _create_loadout_panel():
	"""Create the loadout UI programmatically"""
	# Create main loadout panel
	loadout_panel = Panel.new()
	loadout_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	loadout_panel.custom_minimum_size = Vector2(350, 500)
	loadout_panel.position = Vector2(-370, -250)
	add_child(loadout_panel)

	# Create main VBox container
	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 10)
	loadout_panel.add_child(vbox)

	# Add title
	var title = Label.new()
	title.text = "LOADOUT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)

	# Add weapons section
	var weapons_label = Label.new()
	weapons_label.text = "=== WEAPONS ==="
	weapons_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(weapons_label)

	# Create weapon slots
	weapon_slot_1 = _create_weapon_slot(vbox, "Primary:")
	weapon_slot_2 = _create_weapon_slot(vbox, "Secondary:")
	weapon_slot_3 = _create_weapon_slot(vbox, "Sidearm:")

	# Add separator
	var separator1 = HSeparator.new()
	vbox.add_child(separator1)

	# Add abilities section
	var abilities_label = Label.new()
	abilities_label.text = "=== ABILITIES ==="
	abilities_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(abilities_label)

	# Create ability slots
	tactical_option = _create_ability_slot(vbox, "Tactical:")
	movement_option = _create_ability_slot(vbox, "Movement:")

func _create_weapon_slot(parent: VBoxContainer, label_text: String) -> OptionButton:
	"""Create a weapon slot with label and dropdown"""
	var hbox = HBoxContainer.new()
	parent.add_child(hbox)

	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(100, 0)
	hbox.add_child(label)

	var option = OptionButton.new()
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(option)

	return option

func _create_ability_slot(parent: VBoxContainer, label_text: String) -> OptionButton:
	"""Create an ability slot with label and dropdown"""
	var hbox = HBoxContainer.new()
	parent.add_child(hbox)

	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(100, 0)
	hbox.add_child(label)

	var option = OptionButton.new()
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(option)

	return option

func _setup_loadout_ui():
	"""Initialize loadout UI with current loadout"""
	# Create loadout panel programmatically
	_create_loadout_panel()

	if not loadout_panel:
		print("Warning: Failed to create LoadoutPanel!")
		return

	# Populate weapon dropdowns (Primary and Secondary can use any primary weapon)
	_populate_weapon_option(weapon_slot_1, LoadoutManager.ALL_PRIMARY_WEAPONS, 1)
	_populate_weapon_option(weapon_slot_2, LoadoutManager.ALL_PRIMARY_WEAPONS, 2)
	_populate_weapon_option(weapon_slot_3, LoadoutManager.SIDEARM_WEAPONS, 3)

	# Populate ability dropdowns
	_populate_ability_option(tactical_option, LoadoutManager.TACTICAL_ABILITIES, true)
	_populate_ability_option(movement_option, LoadoutManager.MOVEMENT_ABILITIES, false)

	# Connect change signals
	weapon_slot_1.item_selected.connect(_on_weapon_slot_1_changed)
	weapon_slot_2.item_selected.connect(_on_weapon_slot_2_changed)
	weapon_slot_3.item_selected.connect(_on_weapon_slot_3_changed)
	tactical_option.item_selected.connect(_on_tactical_changed)
	movement_option.item_selected.connect(_on_movement_changed)

func _populate_weapon_option(option_button: OptionButton, weapons: Array, slot: int):
	"""Populate weapon option button with available weapons"""
	option_button.clear()

	var current_weapon = LoadoutManager.get_weapon_for_slot(slot)
	var selected_index = 0

	for i in range(weapons.size()):
		var weapon = weapons[i]
		option_button.add_item(weapon)

		if weapon == current_weapon:
			selected_index = i

	option_button.select(selected_index)

func _populate_ability_option(option_button: OptionButton, abilities: Array, is_tactical: bool):
	"""Populate ability option button with available abilities"""
	option_button.clear()

	var current_ability = LoadoutManager.current_loadout.tactical_ability if is_tactical else LoadoutManager.current_loadout.movement_ability
	var selected_index = 0

	for i in range(abilities.size()):
		var ability = abilities[i]
		option_button.add_item(ability)

		if ability == current_ability:
			selected_index = i

	option_button.select(selected_index)

func _on_weapon_slot_1_changed(index: int):
	var weapon = weapon_slot_1.get_item_text(index)
	LoadoutManager.set_weapon(1, weapon)

func _on_weapon_slot_2_changed(index: int):
	var weapon = weapon_slot_2.get_item_text(index)
	LoadoutManager.set_weapon(2, weapon)

func _on_weapon_slot_3_changed(index: int):
	var weapon = weapon_slot_3.get_item_text(index)
	LoadoutManager.set_weapon(3, weapon)

func _on_tactical_changed(index: int):
	var ability = tactical_option.get_item_text(index)
	LoadoutManager.set_tactical_ability(ability)

func _on_movement_changed(index: int):
	var ability = movement_option.get_item_text(index)
	LoadoutManager.set_movement_ability(ability)
