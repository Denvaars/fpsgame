##############################################################################
# Test Level - Multiplayer
# Handles player spawning and level setup for multiplayer
##############################################################################

extends Node3D

@export var player_scene: PackedScene = preload("res://player.tscn")

@onready var players_container = $Players
@onready var spawn_points = $SpawnPoints
@onready var gunfight_manager = $GunfightManager

func _ready():
	print("=== TEST LEVEL READY ===")
	print("Network type: ", "Steam" if MultiplayerManager.current_network_type == MultiplayerManager.NetworkType.STEAM else "ENet")
	print("Is server: ", MultiplayerManager.is_server())
	print("Is hosting: ", MultiplayerManager.is_hosting)

	# Print ID based on network type
	if MultiplayerManager.current_network_type == MultiplayerManager.NetworkType.STEAM:
		print("My Steam ID: ", SteamManager.get_steam_id())
		print("Registered players: ", MultiplayerManager.players.keys())
	else:
		print("My peer ID: ", multiplayer.get_unique_id())
		print("Connected peers: ", multiplayer.get_peers())

	# Set up multiplayer manager
	MultiplayerManager.set_player_scene(player_scene)
	MultiplayerManager.set_spawn_container(players_container)

	print("Players container: ", players_container)
	print("Spawn points: ", spawn_points.get_children())

	# Setup gunfight manager
	if gunfight_manager:
		gunfight_manager.setup(self, players_container)
		print("[GUNFIGHT] Manager setup complete")

	# Add all spawn points to "spawn_points" group
	for spawn_point in spawn_points.get_children():
		spawn_point.add_to_group("spawn_points")

	# Connect to player connection events
	MultiplayerManager.player_connected.connect(_on_player_connected)
	MultiplayerManager.player_disconnected.connect(_on_player_disconnected)

	# Small delay to ensure network is ready
	await get_tree().create_timer(0.1).timeout

	# Spawn players based on network type
	print(">>> Spawning all registered players...")
	if MultiplayerManager.current_network_type == MultiplayerManager.NetworkType.STEAM:
		# For Steam: Use registered players dictionary (Steam IDs)
		for player_id in MultiplayerManager.players.keys():
			print("  → Spawning player: ", player_id, " (", MultiplayerManager.players[player_id].name, ")")
			_spawn_player(player_id)
	else:
		# For ENet: Use multiplayer peer system
		# Spawn local player first
		var local_peer_id = multiplayer.get_unique_id()
		print("  → Spawning local player: ", local_peer_id)
		_spawn_player(local_peer_id)

		# Then spawn all connected remote peers
		for peer_id in multiplayer.get_peers():
			print("  → Spawning remote player: ", peer_id)
			_spawn_player(peer_id)

	print("=== LEVEL SETUP COMPLETE ===")
	print("[GAMEMODE] Selected gamemode: ", GameManager.get_current_gamemode_name())
	print("[GAMEMODE] Is gunfight: ", GameManager.is_gunfight())
	print("[GAMEMODE] Is team based: ", GameManager.is_team_based())

	# Start gunfight mode after a short delay (to ensure all players are spawned)
	# For Steam: check is_hosting, for ENet: check is_server()
	var should_start_match = false
	if MultiplayerManager.current_network_type == MultiplayerManager.NetworkType.STEAM:
		should_start_match = MultiplayerManager.is_hosting
	else:
		should_start_match = MultiplayerManager.is_server()

	if GameManager.is_gunfight() and gunfight_manager and should_start_match:
		print("[GUNFIGHT] Starting gunfight mode in 2 seconds...")
		await get_tree().create_timer(2.0).timeout
		_start_gunfight_match()
	else:
		print("[GAMEMODE] Playing as: ", GameManager.get_current_gamemode_name())

func _start_gunfight_match():
	"""Initialize and start a gunfight match"""
	if not gunfight_manager:
		return

	print("[GUNFIGHT] Starting gunfight match...")

	# Assign teams
	gunfight_manager.assign_teams()

	# Wait a moment for team assignments to sync
	await get_tree().create_timer(0.5).timeout

	# Start the match
	gunfight_manager.start_match()

	print("[GUNFIGHT] Match started!")

func _on_player_connected(peer_id, player_info):
	"""Called when a player connects"""
	print("Level: Player ", peer_id, " (", player_info.name, ") connected, spawning...")

	# Spawn the new player locally
	_spawn_player(peer_id)

func _on_player_disconnected(peer_id):
	"""Called when a player disconnects"""
	print("Level: Player ", peer_id, " disconnected, despawning...")
	MultiplayerManager.despawn_player(peer_id)

func _spawn_player(peer_id: int):
	"""Spawn a player at a spawn point"""
	print("_spawn_player called for peer: ", peer_id)
	var spawn_pos = _get_spawn_position(peer_id)
	print("Spawn position: ", spawn_pos)
	MultiplayerManager.spawn_player(peer_id, spawn_pos)
	print("Spawn complete for peer: ", peer_id)

func _get_spawn_position(peer_id: int) -> Vector3:
	"""Get spawn position for a player"""
	# Get spawn points
	var spawn_children = spawn_points.get_children()

	if spawn_children.size() == 0:
		# Default spawn with random offset to avoid overlaps
		var random_offset = Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
		return Vector3(0, 2, 0) + random_offset

	# Use peer_id to distribute players across spawn points
	var spawn_index = (peer_id - 1) % spawn_children.size()
	var base_position = spawn_children[spawn_index].global_position

	# Add small random offset to prevent exact overlaps when multiple players use same spawn point
	var random_offset = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	return base_position + random_offset

@rpc("authority", "call_local", "reliable")
func _spawn_player_for_all(peer_id: int):
	"""Server tells everyone to spawn a player"""
	print("RPC: Spawning player ", peer_id, " for everyone")
	_spawn_player(peer_id)
