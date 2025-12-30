##############################################################################
# Unified Loadout Menu Controller
# Combines loadout management with weapon customization
##############################################################################

extends Panel

#region NODE REFERENCES
# Loadout Sidebar
@onready var new_loadout_button = $MainLayout/LoadoutSidebar/NewButton
@onready var rename_loadout_button = $MainLayout/LoadoutSidebar/RenameButton
@onready var delete_loadout_button = $MainLayout/LoadoutSidebar/DeleteButton
@onready var loadout_list_container = $MainLayout/LoadoutSidebar/LoadoutListScroll/LoadoutListContainer

# Weapon Slots
@onready var slot1_button = $MainLayout/CustomizationPanel/VBoxContainer/SlotButtons/Slot1Button
@onready var slot2_button = $MainLayout/CustomizationPanel/VBoxContainer/SlotButtons/Slot2Button
@onready var slot3_button = $MainLayout/CustomizationPanel/VBoxContainer/SlotButtons/Slot3Button
@onready var slot4_button = $MainLayout/CustomizationPanel/VBoxContainer/SlotButtons/Slot4Button
@onready var weapon_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/WeaponDropdownSection/WeaponDropdown

# Attachment Dropdowns - Left Column
@onready var muzzle_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/MainContentLayout/AttachmentsSection/AttachmentLayout/LeftColumn/MuzzleSlot
@onready var barrel_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/MainContentLayout/AttachmentsSection/AttachmentLayout/LeftColumn/BarrelSlot
@onready var optic_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/MainContentLayout/AttachmentsSection/AttachmentLayout/LeftColumn/OpticSlot
@onready var stock_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/MainContentLayout/AttachmentsSection/AttachmentLayout/LeftColumn/StockSlot
@onready var rail_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/MainContentLayout/AttachmentsSection/AttachmentLayout/LeftColumn/RailSlot
@onready var rear_grip_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/MainContentLayout/AttachmentsSection/AttachmentLayout/LeftColumn/RearGripSlot

# Attachment Dropdowns - Right Column
@onready var foregrip_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/MainContentLayout/AttachmentsSection/AttachmentLayout/RightColumn/ForegripSlot
@onready var underbarrel_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/MainContentLayout/AttachmentsSection/AttachmentLayout/RightColumn/UnderbarrelSlot
@onready var magazine_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/MainContentLayout/AttachmentsSection/AttachmentLayout/RightColumn/MagazineSlot
@onready var hopup_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/MainContentLayout/AttachmentsSection/AttachmentLayout/RightColumn/HopUpSlot
@onready var ammo_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/MainContentLayout/AttachmentsSection/AttachmentLayout/RightColumn/AmmoSlot

# Bolt dropdown (created dynamically for shotguns)
var bolt_dropdown: OptionButton = null

# Abilities & Armor
@onready var tactical_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/TacticalSection/TacticalDropdown
@onready var lethal_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/LethalSection/LethalDropdown
@onready var movement_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/MovementSection/MovementDropdown
@onready var armor_vest_dropdown = $MainLayout/CustomizationPanel/VBoxContainer/ArmorSection/ArmorVestDropdown

# Stats Display
@onready var stats_container = $MainLayout/RightPanel/StatsPanel/StatsContainer
@onready var stats_left_column = $MainLayout/RightPanel/StatsPanel/StatsContainer/LeftColumn
@onready var stats_right_column = $MainLayout/RightPanel/StatsPanel/StatsContainer/RightColumn

# Cosmetics (created dynamically)
var cosmetics_panel: VBoxContainer
var material_scroll: ScrollContainer
var primary_material_grid: GridContainer
var secondary_material_grid: GridContainer
var emissive_material_grid: GridContainer
var current_material_section: String = "primary"

# 3D Preview
var preview_viewport: SubViewport
var preview_camera: Camera3D
var preview_weapon: Node3D
var preview_container: SubViewportContainer
var preview_rotation: float = 0.0
#endregion

#region STATE
var current_loadout_id: int = -1
var current_weapon_slot: int = 1
var current_config: WeaponConfig = null
var selected_loadout_button: Button = null
#endregion

##############################################################################
# INITIALIZATION
##############################################################################

func _ready():
	_create_3d_preview()
	_create_cosmetics_panel()
	_create_bolt_dropdown()
	_connect_signals()
	_refresh_loadout_list()
	_load_first_loadout()

