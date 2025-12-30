##############################################################################
# Large Map System
# Full-screen tactical map that opens with M key
##############################################################################

extends Control
class_name LargeMap

# Map settings
@export var zoom_level: float = 150.0  # Camera orthogonal size (larger = more zoomed out)
@export var min_zoom: float = 20.0  # Max zoom in
@export var max_zoom: float = 300.0  # Max zoom out
@export var zoom_speed: float = 10.0  # How much to zoom per scroll

# Nodes
var sub_viewport: SubViewport
var map_camera: Camera3D
var map_display: TextureRect
var player_node: Node3D
var background: ColorRect

# Player marker
var player_marker: ColorRect

# Ping markers
var ping_markers: Dictionary = {}  # ping_node -> {rect: ColorRect, label: Label}

# Map state
var is_open: bool = false
var is_panning: bool = false
var last_mouse_pos: Vector2 = Vector2.ZERO

func _ready():
	# Start hidden
	visible = false

	# Create background
	background = ColorRect.new()
	background.color = Color(0, 0, 0, 0.7)
	background.size = get_viewport().get_visible_rect().size
	add_child(background)

	# Create the SubViewport (reuse minimap rendering approach)
	var map_size = Vector2(800, 800)  # Large map size
	sub_viewport = SubViewport.new()
	sub_viewport.size = Vector2i(map_size)
	sub_viewport.transparent_bg = false
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sub_viewport)

	# Create the overhead camera
	map_camera = Camera3D.new()
	map_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	map_camera.size = zoom_level
	map_camera.cull_mask = 1  # Only render layer 1 (world geometry)
	sub_viewport.add_child(map_camera)

	# Point camera straight down
	map_camera.rotation_degrees = Vector3(-90, 0, 0)

	# Create TextureRect to display the map
	map_display = TextureRect.new()
	map_display.texture = sub_viewport.get_texture()
	map_display.custom_minimum_size = map_size
	map_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(map_display)

	# Center the map on screen
	var viewport_size = get_viewport().get_visible_rect().size
	map_display.position = (viewport_size - map_size) / 2
	map_display.size = map_size

	# Add border
	var style_box = StyleBoxFlat.new()
	style_box.bg_color = Color(0.1, 0.1, 0.1, 1)
	style_box.border_width_left = 3
	style_box.border_width_right = 3
	style_box.border_width_top = 3
	style_box.border_width_bottom = 3
	style_box.border_color = Color(1, 1, 1, 0.8)
	map_display.add_theme_stylebox_override("panel", style_box)

	# Create player marker (center dot)
	player_marker = ColorRect.new()
	player_marker.color = Color(0, 1, 0, 1)  # Green
	player_marker.custom_minimum_size = Vector2(8, 8)
	player_marker.position = map_display.position + (map_size / 2) - Vector2(4, 4)
	add_child(player_marker)

	# Make fullscreen
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta):
	if not is_open:
		return

	# Update player marker position
	if player_node and map_camera:
		# Get player's viewport position
		var player_viewport_pos = map_camera.unproject_position(player_node.global_position)
		# Convert to screen position
		var player_screen_pos = map_display.position + player_viewport_pos - Vector2(4, 4)
		player_marker.position = player_screen_pos

		# Only show if within map bounds
		var map_rect = Rect2(map_display.position, map_display.size)
		player_marker.visible = map_rect.has_point(player_screen_pos + Vector2(4, 4))

	# Update ping marker positions
	_update_ping_markers()

