##############################################################################
# Gunfight Manager
# Handles round-based elimination gameplay
##############################################################################

extends Node
class_name GunfightManager

# Game mode configuration
const ROUNDS_TO_WIN = 5
const ROUND_START_DELAY = 3.0  # Countdown before round starts
const ROUND_END_DELAY = 3.0    # Delay after round ends before starting next

# Round state
enum RoundState {
	WAITING,      # Waiting for players
	STARTING,     # Countdown before round starts
	IN_PROGRESS,  # Round is active
	ENDED         # Round ended, showing results
}

# Team tracking
var team1_players: Array = []  # Array of player peer IDs on team 1
var team2_players: Array = []  # Array of player peer IDs on team 2

# Score tracking
var team1_rounds_won: int = 0
var team2_rounds_won: int = 0
var current_round: int = 0

# State
var round_state: RoundState = RoundState.WAITING
var round_timer: float = 0.0

# Signals
signal round_started(round_number: int)
signal round_ended(winning_team: int)
signal match_ended(winning_team: int)
signal state_changed(new_state: RoundState)

# References
var level: Node3D = null
var players_container: Node3D = null

func _ready():
	set_process(false)  # Don't process until game starts
	print("[GUNFIGHT] Manager initialized")

func _process(delta):
	match round_state:
		RoundState.STARTING:
			_process_starting(delta)
		RoundState.IN_PROGRESS:
			_process_in_progress(delta)
		RoundState.ENDED:
			_process_ended(delta)

func setup(level_node: Node3D, players_node: Node3D):
	"""Initialize the gunfight manager"""
	level = level_node
	players_container = players_node
	print("[GUNFIGHT] Setup complete")

func assign_teams():
	"""Assign players to teams based on join order"""
	team1_players.clear()
	team2_players.clear()

	var all_peer_ids = []
	all_peer_ids.append(multiplayer.get_unique_id())  # Add self
	all_peer_ids.append_array(multiplayer.get_peers())  # Add all other peers

	# Alternate assignment: odd indices to team 1, even to team 2
	for i in range(all_peer_ids.size()):
		if i % 2 == 0:
			team1_players.append(all_peer_ids[i])
		else:
			team2_players.append(all_peer_ids[i])

	print("[GUNFIGHT] Teams assigned:")
	print("  Team 1: ", team1_players)
	print("  Team 2: ", team2_players)

	# Sync teams across network
	if multiplayer.is_server():
		_sync_teams.rpc(team1_players, team2_players)

@rpc("authority", "call_local", "reliable")
func _sync_teams(t1: Array, t2: Array):
	"""Sync team assignments to all clients"""
	team1_players = t1
	team2_players = t2
	print("[GUNFIGHT] Teams synced: Team1=", t1, " Team2=", t2)

func get_player_team(peer_id: int) -> int:
	"""Get which team a player is on (1 or 2, or 0 if not found)"""
	if peer_id in team1_players:
		return 1
	elif peer_id in team2_players:
		return 2
	return 0

func start_match():
	"""Start a new gunfight match"""
	print("[GUNFIGHT] Starting match!")
	print("[GUNFIGHT] Team 1 players: ", team1_players)
	print("[GUNFIGHT] Team 2 players: ", team2_players)
	team1_rounds_won = 0
	team2_rounds_won = 0
	current_round = 0
	set_process(true)
	start_round()
	print("[GUNFIGHT] Match started! Round state: ", RoundState.keys()[round_state])

func start_round():
	"""Start a new round"""
	current_round += 1
	round_timer = ROUND_START_DELAY
	_set_state(RoundState.STARTING)

	print("[GUNFIGHT] Round ", current_round, " starting in ", ROUND_START_DELAY, " seconds...")

	# Respawn all players at their team spawn points
	_respawn_all_players()

func _process_starting(delta):
	"""Handle countdown before round starts"""
	round_timer -= delta
	if round_timer <= 0:
		_set_state(RoundState.IN_PROGRESS)
		round_started.emit(current_round)
		print("[GUNFIGHT] Round ", current_round, " started!")

func _process_in_progress(delta):
	"""Check for round end condition"""
	if not multiplayer.is_server():
		return  # Only server checks win conditions

	# Count alive players on each team
	var team1_alive = _count_alive_players(team1_players)
	var team2_alive = _count_alive_players(team2_players)

	# Check if a team won
	if team1_alive == 0 and team2_alive > 0:
		_end_round(2)  # Team 2 wins
	elif team2_alive == 0 and team1_alive > 0:
		_end_round(1)  # Team 1 wins
	elif team1_alive == 0 and team2_alive == 0:
		# Draw - award round to random team or handle as draw
		_end_round(0)  # Draw

