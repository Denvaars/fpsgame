##############################################################################
# Base Weapon Class
# Modular weapon system with attachment support and configurable stats
##############################################################################

extends Node3D
class_name BaseWeapon

#region CONFIGURATION
## Weapon configuration (set via initialize())
var weapon_config: WeaponConfig
var current_stats: WeaponStats  # Calculated from base + attachments
#endregion

#region NODE REFERENCES
@onready var camera: Camera3D
@onready var raycast: RayCast3D
@onready var muzzle_flash: OmniLight3D
@onready var shoot_sound: AudioStreamPlayer3D
var weapon_name_label = null
var ammo_count_label = null
#endregion

#region STATE VARIABLES
# Ammo and shooting state
var current_ammo: int = 30
var can_shoot: bool = true
var time_since_shot: float = 0.0
var is_reloading: bool = false
var reload_timer: float = 0.0
var is_aiming: bool = false

# Burst fire tracking
var burst_shots_remaining: int = 0
var burst_timer: float = 0.0

# Recoil system
var recoil_target_x: float = 0.0
var recoil_target_y: float = 0.0
var recoil_current_x: float = 0.0
var recoil_current_y: float = 0.0
var is_currently_shooting: bool = false
var shooting_start_camera_x: float = 0.0
var total_recoil_applied: float = 0.0
var is_recovering: bool = false
var recovery_current: float = 0.0
var recovery_target: float = 0.0
var time_since_last_shot: float = 0.0

# Spread tracking
var current_spread: float = 0.0

# Attachment nodes
var attachment_nodes: Dictionary = {}

# Position constants (can be overridden by weapon config)
var HIP_POSITION: Vector3 = Vector3(0.3, -0.2, -0.4)
var ADS_POSITION: Vector3 = Vector3(0, -0.15, -0.3)
var SPRINT_POSITION: Vector3 = Vector3(0.2, -0.2, -0.3)
var SPRINT_ROTATION: Vector3 = Vector3(-5, 50, 25)
var TAC_SPRINT_POSITION: Vector3 = Vector3(0.4, -0.1, -0.3)
var TAC_SPRINT_ROTATION: Vector3 = Vector3(80, 10, 5)
var CROUCH_POSITION: Vector3 = Vector3(0.25, -0.15, -0.35)
var CROUCH_ROTATION: Vector3 = Vector3(-5, 5, 25)
var ANIM_TRANSITION_SPEED: float = 12.0
#endregion

##############################################################################
# INITIALIZATION
##############################################################################

func _ready():
	# Get camera reference
	camera = get_parent() as Camera3D
	if not camera:
		push_error("BaseWeapon must be child of Camera3D")
		return

	# Create raycast if it doesn't exist
	if not has_node("RayCast3D"):
		raycast = RayCast3D.new()
		raycast.name = "RayCast3D"
		add_child(raycast)
	else:
		raycast = $RayCast3D

	# Create muzzle flash if it doesn't exist
	if not has_node("MuzzleFlash"):
		muzzle_flash = OmniLight3D.new()
		muzzle_flash.name = "MuzzleFlash"
		muzzle_flash.light_energy = 2.0
		muzzle_flash.light_color = Color(1.0, 0.8, 0.4)
		muzzle_flash.omni_range = 3.0
		add_child(muzzle_flash)
	else:
		muzzle_flash = $MuzzleFlash

	if muzzle_flash:
		muzzle_flash.visible = false

	# Get shoot sound reference
	if not has_node("ShootSound"):
		shoot_sound = AudioStreamPlayer3D.new()
		shoot_sound.name = "ShootSound"
		shoot_sound.max_distance = 50.0
		shoot_sound.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
		add_child(shoot_sound)
	else:
		shoot_sound = $ShootSound

	# Get UI references if they exist
	if camera.has_node("UI/WeaponHUD/WeaponName"):
		weapon_name_label = camera.get_node("UI/WeaponHUD/WeaponName")
	if camera.has_node("UI/WeaponHUD/AmmoCount"):
		ammo_count_label = camera.get_node("UI/WeaponHUD/AmmoCount")

	# Set initial position
	position = HIP_POSITION

	# Start hidden
	visible = false