func _input(event):
	if not is_open:
		return

	# Handle mouse wheel zoom
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			# Zoom in
			zoom_level = clamp(zoom_level - zoom_speed, min_zoom, max_zoom)
			if map_camera:
				map_camera.size = zoom_level
			print("[LARGE MAP] Zooming in to: ", zoom_level)
			get_viewport().set_input_as_handled()
			return
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			# Zoom out
			zoom_level = clamp(zoom_level + zoom_speed, min_zoom, max_zoom)
			if map_camera:
				map_camera.size = zoom_level
			print("[LARGE MAP] Zooming out to: ", zoom_level)
			get_viewport().set_input_as_handled()
			return

	# Handle middle-click drag to pan
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE:
		if event.pressed:
			# Start panning
			is_panning = true
			last_mouse_pos = event.position
			print("[LARGE MAP] Started panning")
			get_viewport().set_input_as_handled()
		else:
			# Stop panning
			is_panning = false
			print("[LARGE MAP] Stopped panning")
			get_viewport().set_input_as_handled()
		return

	# Handle mouse motion for panning
	if event is InputEventMouseMotion and is_panning:
		var delta = event.position - last_mouse_pos
		last_mouse_pos = event.position

		# Convert screen delta to world delta
		# Negative because dragging right should move camera left (map moves right)
		if map_camera and sub_viewport:
			# Use the actual viewport size for accurate conversion
			var viewport_size = Vector2(sub_viewport.size)
			# For orthogonal camera, size is the vertical extent of the view
			# Calculate aspect ratio for horizontal extent
			var aspect = viewport_size.x / viewport_size.y
			var world_delta_x = -(delta.x / viewport_size.x) * (map_camera.size * aspect)
			var world_delta_z = -(delta.y / viewport_size.y) * map_camera.size
			map_camera.global_position.x += world_delta_x
			map_camera.global_position.z += world_delta_z
		get_viewport().set_input_as_handled()
		return

	# Handle clicking on the map to place pings
	if event is InputEventMouseButton and event.pressed:
		var map_rect = Rect2(map_display.position, map_display.size)
		print("[LARGE MAP] Click at screen position: ", event.position)
		print("[LARGE MAP] Map rect: ", map_rect)

		if map_rect.has_point(event.position):
			# Click is within the map
			var local_click = event.position - map_display.position
			print("[LARGE MAP] Local click position: ", local_click)

			# Convert 2D click position to 3D world position
			var world_pos = _screen_to_world_position(local_click)

			if world_pos:
				# Get the player who will create the ping
				var pinger_name = _get_player_name()

				if event.button_index == MOUSE_BUTTON_LEFT:
					print("[LARGE MAP] Creating normal ping at: ", world_pos)
					# Normal ping
					_request_create_ping(world_pos, pinger_name, false)
					get_viewport().set_input_as_handled()
				elif event.button_index == MOUSE_BUTTON_RIGHT:
					print("[LARGE MAP] Creating danger ping at: ", world_pos)
					# Danger ping
					_request_create_ping(world_pos, pinger_name, true)
					get_viewport().set_input_as_handled()

func _screen_to_world_position(screen_pos: Vector2) -> Vector3:
	"""Convert 2D screen position on map to 3D world position"""
	if not map_camera or not sub_viewport:
		return Vector3.ZERO

	print("[LARGE MAP] screen_pos: ", screen_pos)

	# Get the viewport size
	var viewport_size = Vector2(sub_viewport.size)
	print("[LARGE MAP] viewport_size: ", viewport_size)

	# Normalize screen position to viewport coordinates (0 to 1)
	var normalized_pos = screen_pos / viewport_size
	print("[LARGE MAP] normalized_pos: ", normalized_pos)

	# Convert to NDC coordinates (-1 to 1)
	var ndc_pos = (normalized_pos * 2.0) - Vector2.ONE
	print("[LARGE MAP] ndc_pos: ", ndc_pos)

	# For orthogonal camera, size is the vertical extent
	# Calculate aspect ratio
	var aspect = viewport_size.x / viewport_size.y
	var camera_pos = map_camera.global_position
	var vertical_size = map_camera.size
	var horizontal_size = vertical_size * aspect

	print("[LARGE MAP] camera_pos: ", camera_pos)
	print("[LARGE MAP] vertical_size: ", vertical_size, " horizontal_size: ", horizontal_size)

	# Calculate world position
	# Camera is pointing down (-Y), so X maps to X and Y maps to Z
	var world_x = camera_pos.x + (ndc_pos.x * horizontal_size / 2.0)
	var world_z = camera_pos.z + (ndc_pos.y * vertical_size / 2.0)

	var result = Vector3(world_x, 0, world_z)
	print("[LARGE MAP] Calculated world position: ", result)

	# Return position at ground level
	return result

