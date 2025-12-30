##############################################################################
# Game Manager - Handles game settings and gamemode configuration
##############################################################################

extends Node

# Available gamemodes
enum Gamemode {
	FFA,      # Free For All
	TDM,      # Team Deathmatch
	GUNFIGHT  # Gunfight (1v1 or 2v2)
}

# Teams
enum Team {
	NONE,   # No team (FFA)
	TEAM_A, # Red team
	TEAM_B  # Blue team
}

# Current gamemode
var current_gamemode: Gamemode = Gamemode.FFA

# Player teams (peer_id -> Team)
var player_teams: Dictionary = {}

# Gamemode names for UI display
const GAMEMODE_NAMES = {
	Gamemode.FFA: "Free For All",
	Gamemode.TDM: "Team Deathmatch",
	Gamemode.GUNFIGHT: "Gunfight"
}

# Team names for UI display
const TEAM_NAMES = {
	Team.NONE: "No Team",
	Team.TEAM_A: "Team A (Red)",
	Team.TEAM_B: "Team B (Blue)"
}

# Team colors
const TEAM_COLORS = {
	Team.NONE: Color(1, 1, 1, 1),      # White
	Team.TEAM_A: Color(1, 0.2, 0.2, 1), # Red
	Team.TEAM_B: Color(0.2, 0.5, 1, 1)  # Blue
}

##############################################################################
# GETTERS AND SETTERS
##############################################################################

func get_gamemode() -> Gamemode:
	"""Get the current gamemode"""
	return current_gamemode

func set_gamemode(gamemode: Gamemode):
	"""Set the current gamemode"""
	current_gamemode = gamemode
	print("Gamemode set to: ", get_gamemode_name(gamemode))

func get_gamemode_name(gamemode: Gamemode) -> String:
	"""Get the display name for a gamemode"""
	return GAMEMODE_NAMES.get(gamemode, "Unknown")

func get_current_gamemode_name() -> String:
	"""Get the display name for the current gamemode"""
	return get_gamemode_name(current_gamemode)

func get_available_gamemodes() -> Array:
	"""Get array of all available gamemodes"""
	return [Gamemode.FFA, Gamemode.TDM, Gamemode.GUNFIGHT]

##############################################################################
# GAMEMODE CHECKS
##############################################################################

func is_ffa() -> bool:
	"""Check if current gamemode is FFA"""
	return current_gamemode == Gamemode.FFA

func is_tdm() -> bool:
	"""Check if current gamemode is TDM"""
	return current_gamemode == Gamemode.TDM

func is_gunfight() -> bool:
	"""Check if current gamemode is Gunfight"""
	return current_gamemode == Gamemode.GUNFIGHT

func is_team_based() -> bool:
	"""Check if current gamemode uses teams"""
	return current_gamemode == Gamemode.TDM or current_gamemode == Gamemode.GUNFIGHT

##############################################################################
# TEAM MANAGEMENT
##############################################################################

func set_player_team(peer_id: int, team: Team):
	"""Set a player's team"""
	player_teams[peer_id] = team
	print("Player ", peer_id, " joined ", get_team_name(team))

func get_player_team(peer_id: int) -> Team:
	"""Get a player's team"""
	return player_teams.get(peer_id, Team.NONE)

func get_team_name(team: Team) -> String:
	"""Get the display name for a team"""
	return TEAM_NAMES.get(team, "Unknown")

func get_team_color(team: Team) -> Color:
	"""Get the color for a team"""
	return TEAM_COLORS.get(team, Color.WHITE)

func are_teammates(peer_id_1: int, peer_id_2: int) -> bool:
	"""Check if two players are on the same team"""
	if not is_team_based():
		return false

	var team_1 = get_player_team(peer_id_1)
	var team_2 = get_player_team(peer_id_2)

	# Both must have valid teams and they must match
	return team_1 != Team.NONE and team_2 != Team.NONE and team_1 == team_2

func clear_teams():
	"""Clear all player teams (used when starting new game)"""
	player_teams.clear()
	print("All player teams cleared")