## Initialize weapon from config
func initialize(config: WeaponConfig):
	weapon_config = config

	# Set node name to weapon name for pickup system
	name = weapon_config.weapon_name.replace(" ", "").replace("-", "")

	# Calculate final stats
	_calculate_final_stats()

	# Set initial ammo
	current_ammo = current_stats.mag_capacity

	# Setup raycast range
	if raycast:
		raycast.target_position = Vector3(0, 0, -current_stats.effective_range * 20)  # Raycast further than effective range
		raycast.enabled = true

	# Apply attachments
	_apply_attachments()

	# Apply cosmetics
	_apply_cosmetics()

	print("BaseWeapon initialized: ", config.weapon_name, " with ", config.equipped_attachments.size(), " attachments")

##############################################################################
# STAT CALCULATION
##############################################################################

func _calculate_final_stats():
	if not weapon_config or not weapon_config.base_stats:
		push_error("Cannot calculate stats without weapon config and base stats")
		return

	# Start with copy of base stats
	current_stats = weapon_config.base_stats.duplicate_stats()

	# Apply each equipped attachment's modifiers
	for slot_name in weapon_config.equipped_attachments:
		var attachment_id = weapon_config.equipped_attachments[slot_name]
		if attachment_id.is_empty():
			continue

		var attachment = AttachmentDatabase.get_attachment(attachment_id)
		if attachment:
			_apply_attachment_modifiers(attachment)

func _apply_attachment_modifiers(attachment: AttachmentData):
	for stat_name in attachment.stat_modifiers:
		var modifier = attachment.stat_modifiers[stat_name]
		var current_value = current_stats.get(stat_name)

		if current_value == null:
			continue

		match modifier["type"]:
			"additive":
				current_stats.set(stat_name, current_value + modifier["value"])
			"multiplicative":
				current_stats.set(stat_name, current_value * modifier["value"])
			"override":
				current_stats.set(stat_name, modifier["value"])

##############################################################################
# ATTACHMENT SYSTEM
##############################################################################

func _apply_attachments():
	# Clear existing attachment nodes
	for node in attachment_nodes.values():
		if node:
			node.queue_free()
	attachment_nodes.clear()

	if not weapon_config:
		return

	# Load base model
	_load_base_model()

	# Sort attachments by dependency (parents first, then children)
	var sorted_attachments = _sort_attachments_by_dependency(weapon_config.equipped_attachments)

	# Spawn attachment meshes in order
	for slot_name in sorted_attachments:
		var attachment_id = weapon_config.equipped_attachments[slot_name]
		if not attachment_id.is_empty():
			var attachment = AttachmentDatabase.get_attachment(attachment_id)
			if attachment and not attachment.mesh_scene_path.is_empty():
				_spawn_attachment_mesh(slot_name, attachment)

func _sort_attachments_by_dependency(equipped: Dictionary) -> Array:
	"""
	Sort attachments so parent attachments are spawned before children.
	For example, barrel must be spawned before muzzle (which chains to barrel).
	"""
	var sorted := []
	var remaining := equipped.keys()

	# Keep iterating until all attachments are sorted
	while remaining.size() > 0:
		var added_this_iteration := false

		for slot_name in remaining:
			var attachment_id = equipped[slot_name]
			if attachment_id.is_empty():
				remaining.erase(slot_name)
				continue

			var attachment = AttachmentDatabase.get_attachment(attachment_id)
			if not attachment:
				remaining.erase(slot_name)
				continue

			# Check if this attachment has a parent dependency
			var parent_slot = attachment.parent_attachment_slot
			if parent_slot.is_empty() or sorted.has(parent_slot) or not equipped.has(parent_slot):
				# No parent, or parent already added, or parent not equipped - safe to add
				sorted.append(slot_name)
				remaining.erase(slot_name)
				added_this_iteration = true

		# Safety check: if we couldn't add anything this iteration, break to avoid infinite loop
		if not added_this_iteration and remaining.size() > 0:
			# Add remaining items anyway (circular dependency or missing parent)
			sorted.append_array(remaining)
			break

	return sorted

func _load_base_model():
	# Load base weapon model if it exists
	if not has_node("WeaponModel/BaseModel"):
		return

	if not weapon_config or weapon_config.base_mesh_path.is_empty():
		return

	var base_model_container = $WeaponModel/BaseModel

	# Clear existing model
	for child in base_model_container.get_children():
		child.queue_free()

	# Load the base model from config
	var base_model_path = weapon_config.base_mesh_path
	if FileAccess.file_exists(base_model_path):
		var model_scene = load(base_model_path)
		if model_scene:
			var model_instance = model_scene.instantiate()
			base_model_container.add_child(model_instance)
			print("✓ Loaded base model: ", base_model_path)
	else:
		print("⚠ Base model not found: ", base_model_path)

