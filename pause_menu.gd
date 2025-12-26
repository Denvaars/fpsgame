##############################################################################
# Pause Menu
# In-game pause menu with access to gunsmith, loadout, and settings
##############################################################################

extends Control

# Panel references
var loadout_panel: Panel
var settings_panel: Panel

# UI References
var background: ColorRect
var loadout_button: Button
var settings_button: Button
var resume_button: Button
var quit_button: Button
var content_area: PanelContainer

enum PanelType { LOADOUT, SETTINGS }
var current_panel: PanelType = PanelType.LOADOUT

func _ready():
	# Start with mouse filter as ignore (will be changed when menu opens)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Start hidden
	visible = false

	# Disable processing when not visible
	set_process(false)
	set_physics_process(false)

	_create_ui()
	_create_panels()
	_connect_signals()

	print("PauseMenu initialized - visible: ", visible)

##############################################################################
# UI CREATION
##############################################################################

func _create_ui():
	"""Create the pause menu UI structure"""
	# Semi-transparent background overlay (light blur effect)
	background = ColorRect.new()
	background.color = Color(0, 0, 0, 0.3)  # Light semi-transparent overlay (was 0.7)
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	background.mouse_filter = Control.MOUSE_FILTER_STOP  # Block clicks to game
	background.z_index = -1  # Render behind other UI elements
	background.visible = false  # Start hidden
	add_child(background)

	# Main container (centered)
	var main_vbox = VBoxContainer.new()
	main_vbox.anchor_left = 0.5
	main_vbox.anchor_top = 0.5
	main_vbox.anchor_right = 0.5
	main_vbox.anchor_bottom = 0.5
	main_vbox.offset_left = -400
	main_vbox.offset_top = -300
	main_vbox.offset_right = 400
	main_vbox.offset_bottom = 300
	main_vbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	main_vbox.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(main_vbox)

	# Title
	var title = Label.new()
	title.text = "PAUSED"
	title.add_theme_font_size_override("font_size", 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_vbox.add_child(title)

	main_vbox.add_child(HSeparator.new())

	# Navigation buttons
	var nav_hbox = HBoxContainer.new()
	nav_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	main_vbox.add_child(nav_hbox)

	loadout_button = Button.new()
	loadout_button.text = "LOADOUT"
	loadout_button.custom_minimum_size = Vector2(150, 40)
	nav_hbox.add_child(loadout_button)

	settings_button = Button.new()
	settings_button.text = "SETTINGS"
	settings_button.custom_minimum_size = Vector2(150, 40)
	nav_hbox.add_child(settings_button)

	main_vbox.add_child(HSeparator.new())

	# Content area for panels
	content_area = PanelContainer.new()
	content_area.custom_minimum_size = Vector2(780, 480)
	content_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(content_area)

	main_vbox.add_child(HSeparator.new())

	# Bottom buttons
	var bottom_hbox = HBoxContainer.new()
	bottom_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	main_vbox.add_child(bottom_hbox)

	resume_button = Button.new()
	resume_button.text = "RESUME (ESC)"
	resume_button.custom_minimum_size = Vector2(200, 50)
	bottom_hbox.add_child(resume_button)

	bottom_hbox.add_child(Control.new())  # Spacer
	bottom_hbox.get_child(bottom_hbox.get_child_count() - 1).custom_minimum_size = Vector2(50, 0)

	quit_button = Button.new()
	quit_button.text = "QUIT TO MENU"
	quit_button.custom_minimum_size = Vector2(200, 50)
	bottom_hbox.add_child(quit_button)

func _create_panels():
	"""Instance the loadout and settings panels"""
	# Load and instance unified loadout menu
	var loadout_scene = load("res://unified_loadout_menu.tscn")
	if loadout_scene:
		loadout_panel = loadout_scene.instantiate()
		loadout_panel.visible = false
		content_area.add_child(loadout_panel)
		print("Unified loadout panel loaded")

	# Load and instance settings panel
	var settings_scene = load("res://settings_panel.tscn")
	if settings_scene:
		settings_panel = settings_scene.instantiate()
		settings_panel.visible = false
		content_area.add_child(settings_panel)
		print("Settings panel loaded")

func _connect_signals():
	"""Connect button signals"""
	loadout_button.pressed.connect(_on_loadout_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	resume_button.pressed.connect(_on_resume_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

##############################################################################
# PANEL SWITCHING
##############################################################################

func hide_all_panels():
	"""Hide all panels"""
	if loadout_panel:
		loadout_panel.visible = false
	if settings_panel:
		settings_panel.visible = false

func show_loadout():
	"""Show loadout panel"""
	hide_all_panels()
	if loadout_panel:
		loadout_panel.visible = true
		# Refresh loadout display
		if loadout_panel.has_method("refresh_display"):
			loadout_panel.refresh_display()
	current_panel = PanelType.LOADOUT
	_update_button_states()

func show_settings():
	"""Show settings panel"""
	hide_all_panels()
	if settings_panel:
		settings_panel.visible = true
	current_panel = PanelType.SETTINGS
	_update_button_states()

func _update_button_states():
	"""Update button appearance based on active panel"""
	# Reset all buttons
	loadout_button.disabled = false
	settings_button.disabled = false

	# Disable the current panel's button
	match current_panel:
		PanelType.LOADOUT:
			loadout_button.disabled = true
		PanelType.SETTINGS:
			settings_button.disabled = true

##############################################################################
# MENU OPEN/CLOSE
##############################################################################

func open_menu():
	"""Open the pause menu"""
	visible = true
	if background:
		background.visible = true

	mouse_filter = Control.MOUSE_FILTER_STOP  # Block clicks to game
	show_loadout()  # Default to loadout panel
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	print("Pause menu opened")

func close_menu():
	"""Close the pause menu"""
	visible = false
	if background:
		background.visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # Don't block when hidden

	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# Debug: Verify menu is hidden
	print("Pause menu closed - visible: ", visible, " background.visible: ", background.visible if background else "null")

##############################################################################
# SIGNAL HANDLERS
##############################################################################

func _on_loadout_pressed():
	"""Loadout button pressed"""
	show_loadout()

func _on_settings_pressed():
	"""Settings button pressed"""
	show_settings()

func _on_resume_pressed():
	"""Resume button pressed"""
	close_menu()

func _on_quit_pressed():
	"""Quit to menu button pressed"""
	close_menu()

	# Disconnect from multiplayer if connected
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
		print("Disconnected from multiplayer")

	# Return to main menu
	get_tree().change_scene_to_file("res://network_menu.tscn")
