##############################################################################
# Test Level - Multiplayer
# Handles player spawning and level setup for multiplayer
##############################################################################

extends Node3D

@export var player_scene: PackedScene = preload("res://player.tscn")

@onready var players_container = $Players
@onready var spawn_points = $SpawnPoints

func _ready():
	print("=== TEST LEVEL READY ===")
	print("Is server: ", multiplayer.is_server())
	print("My ID: ", multiplayer.get_unique_id())
	print("Connected peers: ", multiplayer.get_peers())

	# Set up multiplayer manager
	MultiplayerManager.set_player_scene(player_scene)
	MultiplayerManager.set_spawn_container(players_container)

	print("Players container: ", players_container)
	print("Spawn points: ", spawn_points.get_children())

	# Add all spawn points to "spawn_points" group
	for spawn_point in spawn_points.get_children():
		spawn_point.add_to_group("spawn_points")

	# Connect to player connection events
	MultiplayerManager.player_connected.connect(_on_player_connected)
	MultiplayerManager.player_disconnected.connect(_on_player_disconnected)

	# Small delay to ensure network is ready
	await get_tree().create_timer(0.1).timeout

	# Spawn local player immediately
	print(">>> Spawning local player: ", multiplayer.get_unique_id())
	_spawn_player(multiplayer.get_unique_id())

	# If we're the server, also spawn any connected clients
	if multiplayer.is_server():
		for peer_id in multiplayer.get_peers():
			print(">>> Spawning existing client: ", peer_id)
			_spawn_player(peer_id)
	else:
		# If we're a client, also spawn the host (ID 1)
		print(">>> Client spawning host player (ID 1)")
		_spawn_player(1)

		# And spawn any other connected clients
		for peer_id in multiplayer.get_peers():
			if peer_id != 1 and peer_id != multiplayer.get_unique_id():
				print(">>> Spawning other client: ", peer_id)
				_spawn_player(peer_id)

	print("=== LEVEL SETUP COMPLETE ===")

func _on_player_connected(peer_id, player_info):
	"""Called when a player connects"""
	print("Level: Player ", peer_id, " connected, spawning...")

	# Only server spawns players
	if multiplayer.is_server():
		_spawn_player_for_all.rpc(peer_id)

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