func _spawn_attachment_mesh(slot_name: String, attachment: AttachmentData):
	# Load attachment mesh scene
	if not FileAccess.file_exists(attachment.mesh_scene_path):
		print("  ⚠ Attachment model not found: ", attachment.mesh_scene_path)
		return  # Mesh doesn't exist yet, skip

	var mesh_scene = load(attachment.mesh_scene_path)
	if not mesh_scene:
		print("  ✗ Failed to load attachment: ", attachment.mesh_scene_path)
		return

	var mesh_instance = mesh_scene.instantiate()

	# Determine parent node for this attachment
	var parent_node: Node3D = null
	var mount_position := Vector3.ZERO
	var use_automatic_positioning := false

	# Check if this attachment uses automatic positioning (has parent_attachment_slot OR mount_point set)
	var has_mount_point = not attachment.mount_point.is_empty() and attachment.mount_point != "center"
	var has_parent_slot = not attachment.parent_attachment_slot.is_empty()

	if has_parent_slot:
		# Try to chain to parent attachment
		use_automatic_positioning = true
		if attachment_nodes.has(attachment.parent_attachment_slot):
			parent_node = attachment_nodes[attachment.parent_attachment_slot]
			print("  → Chaining ", attachment.attachment_name, " to ", attachment.parent_attachment_slot)
		else:
			print("  → Parent attachment '", attachment.parent_attachment_slot, "' not found, mounting to base at ", attachment.mount_point)
			# Parent not found, use base model and calculate from its geometry
			if has_node("WeaponModel/BaseModel"):
				parent_node = $WeaponModel/BaseModel
			else:
				parent_node = self
	elif has_mount_point:
		# Use automatic positioning on base model
		use_automatic_positioning = true
		if has_node("WeaponModel/BaseModel"):
			parent_node = $WeaponModel/BaseModel
		else:
			parent_node = self
		print("  → Mounting ", attachment.attachment_name, " to base at ", attachment.mount_point)

	# Fall back to socket-based positioning (legacy) only if no automatic positioning
	if parent_node == null:
		var socket_path = "WeaponModel/AttachmentSockets/" + _get_socket_name_from_slot(slot_name) + "Socket"
		if has_node(socket_path):
			parent_node = get_node(socket_path)
			# Sockets don't need position calculation, attach at origin
			mount_position = Vector3.ZERO
			print("  → Using legacy socket: ", socket_path)
		elif has_node("WeaponModel/BaseModel"):
			parent_node = $WeaponModel/BaseModel
			use_automatic_positioning = true
		else:
			parent_node = self
			use_automatic_positioning = true

	# Calculate mount position for automatic positioning
	if use_automatic_positioning:
		mount_position = _calculate_mount_point(parent_node, attachment.mount_point, slot_name)
		mount_position += attachment.position_offset

	# Add attachment as child and position it
	parent_node.add_child(mesh_instance)
	mesh_instance.position = mount_position
	attachment_nodes[slot_name] = mesh_instance

	var parent_info = parent_node.name if parent_node else "none"
	print("  ✓ Attached: ", attachment.attachment_name, " (slot: ", slot_name, ") to ", parent_info, " at position ", mount_position)