func _connect_signals():
	# Loadout management
	new_loadout_button.pressed.connect(_on_new_loadout_pressed)
	rename_loadout_button.pressed.connect(_on_rename_loadout_pressed)
	delete_loadout_button.pressed.connect(_on_delete_loadout_pressed)

	# Weapon slots
	slot1_button.pressed.connect(_on_slot_selected.bind(1))
	slot2_button.pressed.connect(_on_slot_selected.bind(2))
	slot3_button.pressed.connect(_on_slot_selected.bind(3))
	slot4_button.pressed.connect(_on_slot_selected.bind(4))

	# Weapon selection
	weapon_dropdown.item_selected.connect(_on_weapon_changed)

	# Attachments
	if muzzle_dropdown:
		muzzle_dropdown.item_selected.connect(_on_attachment_changed.bind("muzzle", muzzle_dropdown))
	if ammo_dropdown:
		ammo_dropdown.item_selected.connect(_on_attachment_changed.bind("ammo_type", ammo_dropdown))
	if hopup_dropdown:
		hopup_dropdown.item_selected.connect(_on_attachment_changed.bind("hop_up", hopup_dropdown))
	if optic_dropdown:
		optic_dropdown.item_selected.connect(_on_attachment_changed.bind("optic", optic_dropdown))
	if stock_dropdown:
		stock_dropdown.item_selected.connect(_on_attachment_changed.bind("stock", stock_dropdown))
	if magazine_dropdown:
		magazine_dropdown.item_selected.connect(_on_attachment_changed.bind("magazine", magazine_dropdown))
	if underbarrel_dropdown:
		underbarrel_dropdown.item_selected.connect(_on_attachment_changed.bind("underbarrel", underbarrel_dropdown))
	if rear_grip_dropdown:
		rear_grip_dropdown.item_selected.connect(_on_attachment_changed.bind("rear_grip", rear_grip_dropdown))
	if barrel_dropdown:
		barrel_dropdown.item_selected.connect(_on_attachment_changed.bind("barrel", barrel_dropdown))
	if rail_dropdown:
		rail_dropdown.item_selected.connect(_on_attachment_changed.bind("rail", rail_dropdown))
	if foregrip_dropdown:
		foregrip_dropdown.item_selected.connect(_on_attachment_changed.bind("foregrip", foregrip_dropdown))

	# Abilities & Armor
	tactical_dropdown.item_selected.connect(_on_tactical_changed)
	lethal_dropdown.item_selected.connect(_on_lethal_changed)
	movement_dropdown.item_selected.connect(_on_movement_changed)
	armor_vest_dropdown.item_selected.connect(_on_armor_vest_changed)

func _process(delta):
	# Rotate weapon preview
	if preview_weapon:
		preview_rotation += delta * 30.0
		preview_weapon.rotation_degrees.y = preview_rotation

##############################################################################
# LOADOUT MANAGEMENT
##############################################################################

func _refresh_loadout_list():
	"""Rebuild the loadout list sidebar"""
	# Clear existing buttons
	for child in loadout_list_container.get_children():
		child.queue_free()

	# Get all loadouts
	var all_loadouts = LoadoutManager.get_all_loadouts()

	# Create button for each loadout
	for loadout in all_loadouts:
		var btn = Button.new()
		btn.text = loadout.get("name", "Unnamed")
		btn.toggle_mode = true
		btn.custom_minimum_size = Vector2(0, 40)
		btn.pressed.connect(_on_loadout_selected.bind(loadout.get("id", -1)))

		# Add right-click context menu
		btn.gui_input.connect(_on_loadout_button_input.bind(loadout.get("id", -1)))

		loadout_list_container.add_child(btn)

		# Select active loadout
		if loadout.get("id") == current_loadout_id:
			btn.button_pressed = true
			selected_loadout_button = btn

func _on_loadout_button_input(event: InputEvent, loadout_id: int):
	"""Handle right-click on loadout button"""
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_show_loadout_context_menu(loadout_id, event.global_position)

func _show_loadout_context_menu(loadout_id: int, position: Vector2):
	"""Show right-click context menu for loadout"""
	var popup = PopupMenu.new()
	popup.add_item("Rename", 0)
	popup.add_item("Delete", 1)

	# Connect to handle selection
	popup.id_pressed.connect(func(id):
		match id:
			0:  # Rename
				_rename_loadout_by_id(loadout_id)
			1:  # Delete
				_delete_loadout_by_id(loadout_id)
		popup.queue_free()
	)

	# Add to scene and show
	add_child(popup)
	popup.position = position
	popup.popup()

func _rename_loadout_by_id(loadout_id: int):
	"""Rename a loadout by ID (called from context menu)"""
	var dialog = AcceptDialog.new()
	dialog.title = "Rename Loadout"
	dialog.dialog_text = "Enter new name:"

	var line_edit = LineEdit.new()
	line_edit.placeholder_text = "Loadout Name"

	var current_loadout = LoadoutManager.get_loadout_by_id(loadout_id)
	line_edit.text = current_loadout.get("name", "")
	dialog.add_child(line_edit)

	dialog.confirmed.connect(func():
		var name = line_edit.text.strip_edges()
		if not name.is_empty():
			LoadoutManager.rename_loadout(loadout_id, name)
			_refresh_loadout_list()
			_update_loadout_button_states()
		dialog.queue_free()
	)

	dialog.canceled.connect(func():
		dialog.queue_free()
	)

	add_child(dialog)
	dialog.popup_centered(Vector2(400, 150))
	line_edit.grab_focus()

