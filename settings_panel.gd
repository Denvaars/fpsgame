##############################################################################
# Settings Panel
# UI for adjusting game settings
##############################################################################

extends Panel

# UI References
@onready var mouse_sensitivity_slider: HSlider
@onready var mouse_sensitivity_label: Label
@onready var master_volume_slider: HSlider
@onready var master_volume_label: Label
@onready var fov_slider: HSlider
@onready var fov_label: Label
@onready var display_mode_option: OptionButton

func _ready():
	_setup_ui()
	_connect_signals()
	_load_current_settings()

##############################################################################
# UI SETUP
##############################################################################

func _setup_ui():
	"""Create UI elements dynamically"""
	# Create main container
	var vbox = VBoxContainer.new()
	vbox.anchor_right = 1.0
	vbox.anchor_bottom = 1.0
	vbox.offset_left = 20
	vbox.offset_top = 20
	vbox.offset_right = -20
	vbox.offset_bottom = -20
	add_child(vbox)

	# Title
	var title = Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_size_override("font_size", 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	# Separator
	var sep1 = HSeparator.new()
	vbox.add_child(sep1)

	# Scroll container for settings
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 400)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var settings_vbox = VBoxContainer.new()
	scroll.add_child(settings_vbox)

	# Mouse Sensitivity
	mouse_sensitivity_label = Label.new()
	mouse_sensitivity_label.text = "Mouse Sensitivity: 0.003"
	settings_vbox.add_child(mouse_sensitivity_label)

	mouse_sensitivity_slider = HSlider.new()
	mouse_sensitivity_slider.min_value = 0.001
	mouse_sensitivity_slider.max_value = 0.01
	mouse_sensitivity_slider.step = 0.0001
	mouse_sensitivity_slider.value = 0.003
	settings_vbox.add_child(mouse_sensitivity_slider)

	settings_vbox.add_child(HSeparator.new())

	# Master Volume
	master_volume_label = Label.new()
	master_volume_label.text = "Master Volume: 100%"
	settings_vbox.add_child(master_volume_label)

	master_volume_slider = HSlider.new()
	master_volume_slider.min_value = 0.0
	master_volume_slider.max_value = 1.0
	master_volume_slider.step = 0.01
	master_volume_slider.value = 1.0
	settings_vbox.add_child(master_volume_slider)

	settings_vbox.add_child(HSeparator.new())

	# FOV
	fov_label = Label.new()
	fov_label.text = "Field of View: 75"
	settings_vbox.add_child(fov_label)

	fov_slider = HSlider.new()
	fov_slider.min_value = 60.0
	fov_slider.max_value = 110.0
	fov_slider.step = 1.0
	fov_slider.value = 75.0
	settings_vbox.add_child(fov_slider)

	settings_vbox.add_child(HSeparator.new())

	# Display Mode
	var display_label = Label.new()
	display_label.text = "Display Mode:"
	settings_vbox.add_child(display_label)

	display_mode_option = OptionButton.new()
	display_mode_option.add_item("Windowed")
	display_mode_option.add_item("Fullscreen")
	display_mode_option.add_item("Borderless")
	display_mode_option.selected = 0
	settings_vbox.add_child(display_mode_option)

func _connect_signals():
	"""Connect UI signals to handlers"""
	mouse_sensitivity_slider.value_changed.connect(_on_mouse_sensitivity_changed)
	master_volume_slider.value_changed.connect(_on_master_volume_changed)
	fov_slider.value_changed.connect(_on_fov_changed)
	display_mode_option.item_selected.connect(_on_display_mode_changed)

##############################################################################
# SETTINGS LOAD/UPDATE
##############################################################################

func _load_current_settings():
	"""Load current settings from SettingsManager"""
	mouse_sensitivity_slider.value = SettingsManager.get_setting("mouse_sensitivity")
	master_volume_slider.value = SettingsManager.get_setting("master_volume")
	fov_slider.value = SettingsManager.get_setting("fov")

	# Set display mode
	var display_mode = SettingsManager.get_setting("display_mode")
	match display_mode:
		"windowed":
			display_mode_option.selected = 0
		"fullscreen":
			display_mode_option.selected = 1
		"borderless":
			display_mode_option.selected = 2

	_update_labels()

func _update_labels():
	"""Update slider value labels"""
	mouse_sensitivity_label.text = "Mouse Sensitivity: %.4f" % mouse_sensitivity_slider.value
	master_volume_label.text = "Master Volume: %d%%" % (master_volume_slider.value * 100)
	fov_label.text = "Field of View: %d" % fov_slider.value

##############################################################################
# SIGNAL HANDLERS
##############################################################################

func _on_mouse_sensitivity_changed(value: float):
	"""Mouse sensitivity slider changed"""
	SettingsManager.set_setting("mouse_sensitivity", value)
	_update_labels()

	# Update player's mouse sensitivity if they're in-game
	_update_player_sensitivity()

func _on_master_volume_changed(value: float):
	"""Master volume slider changed"""
	SettingsManager.set_setting("master_volume", value)
	_update_labels()

func _on_fov_changed(value: float):
	"""FOV slider changed"""
	SettingsManager.set_setting("fov", value)
	_update_labels()

	# Update player's FOV if they're in-game
	_update_player_fov()

func _on_display_mode_changed(index: int):
	"""Display mode dropdown changed"""
	var mode = ""
	match index:
		0: mode = "windowed"
		1: mode = "fullscreen"
		2: mode = "borderless"

	SettingsManager.set_setting("display_mode", mode)

##############################################################################
# PLAYER UPDATES
##############################################################################

func _update_player_sensitivity():
	"""Update player's mouse sensitivity in real-time"""
	# Find the local player in the scene tree
	var players = get_tree().get_nodes_in_group("players")
	for player in players:
		if player.has_method("is_local_player") and player.is_local_player:
			player.mouse_sensitivity = SettingsManager.get_setting("mouse_sensitivity")
			break

func _update_player_fov():
	"""Update player's FOV in real-time"""
	# Find the local player in the scene tree
	var players = get_tree().get_nodes_in_group("players")
	for player in players:
		if player.has_method("is_local_player") and player.is_local_player:
			if player.has_node("Camera3D"):
				player.get_node("Camera3D").fov = SettingsManager.get_setting("fov")
			break