func _calculate_mount_point(parent_node: Node3D, mount_point: String, slot_name: String = "") -> Vector3:
	"""
	Calculate the mount position on a parent node based on mount_point type.
	First checks for artist-defined attachment point markers (slot-specific or generic), then falls back to bounds calculation.
	"""
	# Priority 1: Look for slot-specific attachment point (e.g., "BarrelAttachmentPoint")
	if not slot_name.is_empty():
		var slot_specific_name = _get_attachment_point_name(slot_name)
		var slot_attachment_point = parent_node.find_child(slot_specific_name, true, false)
		if slot_attachment_point and slot_attachment_point is Node3D:
			print("    [DEBUG] Using ", slot_specific_name, " marker at: ", slot_attachment_point.position)
			return slot_attachment_point.position

	# Priority 2: Look for generic "AttachmentPoint" marker
	var attachment_point = parent_node.find_child("AttachmentPoint", true, false)
	if attachment_point and attachment_point is Node3D:
		print("    [DEBUG] Using AttachmentPoint marker at: ", attachment_point.position)
		return attachment_point.position

	# Priority 2: Calculate from mesh bounds
	var bounds = _get_node_bounds(parent_node)
	print("    [DEBUG] Bounds for ", parent_node.name, ": ", bounds)
	if bounds == AABB():
		print("    [DEBUG] No bounds found, using origin")
		return Vector3.ZERO  # No mesh found, default to origin

	match mount_point:
		"end":
			# Furthest point forward (minimum Z in local space where mesh extends)
			return Vector3(bounds.position.x + bounds.size.x / 2,
						   bounds.position.y + bounds.size.y / 2,
						   bounds.position.z)  # Far end of mesh
		"rear":
			# Furthest point backward (maximum Z, closer to origin)
			return Vector3(bounds.position.x + bounds.size.x / 2,
						   bounds.position.y + bounds.size.y / 2,
						   bounds.position.z + bounds.size.z)  # Near origin
		"top":
			# Highest point (+Y direction)
			return Vector3(bounds.position.x + bounds.size.x / 2,
						   bounds.position.y + bounds.size.y,
						   bounds.position.z + bounds.size.z / 2)  # Top face
		"bottom":
			# Lowest point (-Y direction)
			return Vector3(bounds.position.x + bounds.size.x / 2,
						   bounds.position.y,
						   bounds.position.z + bounds.size.z / 2)  # Bottom face
		"center":
			# Center of bounds
			return bounds.position + bounds.size / 2
		_:
			return Vector3.ZERO

func _get_node_bounds(node: Node3D) -> AABB:
	"""
	Calculate the AABB (bounding box) of all MeshInstance3D children in a node.
	Returns combined bounds in the node's local space.
	"""
	var combined_aabb := AABB()
	var found_mesh := false

	# Recursively find all MeshInstance3D nodes
	for child in _get_all_mesh_instances(node):
		if child is MeshInstance3D and child.mesh:
			var mesh_aabb = child.mesh.get_aabb()

			# Transform AABB by the MeshInstance3D's transform relative to parent node
			# This accounts for the mesh being positioned/rotated/scaled within the node hierarchy
			var relative_transform: Transform3D
			if node.is_inside_tree() and child.is_inside_tree():
				relative_transform = node.global_transform.affine_inverse() * child.global_transform
			else:
				# If not in tree yet, use identity (just use mesh bounds as-is)
				relative_transform = Transform3D.IDENTITY

			# Transform the 8 corners of the mesh AABB and create new AABB from transformed points
			var corners = [
				mesh_aabb.position,
				mesh_aabb.position + Vector3(mesh_aabb.size.x, 0, 0),
				mesh_aabb.position + Vector3(0, mesh_aabb.size.y, 0),
				mesh_aabb.position + Vector3(0, 0, mesh_aabb.size.z),
				mesh_aabb.position + Vector3(mesh_aabb.size.x, mesh_aabb.size.y, 0),
				mesh_aabb.position + Vector3(mesh_aabb.size.x, 0, mesh_aabb.size.z),
				mesh_aabb.position + Vector3(0, mesh_aabb.size.y, mesh_aabb.size.z),
				mesh_aabb.position + mesh_aabb.size
			]

			var min_point = relative_transform * corners[0]
			var max_point = min_point

			for i in range(1, 8):
				var transformed_corner = relative_transform * corners[i]
				min_point = min_point.min(transformed_corner)
				max_point = max_point.max(transformed_corner)

			var final_aabb = AABB(min_point, max_point - min_point)

			if not found_mesh:
				combined_aabb = final_aabb
				found_mesh = true
			else:
				combined_aabb = combined_aabb.merge(final_aabb)

	return combined_aabb

func _get_all_mesh_instances(node: Node) -> Array:
	"""Recursively get all MeshInstance3D descendants of a node."""
	var meshes := []
	for child in node.get_children():
		if child is MeshInstance3D:
			meshes.append(child)
		# Recurse into children
		meshes.append_array(_get_all_mesh_instances(child))
	return meshes

func _get_attachment_point_name(slot_name: String) -> String:
	"""Convert slot name to attachment point name (e.g., 'barrel' -> 'BarrelAttachmentPoint')"""
	match slot_name:
		"muzzle": return "MuzzleAttachmentPoint"
		"barrel": return "BarrelAttachmentPoint"
		"optic": return "OpticAttachmentPoint"
		"stock": return "StockAttachmentPoint"
		"rail": return "BarrelAttachmentPoint"  # Rail mounts at same location as barrel
		"rear_grip": return "RearGripAttachmentPoint"
		"foregrip": return "ForegripAttachmentPoint"
		"underbarrel": return "UnderbarrelAttachmentPoint"
		"magazine": return "MagazineAttachmentPoint"
		"hop_up": return "HopUpAttachmentPoint"
		"ammo_type": return "AmmoAttachmentPoint"
		_: return ""