func _delete_loadout_by_id(loadout_id: int):
	"""Delete a loadout by ID (called from context menu)"""
	var all_loadouts = LoadoutManager.get_all_loadouts()
	if all_loadouts.size() <= 1:
		var warning = AcceptDialog.new()
		warning.dialog_text = "Cannot delete the last loadout!"
		add_child(warning)
		warning.popup_centered()
		warning.confirmed.connect(func(): warning.queue_free())
		return

	var dialog = ConfirmationDialog.new()
	var loadout = LoadoutManager.get_loadout_by_id(loadout_id)
	dialog.dialog_text = "Delete '%s'?" % loadout.get("name", "this loadout")

	dialog.confirmed.connect(func():
		LoadoutManager.delete_loadout(loadout_id)
		_refresh_loadout_list()
		# If we deleted the current loadout, switch to first one
		if loadout_id == current_loadout_id:
			_load_first_loadout()
		dialog.queue_free()
	)

	dialog.canceled.connect(func():
		dialog.queue_free()
	)

	add_child(dialog)
	dialog.popup_centered()

func _load_first_loadout():
	"""Load the first available loadout"""
	var all_loadouts = LoadoutManager.get_all_loadouts()
	if all_loadouts.size() > 0:
		var first_loadout = all_loadouts[0]
		_on_loadout_selected(first_loadout.get("id", 1))

func _on_loadout_selected(loadout_id: int):
	"""Switch to a different loadout"""
	current_loadout_id = loadout_id
	LoadoutManager.set_active_loadout(loadout_id)
	_update_loadout_button_states()
	_load_weapon_slot(current_weapon_slot)
	_populate_abilities_and_armor()
	print("Switched to loadout ID: ", loadout_id)

func _update_loadout_button_states():
	"""Update which loadout button is selected"""
	for btn in loadout_list_container.get_children():
		if btn is Button:
			btn.button_pressed = false

	# Find and select the active loadout button
	var all_loadouts = LoadoutManager.get_all_loadouts()
	for i in range(all_loadouts.size()):
		if all_loadouts[i].get("id") == current_loadout_id:
			var children = loadout_list_container.get_children()
			if i < children.size() and children[i] is Button:
				children[i].button_pressed = true
				selected_loadout_button = children[i]
				break

func _on_new_loadout_pressed():
	"""Create a new loadout"""
	var dialog = AcceptDialog.new()
	dialog.title = "New Loadout"
	dialog.dialog_text = "Enter loadout name:"

	var line_edit = LineEdit.new()
	line_edit.placeholder_text = "Loadout Name"
	line_edit.text = "Loadout " + str(LoadoutManager.get_all_loadouts().size() + 1)
	dialog.add_child(line_edit)

	dialog.confirmed.connect(func():
		var name = line_edit.text.strip_edges()
		if name.is_empty():
			name = "Loadout " + str(LoadoutManager.get_all_loadouts().size() + 1)
		var new_id = LoadoutManager.create_loadout(name)
		_refresh_loadout_list()
		_on_loadout_selected(new_id)
		dialog.queue_free()
	)

	dialog.canceled.connect(func():
		dialog.queue_free()
	)

	add_child(dialog)
	dialog.popup_centered(Vector2(400, 150))
	line_edit.grab_focus()

func _on_rename_loadout_pressed():
	"""Rename the current loadout"""
	if current_loadout_id < 0:
		return

	var dialog = AcceptDialog.new()
	dialog.title = "Rename Loadout"
	dialog.dialog_text = "Enter new name:"

	var line_edit = LineEdit.new()
	line_edit.placeholder_text = "Loadout Name"

	# Get current name
	var current_loadout = LoadoutManager.get_loadout_by_id(current_loadout_id)
	line_edit.text = current_loadout.get("name", "")
	dialog.add_child(line_edit)

	dialog.confirmed.connect(func():
		var name = line_edit.text.strip_edges()
		if not name.is_empty():
			LoadoutManager.rename_loadout(current_loadout_id, name)
			_refresh_loadout_list()
			_update_loadout_button_states()
		dialog.queue_free()
	)

	dialog.canceled.connect(func():
		dialog.queue_free()
	)

	add_child(dialog)
	dialog.popup_centered(Vector2(400, 150))
	line_edit.grab_focus()

func _on_delete_loadout_pressed():
	"""Delete the current loadout"""
	if current_loadout_id < 0:
		return

	var all_loadouts = LoadoutManager.get_all_loadouts()
	if all_loadouts.size() <= 1:
		var warning = AcceptDialog.new()
		warning.dialog_text = "Cannot delete the last loadout!"
		add_child(warning)
		warning.popup_centered()
		warning.confirmed.connect(func(): warning.queue_free())
		return

	var dialog = ConfirmationDialog.new()
	dialog.dialog_text = "Are you sure you want to delete this loadout?"

	dialog.confirmed.connect(func():
		LoadoutManager.delete_loadout(current_loadout_id)
		_refresh_loadout_list()
		_load_first_loadout()
		dialog.queue_free()
	)

	dialog.canceled.connect(func():
		dialog.queue_free()
	)

	add_child(dialog)
	dialog.popup_centered()

##############################################################################
# WEAPON SLOT MANAGEMENT
##############################################################################

func _on_slot_selected(slot: int):
	"""Switch to a different weapon slot"""
	current_weapon_slot = slot
	_update_slot_button_states()
	_load_weapon_slot(slot)
	print("Selected weapon slot: ", slot)

func _update_slot_button_states():
	"""Update which slot button is pressed"""
	slot1_button.disabled = (current_weapon_slot == 1)
	slot2_button.disabled = (current_weapon_slot == 2)
	slot3_button.disabled = (current_weapon_slot == 3)
	slot4_button.disabled = (current_weapon_slot == 4)

