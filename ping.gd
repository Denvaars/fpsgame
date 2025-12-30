##############################################################################
# Ping System
# UI-based ping marker that shows player name and location
##############################################################################

extends Control

# Ping types
enum PingType {
	NORMAL,     # Yellow, has name, permanent
	DANGER,     # Red, no name, 3 seconds
	TEMPORARY   # Yellow, no name, temporary (becomes NORMAL after double-click window)
}

# Ping data
var world_position: Vector3 = Vector3.ZERO
var player_name: String = ""
var ping_type: PingType = PingType.NORMAL
var lifetime: float = -1.0  # -1 = infinite, otherwise countdown
var lifetime_remaining: float = -1.0
var minimap: Minimap = null  # Reference to minimap for registration
var large_map: LargeMap = null  # Reference to large map for registration

# UI elements
var background: ColorRect
var name_label: Label
var distance_label: Label

# Ping appearance
const PING_SIZE = Vector2(12, 12)
const NORMAL_COLOR = Color(1, 1, 0, 0.7)  # Yellow, semi-transparent
const DANGER_COLOR = Color(1, 0, 0, 0.8)  # Red, semi-transparent
const NAME_COLOR = Color(1, 1, 1, 1)

func _ready():
	# UI creation will happen in setup() after ping_type is set
	pass

func setup(pos: Vector3, p_name: String, p_type: int = PingType.NORMAL):
	"""Initialize the ping with position, player name, and type"""
	world_position = pos
	player_name = p_name
	ping_type = p_type

	# Set lifetime based on ping type
	if ping_type == PingType.DANGER:
		lifetime = 3.0  # 3 seconds for danger pings
	else:
		lifetime = -1.0  # Infinite for normal and temporary pings

	lifetime_remaining = lifetime

	# Create UI elements now that ping_type is set
	# Create background square
	background = ColorRect.new()

	# Set color based on ping type
	if ping_type == PingType.DANGER:
		background.color = DANGER_COLOR
	else:
		background.color = NORMAL_COLOR  # Yellow for both NORMAL and TEMPORARY

	background.size = PING_SIZE
	background.position = -PING_SIZE / 2  # Center it
	add_child(background)

	# Create name label above the square (only for normal pings, not temporary or danger)
	if ping_type == PingType.NORMAL:
		name_label = Label.new()
		name_label.text = player_name
		name_label.add_theme_font_size_override("font_size", 14)
		name_label.add_theme_color_override("font_color", NAME_COLOR)
		name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		name_label.add_theme_constant_override("outline_size", 2)
		name_label.position = Vector2(-50, -25)  # Above the square
		name_label.custom_minimum_size = Vector2(100, 20)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(name_label)
	else:
		# For DANGER and TEMPORARY pings, create a distance-only label
		distance_label = Label.new()
		distance_label.text = ""
		distance_label.add_theme_font_size_override("font_size", 14)
		distance_label.add_theme_color_override("font_color", NAME_COLOR)
		distance_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		distance_label.add_theme_constant_override("outline_size", 2)
		distance_label.position = Vector2(-50, -25)  # Above the square
		distance_label.custom_minimum_size = Vector2(100, 20)
		distance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(distance_label)

	# Start with full opacity
	modulate = Color(1, 1, 1, 1)

	# Register with minimap
	_register_with_minimap()

func _process(delta):
	# Update lifetime (only for non-permanent pings)
	if lifetime > 0:
		lifetime_remaining -= delta
		if lifetime_remaining <= 0:
			queue_free()
			return

		# Fade out in the last second
		if lifetime_remaining < 1.0:
			modulate.a = lifetime_remaining

	# Update screen position based on 3D world position
	var camera = get_viewport().get_camera_3d()
	if camera:
		# Check if position is behind camera
		var cam_pos = camera.global_position
		var to_ping = world_position - cam_pos
		var forward = -camera.global_transform.basis.z

		if to_ping.dot(forward) < 0:
			# Behind camera, hide
			visible = false
			return

		visible = true

		# Project 3D position to 2D screen space
		var screen_pos = camera.unproject_position(world_position)
		position = screen_pos

		# Update distance display
		var distance = cam_pos.distance_to(world_position)
		var distance_text = str(snappedf(distance, 0.1)) + "m"

		# Update appropriate label based on ping type
		if ping_type == PingType.NORMAL and name_label:
			name_label.text = player_name + " - " + distance_text
		elif distance_label:
			distance_label.text = distance_text

func convert_to_normal():
	"""Convert a temporary ping to a normal ping (add username label)"""
	if ping_type != PingType.TEMPORARY:
		return

	ping_type = PingType.NORMAL

	# Remove the distance-only label
	if distance_label and is_instance_valid(distance_label):
		distance_label.queue_free()
		distance_label = null

	# Add name label (distance will be appended in _process)
	name_label = Label.new()
	name_label.text = player_name
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.add_theme_color_override("font_color", NAME_COLOR)
	name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	name_label.add_theme_constant_override("outline_size", 2)
	name_label.position = Vector2(-50, -25)  # Above the square
	name_label.custom_minimum_size = Vector2(100, 20)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(name_label)

	# Update map markers to match normal ping
	if minimap:
		minimap.remove_ping_marker(self)
		minimap.add_ping_marker(self, NORMAL_COLOR, player_name)
	if large_map:
		large_map.remove_ping_marker(self)
		large_map.add_ping_marker(self, NORMAL_COLOR, player_name)

func _register_with_minimap():
	"""Register this ping with the minimap and large map"""
	# Find minimap and large map in the scene tree
	var root = get_tree().root
	minimap = _find_minimap_recursive(root)
	large_map = _find_large_map_recursive(root)

	# Determine color based on ping type
	var marker_color = NORMAL_COLOR
	if ping_type == PingType.DANGER:
		marker_color = DANGER_COLOR

	# Only pass name for normal pings (danger and temporary don't have names)
	var name_to_show = ""
	if ping_type == PingType.NORMAL:
		name_to_show = player_name

	# Register with minimap
	if minimap:
		minimap.add_ping_marker(self, marker_color, name_to_show)

	# Register with large map
	if large_map:
		large_map.add_ping_marker(self, marker_color, name_to_show)

func _find_minimap_recursive(node: Node) -> Minimap:
	"""Recursively search for Minimap node"""
	if node is Minimap:
		return node

	for child in node.get_children():
		var result = _find_minimap_recursive(child)
		if result:
			return result

	return null

func _find_large_map_recursive(node: Node) -> LargeMap:
	"""Recursively search for LargeMap node"""
	if node is LargeMap:
		return node

	for child in node.get_children():
		var result = _find_large_map_recursive(child)
		if result:
			return result

	return null

func _exit_tree():
	"""Unregister from maps when ping is destroyed"""
	if minimap:
		minimap.remove_ping_marker(self)
	if large_map:
		large_map.remove_ping_marker(self)
