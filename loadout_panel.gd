##############################################################################
# Loadout Panel Controller
# Handles weapon and ability selection for loadout
##############################################################################

extends Panel

# Weapon slot references
@onready var weapon_slot_1 = $VBoxContainer/WeaponsSection/Slot1/WeaponDropdown
@onready var weapon_slot_2 = $VBoxContainer/WeaponsSection/Slot2/WeaponDropdown
@onready var weapon_slot_3 = $VBoxContainer/WeaponsSection/Slot3/WeaponDropdown

# Ability references
@onready var tactical_option = $VBoxContainer/AbilitiesSection/Tactical/TacticalDropdown
@onready var movement_option = $VBoxContainer/AbilitiesSection/Movement/MovementDropdown

# Armor vest reference
@onready var armor_vest_option = $VBoxContainer/ArmorSection/ArmorVest/ArmorVestDropdown

func _ready():
	_populate_loadout_ui()
	_connect_signals()

func _populate_loadout_ui():
	"""Initialize loadout UI with current loadout"""
	# Populate weapon dropdowns (Primary and Secondary can use any primary weapon)
	_populate_weapon_option(weapon_slot_1, LoadoutManager.ALL_PRIMARY_WEAPONS, 1)
	_populate_weapon_option(weapon_slot_2, LoadoutManager.ALL_PRIMARY_WEAPONS, 2)
	_populate_weapon_option(weapon_slot_3, LoadoutManager.SIDEARM_WEAPONS, 3)

	# Populate ability dropdowns
	_populate_ability_option(tactical_option, LoadoutManager.TACTICAL_ABILITIES, true)
	_populate_ability_option(movement_option, LoadoutManager.MOVEMENT_ABILITIES, false)

	# Populate armor vest dropdown
	_populate_armor_vest_option()

func _connect_signals():
	"""Connect change signals"""
	weapon_slot_1.item_selected.connect(_on_weapon_slot_1_changed)
	weapon_slot_2.item_selected.connect(_on_weapon_slot_2_changed)
	weapon_slot_3.item_selected.connect(_on_weapon_slot_3_changed)
	tactical_option.item_selected.connect(_on_tactical_changed)
	movement_option.item_selected.connect(_on_movement_changed)
	armor_vest_option.item_selected.connect(_on_armor_vest_changed)

func _populate_weapon_option(option_button: OptionButton, weapons: Array, slot: int):
	"""Populate weapon option button with available weapons"""
	option_button.clear()

	var current_weapon = LoadoutManager.get_weapon_for_slot(slot)
	var selected_index = 0

	for i in range(weapons.size()):
		var weapon = weapons[i]
		option_button.add_item(weapon)

		if weapon == current_weapon:
			selected_index = i

	option_button.select(selected_index)

func _populate_ability_option(option_button: OptionButton, abilities: Array, is_tactical: bool):
	"""Populate ability option button with available abilities"""
	option_button.clear()

	var current_ability = LoadoutManager.current_loadout.tactical_ability if is_tactical else LoadoutManager.current_loadout.movement_ability
	var selected_index = 0

	for i in range(abilities.size()):
		var ability = abilities[i]
		option_button.add_item(ability)

		if ability == current_ability:
			selected_index = i

	option_button.select(selected_index)

func _on_weapon_slot_1_changed(index: int):
	var weapon = weapon_slot_1.get_item_text(index)
	LoadoutManager.set_weapon(1, weapon)
	print("Set slot 1 to: ", weapon)

func _on_weapon_slot_2_changed(index: int):
	var weapon = weapon_slot_2.get_item_text(index)
	LoadoutManager.set_weapon(2, weapon)
	print("Set slot 2 to: ", weapon)

func _on_weapon_slot_3_changed(index: int):
	var weapon = weapon_slot_3.get_item_text(index)
	LoadoutManager.set_weapon(3, weapon)
	print("Set slot 3 to: ", weapon)

func _on_tactical_changed(index: int):
	var ability = tactical_option.get_item_text(index)
	LoadoutManager.set_tactical_ability(ability)
	print("Set tactical ability to: ", ability)

func _on_movement_changed(index: int):
	var ability = movement_option.get_item_text(index)
	LoadoutManager.set_movement_ability(ability)
	print("Set movement ability to: ", ability)

func _populate_armor_vest_option():
	"""Populate armor vest option button"""
	armor_vest_option.clear()

	var current_vest = LoadoutManager.get_armor_vest()
	var selected_index = 0

	var vest_display_names = {
		"light": "Light (3 plates, +15% speed)",
		"standard": "Standard (4 plates, normal speed)",
		"heavy": "Heavy (5 plates, -15% speed)"
	}

	for i in range(LoadoutManager.ARMOR_VESTS.size()):
		var vest = LoadoutManager.ARMOR_VESTS[i]
		var display_name = vest_display_names.get(vest, vest.capitalize())
		armor_vest_option.add_item(display_name)
		armor_vest_option.set_item_metadata(i, vest)

		if vest == current_vest:
			selected_index = i

	armor_vest_option.select(selected_index)

func _on_armor_vest_changed(index: int):
	var vest = armor_vest_option.get_item_metadata(index)
	LoadoutManager.set_armor_vest(vest)
	print("Set armor vest to: ", vest)