func _load_weapon_slot(slot: int):
	"""Load weapon configuration for the selected slot"""
	print("Loading weapon slot ", slot)

	# Get weapon name and config from LoadoutManager
	var weapon_name = LoadoutManager.get_weapon_for_slot(slot)
	var attachment_config = LoadoutManager.get_attachment_config(slot)

	# Populate weapon dropdown
	_populate_weapon_dropdown(slot)

	# Create weapon config
	current_config = WeaponDefaults.create_default_config(weapon_name)
	if current_config:
		# Merge loadout attachments with defaults (loadout overrides defaults)
		for slot_name in attachment_config:
			current_config.equipped_attachments[slot_name] = attachment_config[slot_name]

		# Load materials
		var primary_mat = LoadoutManager.get_material(slot, "primary")
		var secondary_mat = LoadoutManager.get_material(slot, "secondary")
		var emissive_mat = LoadoutManager.get_material(slot, "emissive")

		# Convert old Color values to material IDs if needed
		if primary_mat is Color:
			current_config.primary_material = _color_to_material_id(primary_mat)
		else:
			current_config.primary_material = primary_mat

		if secondary_mat is Color:
			current_config.secondary_material = _color_to_material_id(secondary_mat)
		else:
			current_config.secondary_material = secondary_mat

		if emissive_mat is Color:
			current_config.emissive_material = _color_to_material_id(emissive_mat)
		else:
			current_config.emissive_material = emissive_mat

		# Populate attachment dropdowns
		_populate_all_attachment_dropdowns()

		# Update cosmetics display
		_update_selection_label()

		# Update stats
		_update_stats_display()

		# Update 3D preview
		_update_weapon_preview()

		print("Loaded ", weapon_name, " with ", attachment_config.size(), " attachments")

func _populate_weapon_dropdown(slot: int):
	"""Populate weapon dropdown based on slot"""
	weapon_dropdown.clear()

	var current_weapon = LoadoutManager.get_weapon_for_slot(slot)
	var selected_index = 0

	# Determine available weapons based on slot
	var weapons
	if slot < 3:
		weapons = LoadoutManager.ALL_PRIMARY_WEAPONS
	elif slot == 3:
		weapons = LoadoutManager.SIDEARM_WEAPONS
	else:  # slot == 4
		weapons = LoadoutManager.MELEE_WEAPONS

	for i in range(weapons.size()):
		var weapon = weapons[i]
		weapon_dropdown.add_item(weapon)
		if weapon == current_weapon:
			selected_index = i

	weapon_dropdown.select(selected_index)

func _on_weapon_changed(index: int):
	"""Handle weapon selection change"""
	var weapon_name = weapon_dropdown.get_item_text(index)
	LoadoutManager.set_weapon(current_weapon_slot, weapon_name)

	# Reload the slot to show cleared attachments
	_load_weapon_slot(current_weapon_slot)
	print("Changed weapon to: ", weapon_name, " (attachments cleared)")

##############################################################################
# ATTACHMENT MANAGEMENT
##############################################################################

func _create_bolt_dropdown():
	"""Create bolt dropdown dynamically for weapons that use bolt instead of rail"""
	if not rail_dropdown:
		return

	bolt_dropdown = OptionButton.new()
	bolt_dropdown.name = "BoltSlot"

	var rail_parent = rail_dropdown.get_parent()
	if rail_parent:
		rail_parent.add_child(bolt_dropdown)
		rail_parent.move_child(bolt_dropdown, rail_dropdown.get_index())
		bolt_dropdown.visible = false
		bolt_dropdown.item_selected.connect(_on_attachment_changed.bind("bolt", bolt_dropdown))

func _populate_all_attachment_dropdowns():
	"""Populate all attachment dropdowns based on weapon config"""
	var allowed_slots: Array = []
	if current_config:
		allowed_slots = current_config.get_allowed_attachment_slots()

	var slot_dropdowns = {
		"muzzle": muzzle_dropdown,
		"ammo_type": ammo_dropdown,
		"hop_up": hopup_dropdown,
		"optic": optic_dropdown,
		"stock": stock_dropdown,
		"magazine": magazine_dropdown,
		"underbarrel": underbarrel_dropdown,
		"rear_grip": rear_grip_dropdown,
		"barrel": barrel_dropdown,
		"rail": rail_dropdown,
		"foregrip": foregrip_dropdown,
		"bolt": bolt_dropdown
	}

	for slot_name in slot_dropdowns.keys():
		var dropdown = slot_dropdowns[slot_name]
		if not dropdown:
			continue

		var is_allowed = allowed_slots.is_empty() or slot_name in allowed_slots

		if is_allowed:
			_populate_attachment_dropdown(dropdown, slot_name)
			dropdown.visible = true
			# Show/hide label too
			var label = dropdown.get_parent().get_node_or_null(dropdown.name.replace("Slot", "Label"))
			if label:
				label.visible = true
		else:
			dropdown.visible = false
			var label = dropdown.get_parent().get_node_or_null(dropdown.name.replace("Slot", "Label"))
			if label:
				label.visible = false

