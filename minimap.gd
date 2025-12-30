##############################################################################
# Minimap System
# Top-down view of the map with player markers
##############################################################################

extends Control
class_name Minimap

# Minimap settings
@export var minimap_size: Vector2 = Vector2(200, 200)  # Size of minimap display
@export var camera_height: float = 50.0  # How high above player the camera sits
@export var zoom_level: float = 30.0  # Camera orthogonal size (higher = more zoomed out)

# Nodes
var sub_viewport: SubViewport
var minimap_camera: Camera3D
var minimap_display: TextureRect
var player_node: Node3D

# Player marker
var player_marker: ColorRect

# Ping markers
var ping_markers: Dictionary = {}  # ping_node -> {rect: ColorRect, label: Label}

func _ready():
	# Create the SubViewport
	sub_viewport = SubViewport.new()
	sub_viewport.size = Vector2i(minimap_size)
	sub_viewport.transparent_bg = false
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sub_viewport)

	# Create the overhead camera
	minimap_camera = Camera3D.new()
	minimap_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	minimap_camera.size = zoom_level
	minimap_camera.cull_mask = 1  # Only render layer 1 (world geometry)
	sub_viewport.add_child(minimap_camera)

	# Point camera straight down
	minimap_camera.rotation_degrees = Vector3(-90, 0, 0)

	# Create TextureRect to display the minimap
	minimap_display = TextureRect.new()
	minimap_display.texture = sub_viewport.get_texture()
	minimap_display.custom_minimum_size = minimap_size
	minimap_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	minimap_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(minimap_display)

	# Position in top-left corner
	position = Vector2(10, 10)
	size = minimap_size

	# Add border/background
	var style_box = StyleBoxFlat.new()
	style_box.bg_color = Color(0, 0, 0, 0.5)
	style_box.border_width_left = 2
	style_box.border_width_right = 2
	style_box.border_width_top = 2
	style_box.border_width_bottom = 2
	style_box.border_color = Color(1, 1, 1, 0.8)
	minimap_display.add_theme_stylebox_override("panel", style_box)

	# Create player marker (center dot)
	player_marker = ColorRect.new()
	player_marker.color = Color(0, 1, 0, 1)  # Green
	player_marker.custom_minimum_size = Vector2(6, 6)
	player_marker.position = (minimap_size / 2) - Vector2(3, 3)  # Center it
	add_child(player_marker)

func _process(_delta):
	if not player_node:
		return

	# Update camera position to follow player
	var player_pos = player_node.global_position
	minimap_camera.global_position = Vector3(player_pos.x, player_pos.y + camera_height, player_pos.z)

	# Rotate minimap camera to match player's Y rotation (so forward is always up)
	minimap_camera.rotation_degrees.y = rad_to_deg(player_node.rotation.y)

	# Update ping marker positions
	_update_ping_markers()

func set_player(player: Node3D):
	"""Set the player node to follow"""
	player_node = player

func add_ping_marker(ping_node: Control, ping_color: Color, ping_name: String = ""):
	"""Add a marker for a ping on the minimap"""
	if ping_node in ping_markers:
		return  # Already exists

	# Create the colored square marker
	var marker_rect = ColorRect.new()
	marker_rect.color = ping_color
	marker_rect.custom_minimum_size = Vector2(5, 5)
	add_child(marker_rect)

	# Create the name label (if name provided)
	var marker_label: Label = null
	if not ping_name.is_empty():
		marker_label = Label.new()
		marker_label.text = ping_name
		marker_label.add_theme_font_size_override("font_size", 10)
		marker_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		marker_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		marker_label.add_theme_constant_override("outline_size", 1)
		add_child(marker_label)

	ping_markers[ping_node] = {"rect": marker_rect, "label": marker_label}

func remove_ping_marker(ping_node: Control):
	"""Remove a ping marker from the minimap"""
	if ping_node in ping_markers:
		var marker_data = ping_markers[ping_node]

		# Remove rect
		if marker_data.rect and is_instance_valid(marker_data.rect):
			marker_data.rect.queue_free()

		# Remove label if it exists
		if marker_data.label and is_instance_valid(marker_data.label):
			marker_data.label.queue_free()

		ping_markers.erase(ping_node)

func _update_ping_markers():
	"""Update positions of all ping markers"""
	if not player_node:
		return

	# Clean up invalid markers
	var to_remove = []
	for ping_node in ping_markers:
		if not is_instance_valid(ping_node):
			to_remove.append(ping_node)

	for ping_node in to_remove:
		remove_ping_marker(ping_node)

	# Update valid markers
	for ping_node in ping_markers:
		var marker_data = ping_markers[ping_node]
		var marker_rect = marker_data.rect
		var marker_label = marker_data.label

		if not is_instance_valid(marker_rect):
			continue

		# Get ping's 3D world position
		var ping_world_pos = ping_node.world_position

		# Use the camera's built-in projection to convert 3D world pos to 2D viewport pos
		var viewport_pos = minimap_camera.unproject_position(ping_world_pos)

		# The viewport_pos is in the SubViewport's coordinate space (0 to minimap_size)
		# Just offset by the marker size to center it
		var marker_pos = viewport_pos - Vector2(2.5, 2.5)

		# Only show if within minimap bounds
		if marker_pos.x >= 0 and marker_pos.x <= minimap_size.x and marker_pos.y >= 0 and marker_pos.y <= minimap_size.y:
			marker_rect.visible = true
			marker_rect.position = marker_pos

			# Position label to the right of the marker
			if marker_label and is_instance_valid(marker_label):
				marker_label.visible = true
				marker_label.position = marker_pos + Vector2(7, -5)  # Offset to right of marker
		else:
			marker_rect.visible = false
			if marker_label and is_instance_valid(marker_label):
				marker_label.visible = false
