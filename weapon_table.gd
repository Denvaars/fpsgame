##############################################################################
# Weapon Table
#
# Interactable table that allows players to swap weapons
# Shows all available weapons and lets player choose which to equip
##############################################################################

extends StaticBody3D

@onready var interaction_area = $InteractionArea
@onready var label = $Label3D

var player_in_range = false
var current_player = null

func _ready():
	# Connect interaction area signals
	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)

	# Hide label initially
	label.visible = false

func _process(_delta):
	# Show/hide label based on player proximity
	if player_in_range:
		label.visible = true

		# Check for interact input
		if Input.is_action_just_pressed("pickup_weapon"):  # E key
			_interact_with_table()
	else:
		label.visible = false

func _on_body_entered(body):
	"""Player entered interaction range"""
	if body.name == "Player":
		player_in_range = true
		current_player = body

func _on_body_exited(body):
	"""Player left interaction range"""
	if body.name == "Player":
		player_in_range = false
		current_player = null

func _interact_with_table():
	"""Open weapon selection menu for player"""
	if current_player and current_player.has_method("open_weapon_table_menu"):
		current_player.open_weapon_table_menu()