func _populate_attachment_dropdown(dropdown: OptionButton, slot_name: String):
	"""Populate a single attachment dropdown"""
	if not dropdown or not current_config:
		return

	dropdown.clear()
	# No longer add "None" option - all slots must have an attachment

	# Get all attachments for this slot
	var all_attachments = AttachmentDatabase.get_attachments_for_slot(slot_name)

	# Get weapon-specific allowed attachments for this slot
	var allowed_attachment_ids = current_config.get_allowed_attachments_for_slot(slot_name)

	# Filter attachments if weapon has restrictions for this slot
	var available_attachments = []
	if allowed_attachment_ids.is_empty():
		# No restrictions, all attachments allowed
		available_attachments = all_attachments
	else:
		# Filter to only allowed attachments
		for att in all_attachments:
			if att.attachment_id in allowed_attachment_ids:
				available_attachments.append(att)

	# Populate dropdown with available attachments
	for i in range(available_attachments.size()):
		var att = available_attachments[i]
		dropdown.add_item(att.attachment_name, i)
		dropdown.set_item_metadata(i, att.attachment_id)

	# Select current attachment
	var current_attachment_id = current_config.equipped_attachments.get(slot_name, "")
	if current_attachment_id.is_empty():
		# Should never happen now that all slots have defaults
		dropdown.select(0)
	else:
		for i in range(dropdown.item_count):
			if dropdown.get_item_metadata(i) == current_attachment_id:
				dropdown.select(i)
				break

func _on_attachment_changed(index: int, slot_name: String, dropdown: OptionButton):
	"""Handle attachment selection change"""
	if not dropdown or not current_config:
		return

	# Always get a valid attachment (no "None" option anymore)
	var attachment_id = dropdown.get_item_metadata(index)

	if attachment_id == null or attachment_id.is_empty():
		print("Error: Invalid attachment selected for ", slot_name)
		return

	# Update config
	current_config.equipped_attachments[slot_name] = attachment_id

	# Save to LoadoutManager
	LoadoutManager.set_attachment(current_weapon_slot, slot_name, attachment_id)

	# Update stats and preview
	_update_stats_display()
	_update_weapon_preview()

	print("Set attachment ", slot_name, " to: ", attachment_id)

##############################################################################
# ABILITIES & ARMOR
##############################################################################

func _populate_abilities_and_armor():
	"""Populate ability and armor dropdowns from current loadout"""
	# Tactical
	tactical_dropdown.clear()
	var current_tactical = LoadoutManager.current_loadout.get("tactical_ability", "Stim")
	var tactical_index = 0
	for i in range(LoadoutManager.TACTICAL_ABILITIES.size()):
		var ability = LoadoutManager.TACTICAL_ABILITIES[i]
		tactical_dropdown.add_item(ability)
		if ability == current_tactical:
			tactical_index = i
	tactical_dropdown.select(tactical_index)

	# Lethal
	lethal_dropdown.clear()
	var current_lethal = LoadoutManager.current_loadout.get("lethal_ability", "Grenade")
	var lethal_index = 0
	for i in range(LoadoutManager.LETHAL_ABILITIES.size()):
		var ability = LoadoutManager.LETHAL_ABILITIES[i]
		lethal_dropdown.add_item(ability)
		if ability == current_lethal:
			lethal_index = i
	lethal_dropdown.select(lethal_index)

	# Movement
	movement_dropdown.clear()
	var current_movement = LoadoutManager.current_loadout.get("movement_ability", "Double Jump")
	var movement_index = 0
	for i in range(LoadoutManager.MOVEMENT_ABILITIES.size()):
		var ability = LoadoutManager.MOVEMENT_ABILITIES[i]
		movement_dropdown.add_item(ability)
		if ability == current_movement:
			movement_index = i
	movement_dropdown.select(movement_index)

	# Armor
	armor_vest_dropdown.clear()
	var current_vest = LoadoutManager.get_armor_vest()
	var armor_index = 0
	var vest_display_names = {
		"light": "Light (3 plates, +15% speed)",
		"standard": "Standard (4 plates, normal speed)",
		"heavy": "Heavy (5 plates, -15% speed)"
	}
	for i in range(LoadoutManager.ARMOR_VESTS.size()):
		var vest = LoadoutManager.ARMOR_VESTS[i]
		var display_name = vest_display_names.get(vest, vest.capitalize())
		armor_vest_dropdown.add_item(display_name)
		armor_vest_dropdown.set_item_metadata(i, vest)
		if vest == current_vest:
			armor_index = i
	armor_vest_dropdown.select(armor_index)

func _on_tactical_changed(index: int):
	"""Handle tactical ability change"""
	var ability = tactical_dropdown.get_item_text(index)
	LoadoutManager.set_tactical_ability(ability)
	print("Set tactical ability to: ", ability)

func _on_lethal_changed(index: int):
	"""Handle lethal ability change"""
	var ability = lethal_dropdown.get_item_text(index)
	LoadoutManager.set_lethal_ability(ability)
	print("Set lethal ability to: ", ability)

func _on_movement_changed(index: int):
	"""Handle movement ability change"""
	var ability = movement_dropdown.get_item_text(index)
	LoadoutManager.set_movement_ability(ability)
	print("Set movement ability to: ", ability)