func _get_socket_name_from_slot(slot_name: String) -> String:
	# Convert slot name to socket name (e.g., "muzzle" -> "Muzzle")
	match slot_name:
		"muzzle": return "Muzzle"
		"barrel": return "Barrel"
		"optic": return "Optic"
		"stock": return "Stock"
		"rail": return "Rail"
		"rear_grip": return "RearGrip"
		"foregrip": return "Foregrip"
		"underbarrel": return "Underbarrel"
		"magazine": return "Magazine"
		"hop_up": return "HopUp"
		"ammo_type": return "Ammo"
		_: return ""

func _apply_weapon_materials_to_mesh(mesh_instance: Node):
	# TODO: Implement material inheritance from weapon config
	pass

##############################################################################
# COSMETIC SYSTEM
##############################################################################

func _apply_cosmetics():
	# TODO: Implement cosmetic system
	# - Apply primary/secondary materials
	# - Add decals
	# - Add charms
	# - Setup tracers
	# - Setup reactive animations
	pass

##############################################################################
# MAIN UPDATE LOOP
##############################################################################

func _process(delta):
	if not visible or not current_stats:
		return

	# Don't process if player has inventory open
	var player_node = camera.get_parent()
	if player_node and player_node.get("inventory_open") and player_node.inventory_open:
		return

	# Update timers
	time_since_shot += delta

	# Update systems
	_update_reload(delta)
	_update_aiming()
	_update_weapon_position(delta)
	_update_weapon_fov(delta)
	_handle_shooting()
	_update_burst_fire(delta)
	_update_recoil_smoothing(delta)
	_update_spread(delta)
	_update_hud()

##############################################################################
# RELOAD SYSTEM
##############################################################################

func _update_reload(delta):
	if is_reloading:
		reload_timer += delta
		if reload_timer >= current_stats.reload_time:
			current_ammo = current_stats.mag_capacity
			is_reloading = false
			reload_timer = 0.0

	# Handle reload input
	if Input.is_action_just_pressed("reload") and not is_reloading and current_ammo < current_stats.mag_capacity:
		is_reloading = true
		reload_timer = 0.0

##############################################################################
# ADS & WEAPON POSITIONING
##############################################################################

func _update_aiming():
	var player_node = camera.get_parent()
	var is_player_sprinting = false
	var can_use_weapons = true

	if player_node and player_node.has_method("can_use_weapons"):
		can_use_weapons = player_node.can_use_weapons()

	if player_node:
		is_player_sprinting = (
			(player_node.get("is_sprinting") and player_node.is_sprinting) or
			(player_node.get("is_tactical_sprinting") and player_node.is_tactical_sprinting)
		)

	var was_aiming = is_aiming
	is_aiming = Input.is_action_pressed("aim") and not is_reloading and not is_player_sprinting and can_use_weapons

	# Cancel plate healing when starting to aim
	if is_aiming and not was_aiming:
		if player_node and player_node.has_method("_cancel_plate_heal"):
			player_node._cancel_plate_heal()

func _update_weapon_position(delta):
	var target_pos = HIP_POSITION
	var target_rot = Vector3.ZERO

	var player_node = camera.get_parent()
	if player_node:
		if player_node.get("is_tactical_sprinting") and player_node.is_tactical_sprinting:
			target_pos = TAC_SPRINT_POSITION
			target_rot = TAC_SPRINT_ROTATION
		elif player_node.get("is_sprinting") and player_node.is_sprinting:
			target_pos = SPRINT_POSITION
			target_rot = SPRINT_ROTATION
		elif (player_node.get("is_crouching") and player_node.is_crouching) or \
			 (player_node.get("is_prone") and player_node.is_prone):
			target_pos = CROUCH_POSITION
			target_rot = CROUCH_ROTATION
		elif is_aiming:
			target_pos = ADS_POSITION
			target_rot = Vector3.ZERO
	elif is_aiming:
		target_pos = ADS_POSITION
		target_rot = Vector3.ZERO

	position = position.lerp(target_pos, ANIM_TRANSITION_SPEED * delta)
	rotation_degrees = rotation_degrees.lerp(target_rot, ANIM_TRANSITION_SPEED * delta)