func _request_create_ping(world_pos: Vector3, pinger_name: String, is_danger: bool):
	"""Request the player to create a ping at the given world position"""
	if not player_node:
		return

	# Call the player's ping creation functions directly
	if is_danger:
		# Create danger ping
		if player_node.has_method("_spawn_ping"):
			player_node._spawn_ping(world_pos, pinger_name, 1)  # 1 = DANGER type
			# Send to teammates via RPC
			if player_node.has_method("_send_ping_to_teammates"):
				player_node._send_ping_to_teammates.rpc(world_pos, pinger_name, player_node.get_multiplayer_authority(), 1)
	else:
		# Create normal ping (remove old one first)
		if player_node.has_method("_remove_current_ping"):
			player_node._remove_current_ping()
		if player_node.has_method("_spawn_ping"):
			player_node._spawn_ping(world_pos, pinger_name, 0)  # 0 = NORMAL type
			# Send to teammates via RPC
			if player_node.has_method("_send_ping_to_teammates"):
				player_node._send_ping_to_teammates.rpc(world_pos, pinger_name, player_node.get_multiplayer_authority(), 0)

func _get_player_name() -> String:
	"""Get the local player's name"""
	if player_node and player_node.has_method("_get_player_name"):
		return player_node._get_player_name(player_node.get_multiplayer_authority())
	return "Player"

func set_player(player: Node3D):
	"""Set the player node to follow"""
	player_node = player

func toggle():
	"""Toggle map open/closed"""
	is_open = !is_open
	visible = is_open
	print("[LARGE MAP] Toggle called, is_open: ", is_open)

	if is_open:
		# Position camera above player when opening
		if player_node and map_camera:
			var player_pos = player_node.global_position
			map_camera.global_position = Vector3(player_pos.x, player_pos.y + 50.0, player_pos.z)
			# Keep map north-up (no rotation)
			map_camera.rotation_degrees = Vector3(-90, 0, 0)
			# Set zoom level
			map_camera.size = zoom_level
			print("[LARGE MAP] Camera positioned at: ", map_camera.global_position, " with zoom: ", zoom_level)

		# Unlock mouse
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		print("[LARGE MAP] Mouse mode set to VISIBLE")

		# Reset panning state
		is_panning = false
	else:
		# Lock mouse
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		print("[LARGE MAP] Mouse mode set to CAPTURED")

func add_ping_marker(ping_node: Control, ping_color: Color, ping_name: String = ""):
	"""Add a marker for a ping on the map"""
	if ping_node in ping_markers:
		return  # Already exists

	# Create the colored square marker
	var marker_rect = ColorRect.new()
	marker_rect.color = ping_color
	marker_rect.custom_minimum_size = Vector2(8, 8)
	add_child(marker_rect)

	# Create the name label (if name provided)
	var marker_label: Label = null
	if not ping_name.is_empty():
		marker_label = Label.new()
		marker_label.text = ping_name
		marker_label.add_theme_font_size_override("font_size", 12)
		marker_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		marker_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		marker_label.add_theme_constant_override("outline_size", 1)
		add_child(marker_label)

	ping_markers[ping_node] = {"rect": marker_rect, "label": marker_label}

func remove_ping_marker(ping_node: Control):
	"""Remove a ping marker from the map"""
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

		# Use the camera's built-in projection
		var viewport_pos = map_camera.unproject_position(ping_world_pos)

		# Offset to map display position and center the marker
		var marker_pos = map_display.position + viewport_pos - Vector2(4, 4)

		# Check if within map bounds
		var map_rect = Rect2(map_display.position, map_display.size)
		if map_rect.has_point(marker_pos + Vector2(4, 4)):  # Check center point
			marker_rect.visible = true
			marker_rect.position = marker_pos

			# Position label to the right of the marker
			if marker_label and is_instance_valid(marker_label):
				marker_label.visible = true
				marker_label.position = marker_pos + Vector2(10, -5)
		else:
			marker_rect.visible = false
			if marker_label and is_instance_valid(marker_label):
				marker_label.visible = false
