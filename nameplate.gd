##############################################################################
# Nameplate
# 3D nameplate with health/shield bars that appears above entities
##############################################################################

extends Sprite3D

# References to UI elements in SubViewport
@onready var viewport = $SubViewport
@onready var name_label = $SubViewport/NameplateUI/NameLabel
@onready var shield_bar = $SubViewport/NameplateUI/BarsContainer/ShieldBar
@onready var health_bar = $SubViewport/NameplateUI/BarsContainer/HealthBar

# Nameplate data
var entity_name: String = ""
var max_health: float = 100.0
var max_shield: float = 100.0

func _ready():
	# Make billboard always face camera
	billboard = BaseMaterial3D.BILLBOARD_ENABLED

	# Set texture from viewport
	texture = viewport.get_texture()

	# Make it much larger and more visible
	pixel_size = 0.003

	# Render on top of everything (no depth test)
	no_depth_test = true
	render_priority = 10

	# Less transparent but still slightly see-through
	modulate = Color(1, 1, 1, 0.95)

	# Initially hidden
	visible = false

func _process(_delta):
	# Scale with distance to maintain constant screen size
	if visible and get_viewport().get_camera_3d():
		var camera = get_viewport().get_camera_3d()
		var distance = global_position.distance_to(camera.global_position)
		# Scale slightly with distance (mostly constant with small distance factor)
		scale = Vector3.ONE * (1.5 + distance * 0.03)

		# Move up slightly at longer distances to avoid covering the entity
		var y_offset = 0.75 + (distance * 0.015)
		position.y = y_offset

func setup(display_name: String, max_hp: float, max_shld: float, peer_id: int = 0):
	"""Initialize the nameplate with entity info"""
	entity_name = display_name
	max_health = max_hp
	max_shield = max_shld

	if name_label:
		name_label.text = entity_name

		# Set team color if in team-based mode
		if GameManager.is_team_based() and peer_id != 0:
			var team = GameManager.get_player_team(peer_id)
			var team_color = GameManager.get_team_color(team)
			name_label.add_theme_color_override("font_color", team_color)

func update_bars(current_hp: float, current_shld: float):
	"""Update health and shield bars"""
	if health_bar:
		health_bar.value = (current_hp / max_health) * 100.0

		# Color health bar based on percentage
		var health_percent = current_hp / max_health
		if health_percent > 0.5:
			health_bar.modulate = Color(0, 1, 0)  # Green
		elif health_percent > 0.25:
			health_bar.modulate = Color(1, 1, 0)  # Yellow
		else:
			health_bar.modulate = Color(1, 0, 0)  # Red

	if shield_bar:
		shield_bar.value = (current_shld / max_shield) * 100.0 if max_shield > 0 else 0

		# Color shield bar blue
		shield_bar.modulate = Color(0, 0.5, 1)  # Blue

		# Hide shield bar if no shield
		shield_bar.visible = max_shield > 0

func show_nameplate():
	"""Show the nameplate"""
	visible = true

func hide_nameplate():
	"""Hide the nameplate"""
	visible = false