func _on_armor_vest_changed(index: int):
	"""Handle armor vest change"""
	var vest = armor_vest_dropdown.get_item_metadata(index)
	LoadoutManager.set_armor_vest(vest)
	print("Set armor vest to: ", vest)

##############################################################################
# 3D PREVIEW
##############################################################################

func _create_3d_preview():
	"""Create 3D weapon preview viewport"""
	# Find and replace the placeholder
	var placeholder = $MainLayout/RightPanel/PreviewPlaceholder
	if not placeholder:
		return

	# Create container
	preview_container = SubViewportContainer.new()
	preview_container.name = "WeaponPreviewContainer"
	preview_container.stretch = true
	preview_container.custom_minimum_size = Vector2(400, 400)

	# Replace placeholder
	var parent = placeholder.get_parent()
	var placeholder_index = placeholder.get_index()
	parent.remove_child(placeholder)
	parent.add_child(preview_container)
	parent.move_child(preview_container, placeholder_index)
	placeholder.queue_free()

	# Create viewport
	preview_viewport = SubViewport.new()
	preview_viewport.size = Vector2i(400, 400)
	preview_viewport.transparent_bg = true
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	preview_container.add_child(preview_viewport)

	# Create camera
	preview_camera = Camera3D.new()
	preview_camera.position = Vector3(0, 0, 3)
	preview_camera.look_at(Vector3.ZERO)
	preview_viewport.add_child(preview_camera)

	# Create directional light
	var light = DirectionalLight3D.new()
	light.position = Vector3(2, 3, 2)
	light.look_at(Vector3.ZERO)
	light.light_energy = 1.0
	preview_viewport.add_child(light)

	# Add ambient light
	var environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.1, 0.1, 0.1, 0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.3, 0.3, 0.3)
	environment.ambient_light_energy = 0.5
	var world_env = WorldEnvironment.new()
	world_env.environment = environment
	preview_viewport.add_child(world_env)

func _update_weapon_preview():
	"""Update the 3D weapon preview with current config"""
	if preview_weapon:
		preview_weapon.queue_free()
		preview_weapon = null

	if not current_config or not preview_viewport:
		return

	# Load base weapon scene
	var weapon_scene = load("res://base_weapon.tscn")
	if weapon_scene:
		preview_weapon = weapon_scene.instantiate()
		preview_viewport.add_child(preview_weapon)

		# Initialize with current config
		if preview_weapon.has_method("initialize"):
			preview_weapon.initialize(current_config)

		# Position weapon facing right by default
		preview_weapon.position = Vector3.ZERO
		preview_weapon.rotation_degrees = Vector3(-10, 45, 0)
		preview_rotation = 45.0

##############################################################################
# COSMETICS
##############################################################################

func _create_cosmetics_panel():
	"""Create the cosmetics customization panel with tabbed material selection"""
	# Find and replace placeholder
	var placeholder = $MainLayout/CustomizationPanel/VBoxContainer/MainContentLayout/CosmeticsSection/CosmeticsPlaceholder
	if not placeholder:
		return

	cosmetics_panel = VBoxContainer.new()
	cosmetics_panel.name = "CosmeticsPanel"

	var parent = placeholder.get_parent()
	var index = placeholder.get_index()
	parent.remove_child(placeholder)
	parent.add_child(cosmetics_panel)
	parent.move_child(cosmetics_panel, index)
	placeholder.queue_free()

	# Title
	var title = Label.new()
	title.text = "COSMETICS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cosmetics_panel.add_child(title)

	# Separator
	var separator = HSeparator.new()
	cosmetics_panel.add_child(separator)

	# Tab buttons for material type selection
	var tab_container = HBoxContainer.new()
	tab_container.alignment = BoxContainer.ALIGNMENT_CENTER
	cosmetics_panel.add_child(tab_container)

	var primary_tab = Button.new()
	primary_tab.text = "Primary"
	primary_tab.custom_minimum_size = Vector2(100, 30)
	primary_tab.pressed.connect(_on_material_tab_changed.bind("primary"))
	tab_container.add_child(primary_tab)

	var secondary_tab = Button.new()
	secondary_tab.text = "Secondary"
	secondary_tab.custom_minimum_size = Vector2(100, 30)
	secondary_tab.pressed.connect(_on_material_tab_changed.bind("secondary"))
	tab_container.add_child(secondary_tab)

	var emissive_tab = Button.new()
	emissive_tab.text = "Emissive"
	emissive_tab.custom_minimum_size = Vector2(100, 30)
	emissive_tab.pressed.connect(_on_material_tab_changed.bind("emissive"))
	tab_container.add_child(emissive_tab)

	# Current selection label
	var selection_label = Label.new()
	selection_label.name = "SelectionLabel"
	selection_label.text = "Current: White"
	selection_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cosmetics_panel.add_child(selection_label)

	# Scrollable material grid (compact for side-by-side layout)
	material_scroll = ScrollContainer.new()
	material_scroll.custom_minimum_size = Vector2(0, 250)
	cosmetics_panel.add_child(material_scroll)

	# Create grids for each material type (3 columns instead of 4)
	primary_material_grid = _create_material_grid("primary")
	secondary_material_grid = _create_material_grid("secondary")
	emissive_material_grid = _create_material_grid("emissive")

	# Start with primary visible
	material_scroll.add_child(primary_material_grid)
	primary_material_grid.visible = true

