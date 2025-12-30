##############################################################################
# Kill Feed UI
# Displays recent kills on the left side of the screen
##############################################################################

extends Control

# Container for kill entries
@onready var kill_container = $VBoxContainer

# Kill entry display settings
const ENTRY_LIFETIME = 5.0  # Seconds before fading out
const FADE_DURATION = 0.5  # Fade animation duration

func _ready():
	# Connect to kill feed manager
	KillFeedManager.kill_registered.connect(_on_kill_registered)
	print("✓ Kill Feed UI initialized")

func _on_kill_registered(killer_name: String, weapon_name: String, victim_name: String, killer_peer_id: int, victim_peer_id: int):
	"""Display a new kill in the feed"""
	# Create new kill entry
	var entry = create_kill_entry(killer_name, weapon_name, victim_name, killer_peer_id, victim_peer_id)

	# Add to container (newest at top)
	kill_container.add_child(entry)
	kill_container.move_child(entry, 0)

	# Fade out after lifetime
	await get_tree().create_timer(ENTRY_LIFETIME).timeout
	_fade_out_entry(entry)

func create_kill_entry(killer_name: String, weapon_name: String, victim_name: String, killer_peer_id: int, victim_peer_id: int) -> RichTextLabel:
	"""Create a kill feed entry label with team colors"""
	var label = RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.add_theme_font_size_override("normal_font_size", 16)

	# Get team colors
	var killer_color = Color.WHITE
	var victim_color = Color.WHITE

	print("[KILLFEED] Creating entry - Team based: ", GameManager.is_team_based())
	print("[KILLFEED] Killer ID: ", killer_peer_id, ", Victim ID: ", victim_peer_id)

	if GameManager.is_team_based():
		# Get killer color (if they're a player)
		if killer_peer_id != 0:
			var killer_team = GameManager.get_player_team(killer_peer_id)
			killer_color = GameManager.get_team_color(killer_team)

		# Get victim color (only if they're a player, not a target)
		if victim_peer_id != 0:
			var victim_team = GameManager.get_player_team(victim_peer_id)
			victim_color = GameManager.get_team_color(victim_team)

		print("[KILLFEED] Killer color: ", killer_color, ", Victim color: ", victim_color)

	# Build colored text with BBCode
	var killer_hex = killer_color.to_html(false)
	var victim_hex = victim_color.to_html(false)
	print("[KILLFEED] BBCode: [color=#", killer_hex, "]", killer_name, "[/color]  ", weapon_name, "  [color=#", victim_hex, "]", victim_name, "[/color]")

	label.text = "[color=#" + killer_hex + "]" + killer_name + "[/color]  " + weapon_name + "  [color=#" + victim_hex + "]" + victim_name + "[/color]"

	# Style the label (no default color override to let BBCode work)
	label.modulate = Color(1, 1, 1, 1)
	label.add_theme_constant_override("outline_size", 2)

	return label

func _fade_out_entry(entry: RichTextLabel):
	"""Fade out and remove an entry"""
	if not is_instance_valid(entry):
		return

	# Fade out animation
	var tween = create_tween()
	tween.tween_property(entry, "modulate:a", 0.0, FADE_DURATION)
	await tween.finished

	# Remove entry
	if is_instance_valid(entry):
		entry.queue_free()