func _process_ended(delta):
	"""Handle delay after round ends"""
	round_timer -= delta
	if round_timer <= 0:
		# Check if match is over
		if team1_rounds_won >= ROUNDS_TO_WIN:
			_end_match(1)
		elif team2_rounds_won >= ROUNDS_TO_WIN:
			_end_match(2)
		else:
			# Start next round
			start_round()

func _count_alive_players(team_players: Array) -> int:
	"""Count how many players on a team are alive"""
	var alive_count = 0
	for peer_id in team_players:
		var player = _get_player_by_id(peer_id)
		if player and not player.is_dead:
			alive_count += 1
	return alive_count

func _get_player_by_id(peer_id: int) -> Node:
	"""Get player node by peer ID"""
	if not players_container:
		return null

	for player in players_container.get_children():
		if player.get_multiplayer_authority() == peer_id:
			return player
	return null

func _end_round(winning_team: int):
	"""End the current round"""
	print("[GUNFIGHT] Round ", current_round, " ended! Winner: Team ", winning_team)

	# Update scores
	if winning_team == 1:
		team1_rounds_won += 1
	elif winning_team == 2:
		team2_rounds_won += 1
	# If 0 (draw), no one gets a point

	_set_state(RoundState.ENDED)
	round_timer = ROUND_END_DELAY
	round_ended.emit(winning_team)

	# Sync round end to all clients
	if multiplayer.is_server():
		_sync_round_end.rpc(winning_team, team1_rounds_won, team2_rounds_won)

@rpc("authority", "call_local", "reliable")
func _sync_round_end(winning_team: int, t1_score: int, t2_score: int):
	"""Sync round end to all clients"""
	team1_rounds_won = t1_score
	team2_rounds_won = t2_score
	print("[GUNFIGHT] Round ended - Team ", winning_team, " wins! Score: ", t1_score, "-", t2_score)

func _end_match(winning_team: int):
	"""End the entire match"""
	print("[GUNFIGHT] MATCH ENDED! Team ", winning_team, " wins!")
	_set_state(RoundState.WAITING)
	set_process(false)
	match_ended.emit(winning_team)

	# Sync match end
	if multiplayer.is_server():
		_sync_match_end.rpc(winning_team)

@rpc("authority", "call_local", "reliable")
func _sync_match_end(winning_team: int):
	"""Sync match end to all clients"""
	print("[GUNFIGHT] Match ended! Winner: Team ", winning_team)

func _respawn_all_players():
	"""Respawn all players at their team spawn points"""
	if not players_container:
		return

	for player in players_container.get_children():
		var peer_id = player.get_multiplayer_authority()
		var team = get_player_team(peer_id)

		# Get spawn position for this player's team
		var spawn_pos = _get_team_spawn_position(team, peer_id)

		# Respawn the player
		if player.has_method("gunfight_respawn"):
			player.gunfight_respawn(spawn_pos)
		else:
			# Fallback: teleport and reset health
			player.global_position = spawn_pos
			if player.has_method("_respawn"):
				player._respawn()

func _get_team_spawn_position(team: int, peer_id: int) -> Vector3:
	"""Get spawn position for a player based on their team"""
	if not level:
		return Vector3(0, 2, 0)

	# Look for team-specific spawn points
	var spawn_group = "gunfight_team" + str(team) + "_spawns"
	var spawn_points = get_tree().get_nodes_in_group(spawn_group)

	if spawn_points.size() == 0:
		print("[GUNFIGHT] Warning: No spawn points found for ", spawn_group)
		return Vector3(0, 2, 0)

	# Distribute players across available spawn points
	var spawn_index = peer_id % spawn_points.size()
	var base_position = spawn_points[spawn_index].global_position

	# Add small random offset
	var random_offset = Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5))
	return base_position + random_offset

func _set_state(new_state: RoundState):
	"""Change round state and emit signal"""
	round_state = new_state
	state_changed.emit(new_state)
	print("[GUNFIGHT] State changed to: ", RoundState.keys()[new_state])

func is_gunfight_mode() -> bool:
	"""Check if gunfight mode is active"""
	return round_state != RoundState.WAITING

func can_player_respawn(peer_id: int) -> bool:
	"""Check if a player can respawn (only between rounds in gunfight)"""
	return round_state == RoundState.WAITING or round_state == RoundState.STARTING