func _create_material_grid(material_type: String) -> GridContainer:
	"""Create a grid of material buttons with visual previews"""
	var grid = GridContainer.new()
	grid.columns = 3  # 3 materials per row (compact for side-by-side)
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)

	# Get all materials
	var material_ids = MaterialDatabase.get_all_material_ids()
	for mat_id in material_ids:
		var preset = MaterialDatabase.get_material_preset(mat_id)

		# Create button
		var button = Button.new()
		button.custom_minimum_size = Vector2(70, 70)
		button.pressed.connect(_on_material_selected.bind(material_type, mat_id))

		# Create visual preview
		var preview_container = VBoxContainer.new()
		preview_container.mouse_filter = Control.MOUSE_FILTER_IGNORE

		# Color swatch or shader indicator
		var swatch = ColorRect.new()
		swatch.custom_minimum_size = Vector2(60, 40)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE

		if preset.type == MaterialDatabase.MaterialType.COLOR:
			swatch.color = preset.color_value
		else:
			# For shader materials, show a gradient or special indicator
			swatch.color = Color(0.5, 0.5, 0.5)  # Gray background
			var shader_label = Label.new()
			shader_label.text = "SHADER"
			shader_label.add_theme_font_size_override("font_size", 8)
			shader_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			shader_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			swatch.add_child(shader_label)

		preview_container.add_child(swatch)

		# Material name label
		var name_label = Label.new()
		name_label.text = preset.display_name
		name_label.add_theme_font_size_override("font_size", 9)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.custom_minimum_size = Vector2(60, 0)
		preview_container.add_child(name_label)

		button.add_child(preview_container)
		grid.add_child(button)

	return grid

func _on_material_tab_changed(tab: String):
	"""Switch between primary/secondary/emissive material tabs"""
	current_material_section = tab

	# Clear scroll container
	for child in material_scroll.get_children():
		material_scroll.remove_child(child)

	# Add appropriate grid
	if tab == "primary":
		material_scroll.add_child(primary_material_grid)
	elif tab == "secondary":
		material_scroll.add_child(secondary_material_grid)
	elif tab == "emissive":
		material_scroll.add_child(emissive_material_grid)

	# Update selection label
	_update_selection_label()

func _update_selection_label():
	"""Update the current selection label"""
	var label = cosmetics_panel.get_node_or_null("SelectionLabel")
	if not label or not current_config:
		return

	var current_mat_id = ""
	if current_material_section == "primary":
		current_mat_id = current_config.primary_material
	elif current_material_section == "secondary":
		current_mat_id = current_config.secondary_material
	elif current_material_section == "emissive":
		current_mat_id = current_config.emissive_material

	var preset = MaterialDatabase.get_material_preset(current_mat_id)
	label.text = "Current " + current_material_section.capitalize() + ": " + preset.display_name

func _on_material_selected(material_type: String, material_id: String):
	"""Called when a material is selected from the grid"""
	if not current_config:
		return

	# Update config
	if material_type == "primary":
		current_config.primary_material = material_id
		LoadoutManager.set_material(current_weapon_slot, "primary", material_id)
	elif material_type == "secondary":
		current_config.secondary_material = material_id
		LoadoutManager.set_material(current_weapon_slot, "secondary", material_id)
	elif material_type == "emissive":
		current_config.emissive_material = material_id
		LoadoutManager.set_material(current_weapon_slot, "emissive", material_id)

	# Update UI
	_update_selection_label()
	_update_weapon_preview()

	print(material_type.capitalize(), " material changed to: ", material_id)

##############################################################################
# STATS DISPLAY
##############################################################################

func _calculate_final_stats() -> WeaponStats:
	"""Calculate final stats with attachment modifiers"""
	if not current_config:
		return null

	# Start with base stats
	var final_stats = current_config.base_stats.duplicate_stats()

	# Apply each attachment's modifiers
	for slot_name in current_config.equipped_attachments:
		var attachment_id = current_config.equipped_attachments[slot_name]
		if attachment_id.is_empty():
			continue

		var attachment = AttachmentDatabase.get_attachment(attachment_id)
		if attachment:
			_apply_attachment_modifiers_to_stats(attachment, attachment_id, final_stats)

	return final_stats

func _apply_attachment_modifiers_to_stats(attachment: AttachmentData, attachment_id: String, stats: WeaponStats):
	"""Apply a single attachment's modifiers to stats, with weapon-specific overrides if defined"""
	# Check if this weapon has overrides for this attachment
	var stat_modifiers = attachment.stat_modifiers
	if current_config and current_config.attachment_stat_overrides.has(attachment_id):
		# Use weapon-specific overrides instead of default attachment modifiers
		var overrides = current_config.attachment_stat_overrides[attachment_id]
		# Convert override format to modifier format
		stat_modifiers = {}
		for stat_name in overrides:
			stat_modifiers[stat_name] = {
				"type": "override",
				"value": overrides[stat_name]
			}

	for stat_name in stat_modifiers:
		var modifier = stat_modifiers[stat_name]
		var current_value = stats.get(stat_name)

		if current_value == null:
			continue

		match modifier["type"]:
			"additive":
				stats.set(stat_name, current_value + modifier["value"])
			"multiplicative":
				stats.set(stat_name, current_value * modifier["value"])
			"override":
				stats.set(stat_name, modifier["value"])

