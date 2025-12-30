##############################################################################
# Scoreboard UI
# Shows player stats (kills, deaths, assists, damage) for all players
##############################################################################

extends Control
class_name Scoreboard

# UI Nodes
var panel: Panel
var title_label: Label
var stats_container: VBoxContainer
var header_row: HBoxContainer

# Styling
const PANEL_COLOR = Color(0.1, 0.1, 0.1, 0.95)
const HEADER_COLOR = Color(0.2, 0.2, 0.2, 1.0)
const TEXT_COLOR = Color(1, 1, 1, 1)
const HIGHLIGHT_COLOR = Color(0.3, 0.6, 1.0, 1.0)

func _ready():
	# Hide by default
	visible = false

	# Create panel background
	panel = Panel.new()
	var style_box = StyleBoxFlat.new()
	style_box.bg_color = PANEL_COLOR
	style_box.border_width_left = 2
	style_box.border_width_right = 2
	style_box.border_width_top = 2
	style_box.border_width_bottom = 2
	style_box.border_color = Color(0.5, 0.5, 0.5, 1.0)
	panel.add_theme_stylebox_override("panel", style_box)
	add_child(panel)

	# Create main container
	var main_container = VBoxContainer.new()
	main_container.add_theme_constant_override("separation", 10)
	panel.add_child(main_container)

	# Title
	title_label = Label.new()
	title_label.text = "SCOREBOARD"
	title_label.add_theme_font_size_override("font_size", 24)
	title_label.add_theme_color_override("font_color", TEXT_COLOR)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_container.add_child(title_label)

	# Header row
	header_row = HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 20)

	var header_bg = Panel.new()
	var header_style = StyleBoxFlat.new()
	header_style.bg_color = HEADER_COLOR
	header_bg.add_theme_stylebox_override("panel", header_style)
	header_row.add_child(header_bg)

	_add_header_label("Player", 200)
	_add_header_label("Kills", 80)
	_add_header_label("Deaths", 80)
	_add_header_label("Assists", 80)
	_add_header_label("Damage", 100)

	main_container.add_child(header_row)

	# Stats container (for player rows)
	stats_container = VBoxContainer.new()
	stats_container.add_theme_constant_override("separation", 5)
	main_container.add_child(stats_container)

	# Position and size
	_update_layout()

func _add_header_label(text: String, min_width: int):
	var label = Label.new()
	label.text = text
	label.custom_minimum_size.x = min_width
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_row.add_child(label)

func _update_layout():
	# Center on screen
	var screen_size = get_viewport().get_visible_rect().size
	var scoreboard_size = Vector2(700, 500)
	position = (screen_size - scoreboard_size) / 2
	custom_minimum_size = scoreboard_size
	panel.custom_minimum_size = scoreboard_size

func _process(_delta):
	"""Update stats continuously while visible"""
	if visible:
		update_stats()

func toggle():
	"""Toggle scoreboard visibility"""
	visible = not visible
	if visible:
		update_stats()

func update_stats():
	"""Refresh scoreboard with current player stats"""
	# Clear existing rows
	for child in stats_container.get_children():
		child.queue_free()

	# Get all players
	var players = get_tree().get_nodes_in_group("players")

	# Sort by kills (descending)
	players.sort_custom(func(a, b): return a.kills > b.kills)

	# Add row for each player
	for player in players:
		_add_player_row(player)

func _add_player_row(player: Node):
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)

	# Get player info
	var peer_id = player.get_multiplayer_authority()
	var is_local = player.is_multiplayer_authority()

	# Determine text color (team color overrides local highlight in team modes)
	var text_color = TEXT_COLOR
	if GameManager.is_team_based():
		# Use team color in team-based modes
		var team = GameManager.get_player_team(peer_id)
		text_color = GameManager.get_team_color(team)
	elif is_local:
		# Use highlight color for local player in FFA
		text_color = HIGHLIGHT_COLOR

	# Player name
	var name_label = Label.new()
	var player_name = player._get_player_name(peer_id) if player.has_method("_get_player_name") else player.name
	name_label.text = player_name
	name_label.custom_minimum_size.x = 200
	name_label.add_theme_color_override("font_color", text_color)
	row.add_child(name_label)

	# Kills
	var kills_label = Label.new()
	kills_label.text = str(player.kills)
	kills_label.custom_minimum_size.x = 80
	kills_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kills_label.add_theme_color_override("font_color", text_color)
	row.add_child(kills_label)

	# Deaths
	var deaths_label = Label.new()
	deaths_label.text = str(player.deaths)
	deaths_label.custom_minimum_size.x = 80
	deaths_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	deaths_label.add_theme_color_override("font_color", text_color)
	row.add_child(deaths_label)

	# Assists
	var assists_label = Label.new()
	assists_label.text = str(player.assists)
	assists_label.custom_minimum_size.x = 80
	assists_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	assists_label.add_theme_color_override("font_color", text_color)
	row.add_child(assists_label)

	# Damage
	var damage_label = Label.new()
	damage_label.text = str(int(player.damage_dealt))
	damage_label.custom_minimum_size.x = 100
	damage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	damage_label.add_theme_color_override("font_color", text_color)
	row.add_child(damage_label)

	stats_container.add_child(row)