func _update_weapon_fov(delta):
	if not camera is Camera3D:
		return

	var target_fov = current_stats.ads_zoom if is_aiming else null

	if target_fov != null:
		var player = camera.get_parent()
		if player and player.has_method("get_base_fov"):
			var base_fov = player.get_base_fov()
			camera.fov = lerp(camera.fov, target_fov if is_aiming else base_fov, current_stats.ads_speed * delta)

##############################################################################
# SHOOTING SYSTEM
##############################################################################

func _handle_shooting():
	var player_node = camera.get_parent()
	var is_player_sprinting = false
	var can_use_weapons = true

	if player_node and player_node.has_method("can_use_weapons"):
		can_use_weapons = player_node.can_use_weapons()

	if player_node:
		is_player_sprinting = (
			(player_node.get("is_sprinting") and player_node.is_sprinting) or
			(player_node.get("is_tactical_sprinting") and player_node.is_tactical_sprinting)
		)

	# Determine shoot input based on fire mode
	var shoot_input = false
	match current_stats.fire_type:
		"SEMI_AUTO":
			shoot_input = Input.is_action_just_pressed("shoot")
		"BURST":
			shoot_input = Input.is_action_just_pressed("shoot") or burst_shots_remaining > 0
		"FULL_AUTO":
			shoot_input = Input.is_action_pressed("shoot")

	var wants_to_shoot = (
		shoot_input and
		can_shoot and
		not is_reloading and
		not is_player_sprinting and
		can_use_weapons
	)

	if wants_to_shoot:
		shoot()

func shoot():
	# Cancel plate healing when shooting
	var player_node = camera.get_parent()
	if player_node and player_node.has_method("_cancel_plate_heal"):
		player_node._cancel_plate_heal()

	# Check ammo
	if current_ammo <= 0:
		return

	# Check fire rate
	if time_since_shot < current_stats.fire_rate:
		return

	# Fire bullet
	time_since_shot = 0.0
	time_since_last_shot = 0.0
	current_ammo -= 1

	# Handle burst fire
	if current_stats.fire_type == "BURST" and burst_shots_remaining == 0:
		burst_shots_remaining = current_stats.burst_count - 1

	# Apply recoil
	_apply_recoil()

	# Show muzzle flash
	_show_muzzle_flash()

	# Play shoot sound
	_play_shoot_sound()

	# Fire bullet
	_fire_bullet()

	# Accumulate spread
	current_spread = min(current_spread + current_stats.spread_growth_rate, current_stats.max_spread)

func _update_burst_fire(delta):
	if burst_shots_remaining > 0:
		burst_timer += delta
		if burst_timer >= current_stats.fire_rate:
			burst_timer = 0.0
			burst_shots_remaining -= 1

func _apply_recoil():
	var recoil_multiplier = 1.0 if is_aiming else 0.5

	var kick_vertical = current_stats.vertical_recoil * recoil_multiplier
	var kick_horizontal = randf_range(
		-current_stats.horizontal_recoil,
		current_stats.horizontal_recoil
	) * recoil_multiplier

	# Apply randomness
	kick_vertical *= randf_range(1.0 - current_stats.recoil_randomness * 0.5, 1.0 + current_stats.recoil_randomness * 0.5)
	kick_horizontal *= randf_range(1.0 - current_stats.recoil_randomness * 0.5, 1.0 + current_stats.recoil_randomness * 0.5)

	total_recoil_applied += kick_vertical
	recoil_target_x += kick_vertical
	recoil_target_y += kick_horizontal

func _show_muzzle_flash():
	if muzzle_flash:
		muzzle_flash.light_energy = 2.0 * current_stats.muzzle_flash_size
		muzzle_flash.visible = true
		await get_tree().create_timer(0.05).timeout
		if muzzle_flash:
			muzzle_flash.visible = false

func _play_shoot_sound():
	if not shoot_sound:
		return

	# Check if suppressor is equipped
	var has_suppressor = false
	if weapon_config and weapon_config.equipped_attachments.has("muzzle"):
		var muzzle_id = weapon_config.equipped_attachments["muzzle"]
		if muzzle_id.contains("suppressor"):
			has_suppressor = true

	# Load and play appropriate sound
	var sound_path = "res://sounds/ar-15_supressed.wav" if has_suppressor else "res://sounds/ar-15.wav"
	var sound = load(sound_path)
	if sound:
		shoot_sound.stream = sound
		shoot_sound.play()

