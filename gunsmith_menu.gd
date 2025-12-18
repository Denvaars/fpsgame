##############################################################################
# Gunsmith Menu Controller
# Handles weapon customization interface
##############################################################################

extends Panel

#region NODE REFERENCES
# Weapon selector
@onready var slot1_button = $WeaponSelector/Slot1Button
@onready var slot2_button = $WeaponSelector/Slot2Button
@onready var slot3_button = $WeaponSelector/Slot3Button

# Attachment dropdowns - Left Column
@onready var muzzle_dropdown = $AttachmentScrollContainer/AttachmentPanel/TwoColumnLayout/LeftColumn/MuzzleSlot
@onready var barrel_dropdown = $AttachmentScrollContainer/AttachmentPanel/TwoColumnLayout/LeftColumn/BarrelSlot
@onready var optic_dropdown = $AttachmentScrollContainer/AttachmentPanel/TwoColumnLayout/LeftColumn/OpticSlot
@onready var stock_dropdown = $AttachmentScrollContainer/AttachmentPanel/TwoColumnLayout/LeftColumn/StockSlot
@onready var rail_dropdown = $AttachmentScrollContainer/AttachmentPanel/TwoColumnLayout/LeftColumn/RailSlot
@onready var rear_grip_dropdown = $AttachmentScrollContainer/AttachmentPanel/TwoColumnLayout/LeftColumn/RearGripSlot

# Attachment dropdowns - Right Column
@onready var foregrip_dropdown = $AttachmentScrollContainer/AttachmentPanel/TwoColumnLayout/RightColumn/ForegripSlot
@onready var underbarrel_dropdown = $AttachmentScrollContainer/AttachmentPanel/TwoColumnLayout/RightColumn/UnderbarrelSlot
@onready var magazine_dropdown = $AttachmentScrollContainer/AttachmentPanel/TwoColumnLayout/RightColumn/MagazineSlot
@onready var hopup_dropdown = $AttachmentScrollContainer/AttachmentPanel/TwoColumnLayout/RightColumn/HopUpSlot
@onready var ammo_dropdown = $AttachmentScrollContainer/AttachmentPanel/TwoColumnLayout/RightColumn/AmmoSlot

# Stats display
@onready var stats_container = $StatsPanel/VBoxContainer
#endregion

#region STATE
var current_slot: int = 1  # Which weapon slot we're customizing
var current_config: WeaponConfig = null
#endregion

##############################################################################
# INITIALIZATION
##############################################################################

func _ready():
	_connect_signals()
	_load_slot(1)

func _connect_signals():
	# Weapon slot buttons
	if slot1_button:
		slot1_button.pressed.connect(_on_slot_selected.bind(1))
	if slot2_button:
		slot2_button.pressed.connect(_on_slot_selected.bind(2))
	if slot3_button:
		slot3_button.pressed.connect(_on_slot_selected.bind(3))

	# Attachment dropdowns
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

##############################################################################
# WEAPON SLOT SELECTION
##############################################################################

func _on_slot_selected(slot: int):
	current_slot = slot
	_load_slot(slot)
	_update_button_states()

func _update_button_states():
	# Highlight selected button
	if slot1_button:
		slot1_button.disabled = (current_slot == 1)
	if slot2_button:
		slot2_button.disabled = (current_slot == 2)
	if slot3_button:
		slot3_button.disabled = (current_slot == 3)

func _load_slot(slot: int):
	print("Loading weapon slot ", slot)

	# Get weapon name from LoadoutManager
	var weapon_name = LoadoutManager.get_weapon_for_slot(slot)
	var attachment_config = LoadoutManager.get_attachment_config(slot)

	# Create weapon config
	current_config = WeaponDefaults.create_default_config(weapon_name)
	if current_config:
		current_config.equipped_attachments = attachment_config.duplicate()

		# Populate attachment dropdowns
		_populate_all_attachment_dropdowns()

		# Update stats display
		_update_stats_display()

		print("Loaded ", weapon_name, " with ", attachment_config.size(), " attachments")

##############################################################################
# ATTACHMENT DROPDOWNS
##############################################################################

func _populate_all_attachment_dropdowns():
	_populate_attachment_dropdown(muzzle_dropdown, "muzzle")
	_populate_attachment_dropdown(ammo_dropdown, "ammo_type")
	_populate_attachment_dropdown(hopup_dropdown, "hop_up")
	_populate_attachment_dropdown(optic_dropdown, "optic")
	_populate_attachment_dropdown(stock_dropdown, "stock")
	_populate_attachment_dropdown(magazine_dropdown, "magazine")
	_populate_attachment_dropdown(underbarrel_dropdown, "underbarrel")
	_populate_attachment_dropdown(rear_grip_dropdown, "rear_grip")
	_populate_attachment_dropdown(barrel_dropdown, "barrel")
	_populate_attachment_dropdown(rail_dropdown, "rail")
	_populate_attachment_dropdown(foregrip_dropdown, "foregrip")

