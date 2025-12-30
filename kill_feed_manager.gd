##############################################################################
# Kill Feed Manager
# Manages kill notifications and broadcasts them to all players
##############################################################################

extends Node

# Signal emitted when a kill happens
signal kill_registered(killer_name: String, weapon_name: String, victim_name: String, killer_peer_id: int, victim_peer_id: int)

# Kill feed entry structure
class KillEntry:
	var killer_name: String
	var weapon_name: String
	var victim_name: String
	var killer_peer_id: int
	var victim_peer_id: int
	var timestamp: float

	func _init(killer: String, weapon: String, victim: String, killer_id: int, victim_id: int):
		killer_name = killer
		weapon_name = weapon
		victim_name = victim
		killer_peer_id = killer_id
		victim_peer_id = victim_id
		timestamp = Time.get_ticks_msec() / 1000.0

# Recent kills (for display)
var recent_kills: Array[KillEntry] = []
const MAX_KILLS_DISPLAYED = 5

func _ready():
	print("✓ Kill Feed Manager initialized")

##############################################################################
# KILL REGISTRATION
##############################################################################

func register_kill(killer_name: String, weapon_name: String, victim_name: String, killer_peer_id: int = 0, victim_peer_id: int = 0):
	"""Register a kill and broadcast it to all players"""
	print("=== KILL REGISTERED ===")
	print("Killer: ", killer_name, " (ID: ", killer_peer_id, ")")
	print("Weapon: ", weapon_name)
	print("Victim: ", victim_name, " (ID: ", victim_peer_id, ")")

	# Create kill entry
	var kill = KillEntry.new(killer_name, weapon_name, victim_name, killer_peer_id, victim_peer_id)
	recent_kills.append(kill)

	# Keep only recent kills
	if recent_kills.size() > MAX_KILLS_DISPLAYED:
		recent_kills.pop_front()

	# Emit signal for UI to display
	kill_registered.emit(killer_name, weapon_name, victim_name, killer_peer_id, victim_peer_id)

	# TODO: Broadcast to other players via Steam networking
	# For now, this will work for local testing

func get_recent_kills() -> Array[KillEntry]:
	"""Get recent kills for display"""
	return recent_kills

##############################################################################
# UTILITY
##############################################################################

func clear_feed():
	"""Clear the kill feed"""
	recent_kills.clear()
	print("Kill feed cleared")