func _fire_bullet():
	var total_spread = 0.0

	if not is_aiming:
		total_spread = current_spread

		var player_node = camera.get_parent()
		if player_node:
			var horizontal_velocity = Vector3(player_node.velocity.x, 0, player_node.velocity.z).length()
			total_spread += horizontal_velocity * 0.01  # Movement spread

		total_spread = min(total_spread, current_stats.max_spread)

	# Apply random spread
	var spread_x = randf_range(-total_spread, total_spread)
	var spread_y = randf_range(-total_spread, total_spread)

	# Calculate ray direction
	var space_state = get_world_3d().direct_space_state
	var camera_pos = camera.global_position
	var camera_forward = -camera.global_transform.basis.z
	var camera_right = camera.global_transform.basis.x
	var camera_up = camera.global_transform.basis.y

	var spread_direction = (camera_forward + camera_right * spread_x + camera_up * spread_y).normalized()

	# PHASE 1: Hitscan within effective range
	var effective_range_end = camera_pos + spread_direction * current_stats.effective_range

	# First check for headshot (Area3D check)
	var is_headshot = false
	var headshot_query = PhysicsRayQueryParameters3D.create(camera_pos, effective_range_end)
	headshot_query.collide_with_areas = true
	headshot_query.collide_with_bodies = false
	var headshot_result = space_state.intersect_ray(headshot_query)

	if headshot_result and headshot_result.collider.has_meta("is_headshot_area"):
		is_headshot = true

	# Then check for body hit
	var query = PhysicsRayQueryParameters3D.create(camera_pos, effective_range_end)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var result = space_state.intersect_ray(query)

	if result:
		# Hit something within effective range - instant hitscan with full damage
		_handle_hitscan_impact(result, spread_direction, is_headshot)
	else:
		# No hit within effective range - spawn projectile
		_spawn_projectile(effective_range_end, spread_direction)

func _handle_hitscan_impact(result: Dictionary, direction: Vector3, is_headshot: bool = false):
	"""Handle instant hitscan hit within effective range - always full damage"""
	var hit_point = result.position
	var hit_normal = result.normal
	var collider = result.collider

	var damage = current_stats.damage  # Full damage within effective range

	# Apply headshot multiplier if headshot
	if is_headshot:
		damage *= current_stats.headshot_mult
		print("[HEADSHOT] Damage multiplied by ", current_stats.headshot_mult, "x")

	var distance = camera.global_position.distance_to(hit_point)

	if collider.has_method("take_damage"):
		var player_parent = camera.get_parent()
		if collider != player_parent:
			if player_parent and player_parent.has_method("request_hit_validation"):
				var target_path = collider.get_path()
				var shooter_id = multiplayer.get_unique_id()
				player_parent.request_hit_validation.rpc_id(1, target_path, damage, shooter_id,
					current_stats.armor_damage_mult, current_stats.health_damage_mult, is_headshot)

			var hit_type = "HEADSHOT" if is_headshot else "HITSCAN"
			print("[", hit_type, "] Hit: ", collider.name, " for ", damage, " damage at ", distance, "m (within effective range)")

			# Apply burn effect if incendiary ammo equipped
			_apply_burn_if_incendiary(collider)
		else:
			print("[HITSCAN] Prevented self-damage")
	else:
		print("[HITSCAN] Hit world: ", collider.name, " at ", hit_point)
		_create_bullet_hole(hit_point, hit_normal)

func _spawn_projectile(start_pos: Vector3, direction: Vector3):
	"""Spawn a physical projectile beyond effective range"""
	var projectile_scene = preload("res://bullet_projectile.tscn")
	var projectile = projectile_scene.instantiate()

	# Add to scene tree
	get_tree().root.add_child(projectile)

	# Setup projectile
	var player_parent = camera.get_parent()
	var shooter_id = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1

	# Get ammo type if equipped
	var ammo_type_id = ""
	if weapon_config and weapon_config.equipped_attachments.has("ammo_type"):
		ammo_type_id = weapon_config.equipped_attachments["ammo_type"]

	projectile.setup(
		start_pos,
		direction,
		current_stats.bullet_velocity,
		current_stats.damage,
		current_stats.damage_falloff_rate,
		current_stats.damage_falloff_minimum,
		player_parent,
		shooter_id,
		ammo_type_id,
		current_stats.armor_damage_mult,
		current_stats.health_damage_mult,
		current_stats.headshot_mult
	)

	print("[PROJECTILE] Spawned at ", start_pos, " with velocity ", current_stats.bullet_velocity, " m/s")