func _populate_attachment_dropdown(dropdown: OptionButton, slot_name: String):
	if not dropdown:
		return

	dropdown.clear()
	dropdown.add_item("None", 0)

	# Get all attachments for this slot
	var attachments = AttachmentDatabase.get_attachments_for_slot(slot_name)

	# Add each attachment to dropdown
	for i in range(attachments.size()):
		var att = attachments[i]
		dropdown.add_item(att.attachment_name, i + 1)
		dropdown.set_item_metadata(i + 1, att.attachment_id)

	# Select current attachment if equipped
	var current_attachment_id = current_config.equipped_attachments.get(slot_name, "")
	if current_attachment_id.is_empty():
		dropdown.select(0)  # None
	else:
		# Find and select the matching attachment
		for i in range(dropdown.item_count):
			if dropdown.get_item_metadata(i) == current_attachment_id:
				dropdown.select(i)
				break

##############################################################################
# ATTACHMENT SELECTION
##############################################################################

func _on_attachment_changed(index: int, slot_name: String, dropdown: OptionButton):
	if not dropdown or not current_config:
		return

	var attachment_id = ""
	if index > 0:
		attachment_id = dropdown.get_item_metadata(index)

	# Update config
	current_config.equipped_attachments[slot_name] = attachment_id

	# Save to LoadoutManager
	LoadoutManager.set_attachment(current_slot, slot_name, attachment_id)

	# Update stats display
	_update_stats_display()

	print("Equipped ", attachment_id, " to ", slot_name)

##############################################################################
# STATS DISPLAY
##############################################################################

func _update_stats_display():
	if not current_config or not stats_container:
		return

	# Calculate final stats with attachments
	var final_stats = _calculate_final_stats()

	# Clear existing stat labels
	for child in stats_container.get_children():
		child.queue_free()

	# Add weapon name
	var weapon_label = Label.new()
	weapon_label.text = "=== " + current_config.weapon_name + " ==="
	weapon_label.add_theme_font_size_override("font_size", 18)
	stats_container.add_child(weapon_label)

	# Add spacer
	_add_stat_label("")

	# Core Stats
	_add_stat_header("CORE STATS")
	_add_stat_label("Damage: %.1f" % final_stats.damage)
	_add_stat_label("Fire Rate: %.0f RPM" % (60.0 / final_stats.fire_rate))
	_add_stat_label("Fire Type: %s" % final_stats.fire_type)

	# Ballistics
	_add_stat_label("")
	_add_stat_header("BALLISTICS")
	_add_stat_label("Bullet Velocity: %.0f m/s" % final_stats.bullet_velocity)
	_add_stat_label("Effective Range: %.1f m" % final_stats.effective_range)
	_add_stat_label("Falloff Rate: -%.1f dmg/5m" % final_stats.damage_falloff_rate)
	_add_stat_label("Min Damage: %.1f%%" % (final_stats.damage_falloff_minimum * 100))
	_add_stat_label("Headshot Mult: %.1fx" % final_stats.headshot_mult)

	# Accuracy
	_add_stat_label("")
	_add_stat_header("ACCURACY")
	_add_stat_label("Spread Growth: %.4f" % final_stats.spread_growth_rate)
	_add_stat_label("Spread Recovery: %.2f/s" % final_stats.spread_recovery_rate)
	_add_stat_label("Max Spread: %.3f" % final_stats.max_spread)

	# Recoil
	_add_stat_label("")
	_add_stat_header("RECOIL")
	_add_stat_label("Vertical: %.3f" % final_stats.vertical_recoil)
	_add_stat_label("Horizontal: %.3f" % final_stats.horizontal_recoil)
	_add_stat_label("Randomness: %.1f%%" % (final_stats.recoil_randomness * 100))
	_add_stat_label("Recovery: %.1f" % final_stats.recoil_recovery_speed)

	# Handling
	_add_stat_label("")
	_add_stat_header("HANDLING")
	_add_stat_label("ADS Speed: %.1f" % final_stats.ads_speed)
	_add_stat_label("Sprint-to-Fire: %.2fs" % final_stats.sprint_to_fire_time)
	_add_stat_label("Weapon Swap: %.2fs" % final_stats.weapon_swap_speed)
	_add_stat_label("Reload Time: %.2fs" % final_stats.reload_time)

	# Mobility
	_add_stat_label("")
	_add_stat_header("MOBILITY")
	_add_stat_label("Move Speed: %.1f%%" % (final_stats.movement_speed_mult * 100))
	_add_stat_label("ADS Move Speed: %.1f%%" % (final_stats.ads_movement_speed_mult * 100))

	# Magazine
	_add_stat_label("")
	_add_stat_header("MAGAZINE")
	_add_stat_label("Capacity: %d rounds" % final_stats.mag_capacity)
	_add_stat_label("Ammo Type: %s" % final_stats.ammo_type)

func _add_stat_header(text: String):
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color.YELLOW)
	stats_container.add_child(label)

func _add_stat_label(text: String):
	var label = Label.new()
	label.text = text
	stats_container.add_child(label)

func _calculate_final_stats() -> WeaponStats:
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
		if not attachment:
			continue

		# Apply stat modifiers
		for stat_name in attachment.stat_modifiers:
			var modifier = attachment.stat_modifiers[stat_name]
			var current_value = final_stats.get(stat_name)

			if current_value == null:
				continue

			match modifier["type"]:
				"additive":
					final_stats.set(stat_name, current_value + modifier["value"])
				"multiplicative":
					final_stats.set(stat_name, current_value * modifier["value"])
				"override":
					final_stats.set(stat_name, modifier["value"])

	return final_stats

##############################################################################
# PUBLIC API
##############################################################################

func refresh_display():
	"""Called when tab is opened - refresh current weapon"""
	_load_slot(current_slot)
