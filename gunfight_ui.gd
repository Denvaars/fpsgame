##############################################################################
# Gunfight UI
# Displays round information and scores
##############################################################################

extends Control
class_name GunfightUI

# UI Elements
var round_label: Label
var score_label: Label
var countdown_label: Label
var status_label: Label

# References
var gunfight_manager: GunfightManager = null

func _ready():
	# Create UI elements
	_create_ui()

	# Find gunfight manager
	await get_tree().process_frame  # Wait for scene to be ready
	gunfight_manager = get_node_or_null("/root/NukeTown/GunfightManager")

	if gunfight_manager:
		# Connect to gunfight manager signals
		gunfight_manager.round_started.connect(_on_round_started)
		gunfight_manager.round_ended.connect(_on_round_ended)
		gunfight_manager.match_ended.connect(_on_match_ended)
		gunfight_manager.state_changed.connect(_on_state_changed)
		print("[GUNFIGHT UI] Connected to gunfight manager")
	else:
		print("[GUNFIGHT UI] Warning: Could not find gunfight manager")

func _create_ui():
	"""Create all UI elements"""
	# Round label (top center)
	round_label = Label.new()
	round_label.text = "Round 0"
	round_label.add_theme_font_size_override("font_size", 32)
	round_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	round_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	round_label.add_theme_constant_override("outline_size", 3)
	round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_label.position = Vector2(0, 20)
	round_label.custom_minimum_size = Vector2(400, 50)
	round_label.anchor_left = 0.5
	round_label.anchor_right = 0.5
	round_label.offset_left = -200
	round_label.offset_right = 200
	add_child(round_label)

	# Score label (below round)
	score_label = Label.new()
	score_label.text = "Team 1: 0  -  Team 2: 0"
	score_label.add_theme_font_size_override("font_size", 24)
	score_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	score_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	score_label.add_theme_constant_override("outline_size", 2)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.position = Vector2(0, 70)
	score_label.custom_minimum_size = Vector2(400, 40)
	score_label.anchor_left = 0.5
	score_label.anchor_right = 0.5
	score_label.offset_left = -200
	score_label.offset_right = 200
	add_child(score_label)

	# Countdown label (center of screen)
	countdown_label = Label.new()
	countdown_label.text = ""
	countdown_label.add_theme_font_size_override("font_size", 72)
	countdown_label.add_theme_color_override("font_color", Color(1, 1, 0, 1))
	countdown_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	countdown_label.add_theme_constant_override("outline_size", 5)
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	countdown_label.anchor_left = 0.5
	countdown_label.anchor_right = 0.5
	countdown_label.anchor_top = 0.5
	countdown_label.anchor_bottom = 0.5
	countdown_label.offset_left = -200
	countdown_label.offset_right = 200
	countdown_label.offset_top = -50
	countdown_label.offset_bottom = 50
	countdown_label.visible = false
	add_child(countdown_label)

	# Status label (below center)
	status_label = Label.new()
	status_label.text = ""
	status_label.add_theme_font_size_override("font_size", 36)
	status_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	status_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	status_label.add_theme_constant_override("outline_size", 3)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.anchor_left = 0.5
	status_label.anchor_right = 0.5
	status_label.anchor_top = 0.5
	status_label.anchor_bottom = 0.5
	status_label.offset_left = -300
	status_label.offset_right = 300
	status_label.offset_top = 50
	status_label.offset_bottom = 100
	status_label.visible = false
	add_child(status_label)

func _process(delta):
	if not gunfight_manager:
		return

	# Hide UI if gunfight mode is not active
	if not gunfight_manager.is_gunfight_mode():
		round_label.visible = false
		score_label.visible = false
		countdown_label.visible = false
		status_label.visible = false
		return

	# Show UI elements when gunfight is active
	round_label.visible = true
	score_label.visible = true

	# Update countdown during starting state
	if gunfight_manager.round_state == GunfightManager.RoundState.STARTING:
		var countdown = ceil(gunfight_manager.round_timer)
		countdown_label.text = str(countdown)
		countdown_label.visible = true
	else:
		countdown_label.visible = false

	# Update scores
	_update_score_display()

func _update_score_display():
	"""Update the score label"""
	if not gunfight_manager:
		return

	score_label.text = "Team 1: %d  -  Team 2: %d" % [
		gunfight_manager.team1_rounds_won,
		gunfight_manager.team2_rounds_won
	]

func _on_round_started(round_number: int):
	"""Called when a round starts"""
	round_label.text = "Round " + str(round_number)
	status_label.visible = false
	print("[GUNFIGHT UI] Round ", round_number, " started")

func _on_round_ended(winning_team: int):
	"""Called when a round ends"""
	if winning_team == 0:
		status_label.text = "DRAW"
		status_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7, 1))
	else:
		status_label.text = "TEAM " + str(winning_team) + " WINS ROUND"
		if winning_team == 1:
			status_label.add_theme_color_override("font_color", Color(0, 0.8, 1, 1))  # Blue
		else:
			status_label.add_theme_color_override("font_color", Color(1, 0.4, 0, 1))  # Orange

	status_label.visible = true
	print("[GUNFIGHT UI] Round ended, winner: Team ", winning_team)

func _on_match_ended(winning_team: int):
	"""Called when the match ends"""
	status_label.text = "TEAM " + str(winning_team) + " WINS MATCH!"
	status_label.add_theme_color_override("font_color", Color(1, 1, 0, 1))  # Yellow
	status_label.visible = true
	print("[GUNFIGHT UI] Match ended, winner: Team ", winning_team)

func _on_state_changed(new_state):
	"""Called when round state changes"""
	match new_state:
		GunfightManager.RoundState.WAITING:
			round_label.text = "Waiting for Players"
			status_label.visible = false
		GunfightManager.RoundState.STARTING:
			status_label.text = "GET READY"
			status_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
			status_label.visible = true
		GunfightManager.RoundState.IN_PROGRESS:
			status_label.visible = false