func _apply_burn_if_incendiary(target: Node):
	"""Check if incendiary ammo is equipped and apply burn effect to target"""
	if not weapon_config or not weapon_config.equipped_attachments.has("ammo_type"):
		return

	var ammo_id = weapon_config.equipped_attachments["ammo_type"]
	if ammo_id != "ammo_incendiary":
		return

	# Incendiary ammo equipped - apply burn
	var burn_effect = target.get_node_or_null("BurnEffect")

	if not burn_effect:
		# Create burn effect node if it doesn't exist
		burn_effect = Node.new()
		burn_effect.name = "BurnEffect"
		burn_effect.set_script(preload("res://burn_effect.gd"))
		target.add_child(burn_effect)

	# Apply/refresh burn
	if burn_effect.has_method("apply_burn"):
		burn_effect.apply_burn()

func _create_bullet_hole(hit_point: Vector3, hit_normal: Vector3):
	var bullet_hole = MeshInstance3D.new()
	var sphere_mesh = SphereMesh.new()
	sphere_mesh.radius = 0.05
	sphere_mesh.height = 0.1
	bullet_hole.mesh = sphere_mesh

	get_tree().root.add_child(bullet_hole)
	bullet_hole.global_position = hit_point + hit_normal * 0.01

##############################################################################
# RECOIL SMOOTHING & RECOVERY
##############################################################################

func _update_recoil_smoothing(delta):
	var player_node = camera.get_parent()

	time_since_last_shot += delta

	var is_shooting = time_since_last_shot < 0.2
	if is_shooting and not is_currently_shooting:
		_start_shooting_session()
	if not is_shooting and is_currently_shooting:
		_end_shooting_session()

	# Apply recoil smoothing
	var prev_x = recoil_current_x
	var prev_y = recoil_current_y

	recoil_current_x = lerp(recoil_current_x, recoil_target_x, 20.0 * delta)
	recoil_current_y = lerp(recoil_current_y, recoil_target_y, 20.0 * delta)

	var delta_x = recoil_current_x - prev_x
	var delta_y = recoil_current_y - prev_y

	camera.rotation.x += delta_x
	if player_node:
		player_node.rotation.y += delta_y

	if is_recovering:
		_apply_recovery(delta)

func _start_shooting_session():
	is_currently_shooting = true
	is_recovering = false
	shooting_start_camera_x = camera.rotation.x
	total_recoil_applied = 0.0
	recovery_current = 0.0
	recovery_target = 0.0

func _end_shooting_session():
	is_currently_shooting = false

	var expected_camera_x = shooting_start_camera_x + total_recoil_applied
	var actual_camera_x = camera.rotation.x
	var player_compensation = expected_camera_x - actual_camera_x
	var recovery_needed = total_recoil_applied - player_compensation

	recoil_target_y = 0.0
	recoil_current_y = 0.0

	if recovery_needed > 0.01:
		is_recovering = true
		recovery_target = recovery_needed
		recovery_current = 0.0

func _apply_recovery(delta):
	if recovery_target <= 0.0:
		is_recovering = false
		return

	var prev_recovery = recovery_current
	recovery_current = lerp(recovery_current, recovery_target, current_stats.recoil_recovery_speed * delta)
	var recovery_step = recovery_current - prev_recovery

	camera.rotation.x -= recovery_step

	if abs(recovery_target - recovery_current) < 0.001:
		is_recovering = false
		recovery_current = 0.0
		recovery_target = 0.0

##############################################################################
# SPREAD SYSTEM
##############################################################################

func _update_spread(delta):
	var is_shooting = Input.is_action_pressed("shoot") and not is_reloading

	if not is_shooting and current_spread > 0.0:
		current_spread = max(0.0, current_spread - current_stats.spread_recovery_rate * delta)

##############################################################################
# HUD UPDATES
##############################################################################

func _update_hud():
	if ammo_count_label:
		if is_reloading:
			ammo_count_label.text = "RELOADING..."
		else:
			ammo_count_label.text = "%d / %d" % [current_ammo, current_stats.mag_capacity]

	if weapon_name_label:
		weapon_name_label.text = weapon_config.weapon_name if weapon_config else "WEAPON"
