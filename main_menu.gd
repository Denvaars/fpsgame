##############################################################################
# Main Menu Controller
##############################################################################

extends Control

# Tab references
@onready var tab_container = $TabContainer
@onready var multiplayer_tab = $TabContainer/Multiplayer
@onready var loadout_tab = $TabContainer/Loadout
@onready var settings_tab = $TabContainer/Settings

func _ready():
	# Set default tab
	tab_container.current_tab = 0

	# Connect tab changed signal if needed
	tab_container.tab_changed.connect(_on_tab_changed)

func _on_tab_changed(tab_index: int):
	match tab_index:
		0:  # Multiplayer
			print("Switched to Multiplayer tab")
		1:  # Loadout (Unified)
			print("Switched to Loadout tab")
			if loadout_tab and loadout_tab.has_method("refresh_display"):
				loadout_tab.refresh_display()
		2:  # Settings
			print("Switched to Settings tab")