func _update_stats_display():
	"""Update weapon stats display in 2 side-by-side columns"""
	if not current_config or not stats_left_column or not stats_right_column:
		return

	# Clear existing stats
	for child in stats_left_column.get_children():
		child.queue_free()
	for child in stats_right_column.get_children():
		child.queue_free()

	# Calculate final stats
	var stats = _calculate_final_stats()
	if not stats:
		return

	# LEFT COLUMN
	_add_stat_category_to(stats_left_column, "CORE STATS")
	_add_stat_line_to(stats_left_column, "Damage: %.1f" % stats.damage)
	_add_stat_line_to(stats_left_column, "Fire Rate: %.0f RPM" % (60.0 / stats.fire_rate))
	_add_stat_line_to(stats_left_column, "Fire Type: %s" % stats.fire_type)

	_add_stat_category_to(stats_left_column, "ACCURACY")
	_add_stat_line_to(stats_left_column, "Spread Growth: %.4f" % stats.spread_growth_rate)
	_add_stat_line_to(stats_left_column, "Spread Recovery: %.2f/s" % stats.spread_recovery_rate)
	_add_stat_line_to(stats_left_column, "Max Spread: %.3f" % stats.max_spread)

	_add_stat_category_to(stats_left_column, "HANDLING")
	_add_stat_line_to(stats_left_column, "ADS Speed: %.1f" % stats.ads_speed)
	_add_stat_line_to(stats_left_column, "Reload Time: %.2fs" % stats.reload_time)
	_add_stat_line_to(stats_left_column, "Sprint-to-Fire: %.2fs" % stats.sprint_to_fire_time)
	_add_stat_line_to(stats_left_column, "Weapon Swap: %.2fs" % stats.weapon_swap_speed)

	# RIGHT COLUMN
	_add_stat_category_to(stats_right_column, "BALLISTICS")
	_add_stat_line_to(stats_right_column, "Velocity: %.0f m/s" % stats.bullet_velocity)
	_add_stat_line_to(stats_right_column, "Range: %.1f m" % stats.effective_range)
	_add_stat_line_to(stats_right_column, "Headshot Mult: %.1fx" % stats.headshot_mult)
	_add_stat_line_to(stats_right_column, "Bullet Drop: %.1f m/s²" % stats.bullet_drop)

	_add_stat_category_to(stats_right_column, "RECOIL")
	_add_stat_line_to(stats_right_column, "Vertical: %.3f" % stats.vertical_recoil)
	_add_stat_line_to(stats_right_column, "Horizontal: %.3f" % stats.horizontal_recoil)
	_add_stat_line_to(stats_right_column, "Randomness: %.1f%%" % (stats.recoil_randomness * 100))
	_add_stat_line_to(stats_right_column, "Recovery: %.1f" % stats.recoil_recovery_speed)

	_add_stat_category_to(stats_right_column, "MOBILITY")
	_add_stat_line_to(stats_right_column, "Move Speed: %.1f%%" % (stats.movement_speed_mult * 100))
	_add_stat_line_to(stats_right_column, "ADS Move: %.1f%%" % (stats.ads_movement_speed_mult * 100))

	_add_stat_category_to(stats_right_column, "MAGAZINE")
	_add_stat_line_to(stats_right_column, "Capacity: %d rounds" % stats.mag_capacity)
	_add_stat_line_to(stats_right_column, "Ammo Type: %s" % stats.ammo_type)

func _add_stat_category_to(column: VBoxContainer, category_name: String):
	"""Add a category header to a specific column"""
	# Add spacing if not first item
	if column.get_child_count() > 0:
		var spacer = Label.new()
		spacer.text = ""
		column.add_child(spacer)

	var label = Label.new()
	label.text = category_name
	label.add_theme_color_override("font_color", Color.YELLOW)
	label.add_theme_font_size_override("font_size", 12)
	column.add_child(label)

func _add_stat_line_to(column: VBoxContainer, text: String):
	"""Add a stat line to a specific column"""
	var label = Label.new()
	label.text = "  " + text
	column.add_child(label)

##############################################################################
# UTILITY
##############################################################################

func _color_to_material_id(color: Color) -> String:
	"""Convert a color to the closest material ID (for backward compatibility)"""
	if color.is_equal_approx(Color.WHITE):
		return "white"
	elif color.is_equal_approx(Color.BLACK):
		return "black"
	elif color.r > 0.7 and color.g < 0.3 and color.b < 0.3:
		return "red"
	elif color.r < 0.3 and color.g > 0.6 and color.b < 0.3:
		return "green"
	elif color.r < 0.3 and color.g < 0.5 and color.b > 0.7:
		return "blue"
	else:
		return "white"

func refresh_display():
	"""Called when tab is opened - refresh all displays"""
	_refresh_loadout_list()
	if current_loadout_id > 0:
		_on_loadout_selected(current_loadout_id)
	else:
		_load_first_loadout()
