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
@onready var muzzle_flash: Node3D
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

# Melee charge attack (for knife)
var is_charging_attack: bool = false
var charge_start_time: float = 0.0
var charge_duration: float = 0.0
const MAX_CHARGE_TIME: float = 2.0  # 2 seconds to fully charge
const MAX_CHARGE_DAMAGE: float = 125.0  # Maximum charged damage
const MIN_CHARGE_DAMAGE: float = 58.0  # Minimum (uncharged) damage

# Melee deflection (for katana)
var is_deflecting: bool = false
var deflection_start_time: float = 0.0
var deflection_duration: float = 0.0
var deflection_cooldown_remaining: float = 0.0
const MAX_DEFLECTION_TIME: float = 3.0  # 3 seconds max deflection
const DEFLECTION_COOLDOWN: float = 10.0  # 10 second cooldown

# Attachment nodes
var attachment_nodes: Dictionary = {}

# Procedural animation settings
var view_sway_intensity: float = 5.0  # Looking around tilt intensity
var strafe_sway_intensity: float = -5  # Strafing movement intensity
var shooting_recoil_visual_intensity: float = 2.0  # Visual shooting recoil intensity
var ads_sway_multiplier: float = 0.2  # Sway intensity when aiming (0.0 - 1.0, lower = less sway)

# Vertical velocity sway settings
var vertical_sway_intensity: float = 1.5  # How much gun moves based on vertical velocity (multiplier)
var vertical_sway_max: float = 0.08  # Maximum vertical offset from velocity
var vertical_sway_velocity_scale: float = 20.0  # Velocity to reach max sway

# Procedural animation state
var previous_camera_rotation: Vector2 = Vector2.ZERO  # Previous camera rotation for view sway
var sway_position_offset: Vector3 = Vector3.ZERO  # Current sway position offset
var sway_rotation_offset: Vector3 = Vector3.ZERO  # Current sway rotation offset
var shooting_visual_recoil: float = 0.0  # Visual recoil offset from shooting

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
	# Get camera reference (optional - may be null in preview mode)
	camera = get_parent() as Camera3D
	if not camera:
		print("[BaseWeapon] Running in preview mode (no camera)")
		# Preview mode - weapon not attached to camera

	# Create raycast if it doesn't exist
	if not has_node("RayCast3D"):
		raycast = RayCast3D.new()
		raycast.name = "RayCast3D"
		add_child(raycast)
	else:
		raycast = $RayCast3D

	# Create muzzle flash - replace old OmniLight3D if it exists
	if has_node("MuzzleFlash"):
		var old_flash = get_node("MuzzleFlash")
		# If it's the old OmniLight3D type, remove it
		if old_flash is OmniLight3D:
			old_flash.queue_free()
			remove_child(old_flash)

	if not has_node("MuzzleFlash"):
		# Load muzzle flash particle scene
		var muzzle_flash_scene = load("res://muzzle_flash.tscn")
		if muzzle_flash_scene:
			muzzle_flash = muzzle_flash_scene.instantiate()
			muzzle_flash.name = "MuzzleFlash"
			muzzle_flash.scale = Vector3(0.2, 0.2, 0.2)  # Scale down to 20%
			add_child(muzzle_flash)

			# Position at muzzle attachment point if it exists
			var muzzle_point = get_node_or_null("MuzzleAttachmentPoint")
			if muzzle_point:
				muzzle_flash.position = muzzle_point.position
			else:
				# Default muzzle position (forward from weapon)
				muzzle_flash.position = Vector3(0, 0, -0.5)

			# Set particles to one_shot mode so they don't loop
			var muzzle_planes = muzzle_flash.get_node_or_null("MuzzlePlanes")
			var muzzle_cone = muzzle_flash.get_node_or_null("MuzzleCone")
			if muzzle_planes and muzzle_planes is GPUParticles3D:
				muzzle_planes.one_shot = true
				muzzle_planes.emitting = false
			if muzzle_cone and muzzle_cone is GPUParticles3D:
				muzzle_cone.one_shot = true
				muzzle_cone.emitting = false

			# Add light component to the muzzle flash
			var flash_light = OmniLight3D.new()
			flash_light.name = "FlashLight"
			flash_light.light_energy = 2.0
			flash_light.light_color = Color(1.0, 0.8, 0.4)
			flash_light.omni_range = 3.0
			flash_light.visible = false
			muzzle_flash.add_child(flash_light)
			print("[WEAPON] Created new muzzle flash particle system")
		else:
			print("[WEAPON] Failed to load muzzle_flash.tscn!")
	else:
		muzzle_flash = $MuzzleFlash
		print("[WEAPON] Using existing MuzzleFlash node")

	# Get shoot sound reference
	if not has_node("ShootSound"):
		shoot_sound = AudioStreamPlayer3D.new()
		shoot_sound.name = "ShootSound"
		shoot_sound.max_distance = 50.0
		shoot_sound.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
		add_child(shoot_sound)
	else:
		shoot_sound = $ShootSound

	# Get UI references if they exist (only in gameplay mode)
	if camera:
		if camera.has_node("UI/WeaponHUD/WeaponName"):
			weapon_name_label = camera.get_node("UI/WeaponHUD/WeaponName")
		if camera.has_node("UI/WeaponHUD/AmmoCount"):
			ammo_count_label = camera.get_node("UI/WeaponHUD/AmmoCount")

	# Set initial position
	position = HIP_POSITION

	# Start hidden in gameplay mode, visible in preview mode
	visible = not camera  # Visible if no camera (preview mode)

## Initialize weapon from config
func initialize(config: WeaponConfig):
	weapon_config = config

	# Set node name to weapon name for pickup system
	name = weapon_config.weapon_name.replace(" ", "").replace("-", "")

	# Calculate final stats
	_calculate_final_stats()

	# Debug: Check crouch stat
	print("[STAT DEBUG] After calculating stats, crouch_recoil_mult = ", current_stats.crouch_recoil_mult)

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
	print("[ATTACHMENT DEBUG] Equipped attachments: ", config.equipped_attachments)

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
			_apply_attachment_modifiers(attachment, attachment_id)

func _apply_attachment_modifiers(attachment: AttachmentData, attachment_id: String):
	"""Apply attachment stat modifiers, with weapon-specific overrides if defined"""
	# Check if this weapon has overrides for this attachment
	var stat_modifiers = attachment.stat_modifiers
	if weapon_config and weapon_config.attachment_stat_overrides.has(attachment_id):
		# Use weapon-specific overrides instead of default attachment modifiers
		var overrides = weapon_config.attachment_stat_overrides[attachment_id]
		# Convert override format to modifier format
		stat_modifiers = {}
		for stat_name in overrides:
			stat_modifiers[stat_name] = {
				"type": "override",
				"value": overrides[stat_name]
			}
		print("Applied weapon-specific override for ", attachment_id, ": ", overrides)

	for stat_name in stat_modifiers:
		var modifier = stat_modifiers[stat_name]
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
	print("[ATTACHMENT DEBUG] Sorted attachment order: ", sorted_attachments)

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
	print("[SPAWN DEBUG] Attempting to spawn: ", attachment.attachment_name, " (slot: ", slot_name, ")")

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
	var has_mount_point = not attachment.mount_point.is_empty()
	var has_parent_slot = not attachment.parent_attachment_slot.is_empty()

	if has_parent_slot:
		# Try to chain to parent attachment
		use_automatic_positioning = true
		if attachment_nodes.has(attachment.parent_attachment_slot):
			parent_node = attachment_nodes[attachment.parent_attachment_slot]
			print("  → Chaining ", attachment.attachment_name, " to ", attachment.parent_attachment_slot)
		else:
			# Parent not found - check for fallback (e.g., "bolt" when "rail" is missing for foregrips)
			var fallback_parent = _get_attachment_parent_fallback(attachment.parent_attachment_slot, attachment.attachment_slot)
			if fallback_parent and attachment_nodes.has(fallback_parent):
				parent_node = attachment_nodes[fallback_parent]
				print("  → Parent '", attachment.parent_attachment_slot, "' not found, using fallback '", fallback_parent, "'")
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
		"bolt": return "BoltAttachmentPoint"  # Bolt attachment for pump shotguns
		"rear_grip": return "RearGripAttachmentPoint"
		"foregrip": return "ForeGripAttachmentPoint"  # Note: Capital G to match Blender naming
		"underbarrel": return "UnderBarrelAttachmentPoint"  # Capital B to match Blender naming
		"magazine": return "MagazineAttachmentPoint"
		"hop_up": return "HopUpAttachmentPoint"
		"ammo_type": return "AmmoAttachmentPoint"
		_: return ""

func _get_attachment_parent_fallback(parent_slot: String, attachment_slot: String) -> String:
	"""Get fallback parent slot for attachments when the requested parent doesn't exist
	For example, foregrips normally chain to 'rail', but on shotguns they should chain to 'bolt'
	Underbarrels don't get a fallback and mount directly to the base"""

	# Only foregrips get fallback mounting when rail is missing
	if parent_slot == "rail" and attachment_slot == "foregrip":
		# Foregrip looking for rail but rail doesn't exist -> try bolt (shotgun)
		return "bolt"
	elif parent_slot == "bolt" and attachment_slot == "foregrip":
		# Foregrip looking for bolt but bolt doesn't exist -> try rail (rifle)
		return "rail"

	# All other attachments (including underbarrel) get no fallback and mount to base
	return ""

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
	"""Apply cosmetic customizations (materials, decals, charms, etc.)"""
	if not weapon_config:
		return

	# Apply material colors
	_apply_materials()

	# TODO: Future cosmetic features
	# - Add decals
	# - Add charms
	# - Setup tracers
	# - Setup reactive animations

func _apply_materials():
	"""Apply primary, secondary, and emissive material presets to weapon mesh"""
	if not weapon_config:
		return

	# Get material preset IDs from config
	var primary_id = weapon_config.primary_material
	var secondary_id = weapon_config.secondary_material
	var emissive_id = weapon_config.emissive_material

	# Get material presets from MaterialDatabase
	var primary_preset = MaterialDatabase.get_material_preset(primary_id)
	var secondary_preset = MaterialDatabase.get_material_preset(secondary_id)
	var emissive_preset = MaterialDatabase.get_material_preset(emissive_id)

	# Find all MeshInstance3D nodes in weapon hierarchy
	var mesh_instances = _get_all_mesh_instances(self)

	for mesh_instance in mesh_instances:
		if not mesh_instance is MeshInstance3D:
			continue

		# Apply materials based on surface count
		var surface_count = mesh_instance.get_surface_override_material_count()
		if surface_count == 0 and mesh_instance.mesh:
			surface_count = mesh_instance.mesh.get_surface_count()

		for surface_idx in range(surface_count):
			# Get existing material to preserve properties like textures
			var existing_material = mesh_instance.get_surface_override_material(surface_idx)
			if not existing_material:
				existing_material = mesh_instance.mesh.surface_get_material(surface_idx)

			# Determine material type by checking material name first, then fall back to surface index
			var material_name = ""
			if existing_material:
				material_name = existing_material.resource_name.to_lower()

			var is_primary = material_name.contains("primary") or material_name.contains("mat_primary")
			var is_secondary = material_name.contains("secondary") or material_name.contains("mat_secondary")
			var is_emissive = material_name.contains("emissive") or material_name.contains("mat_emissive")

			# Determine which preset to use
			var preset: MaterialDatabase.MaterialPreset
			if is_emissive or (not is_primary and not is_secondary and surface_idx == 2):
				preset = emissive_preset
			elif is_secondary or (not is_primary and not is_emissive and surface_idx == 1):
				preset = secondary_preset
			else:
				preset = primary_preset

			# Create material from preset
			var material: Material = _create_material_from_preset(preset, existing_material, is_emissive)

			# Set material
			mesh_instance.set_surface_override_material(surface_idx, material)

	print("Applied materials: Primary=", primary_id, " Secondary=", secondary_id, " Emissive=", emissive_id)

func _create_material_from_preset(preset: MaterialDatabase.MaterialPreset, existing_material: Material, is_emissive: bool) -> Material:
	"""Create a material from a preset, preserving existing texture properties"""
	if preset.type == MaterialDatabase.MaterialType.RESOURCE:
		# Load and use the material resource
		var mat = MaterialDatabase.create_material_for_preset(preset)
		return mat
	else:
		# Create a color-based StandardMaterial3D
		var material = StandardMaterial3D.new()

		# Copy properties from existing material if it exists and is a StandardMaterial3D
		if existing_material and existing_material is StandardMaterial3D:
			# Copy texture properties
			material.albedo_texture = existing_material.albedo_texture
			material.metallic_texture = existing_material.metallic_texture
			material.roughness_texture = existing_material.roughness_texture
			material.normal_texture = existing_material.normal_texture
			# Only copy shading mode and cull mode
			material.shading_mode = existing_material.shading_mode
			material.cull_mode = existing_material.cull_mode

		# Only apply color tint if there's no albedo texture (preserve textured materials)
		var has_texture = material.albedo_texture != null
		if not has_texture:
			material.albedo_color = preset.color_value

		# Apply emissive properties if needed
		if is_emissive:
			material.emission_enabled = true
			material.emission = preset.color_value
			material.emission_energy_multiplier = 1.5
		else:
			material.emission_enabled = false

		return material

##############################################################################
# MAIN UPDATE LOOP
##############################################################################

func _process(delta):
	if not visible or not current_stats:
		return

	# Skip gameplay logic in preview mode (no camera)
	if not camera:
		return

	# Don't process if player has inventory open
	var player_node = camera.get_parent()
	if player_node and player_node.get("inventory_open") and player_node.inventory_open:
		return

	# Update timers
	time_since_shot += delta

	# Tick down deflection cooldown
	if deflection_cooldown_remaining > 0:
		deflection_cooldown_remaining -= delta

	# Update systems
	_update_reload(delta)
	_update_aiming()
	_update_procedural_animations(delta)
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
# PROCEDURAL ANIMATIONS
##############################################################################

func _wrap_angle(angle: float) -> float:
	"""Wrap angle to range [-PI, PI] to prevent rotation jump issues"""
	while angle > PI:
		angle -= TAU
	while angle < -PI:
		angle += TAU
	return angle

func _update_procedural_animations(delta):
	"""Update procedural weapon sway and animations"""
	var player_node = camera.get_parent()

	# Apply ADS multiplier to reduce sway when aiming
	var sway_mult = ads_sway_multiplier if is_aiming else 1.0

	# === VIEW SWAY (Looking around) ===
	# Calculate camera rotation delta with proper angle wrapping
	var current_camera_rotation = Vector2(camera.rotation.x, player_node.rotation.y if player_node else 0)

	# Calculate wrapped angle difference to prevent flicking at rotation boundaries
	var rotation_delta = Vector2(
		_wrap_angle(current_camera_rotation.x - previous_camera_rotation.x),
		_wrap_angle(current_camera_rotation.y - previous_camera_rotation.y)
	)

	# Clamp delta to prevent extreme sway from rapid movements
	rotation_delta.x = clamp(rotation_delta.x, -0.1, 0.1)
	rotation_delta.y = clamp(rotation_delta.y, -0.1, 0.1)

	previous_camera_rotation = current_camera_rotation

	# Apply view sway tilt (gun tilts opposite to camera rotation)
	var target_view_tilt = Vector3(
		-rotation_delta.x * 50.0 * view_sway_intensity * sway_mult,  # Pitch tilt
		rotation_delta.y * 30.0 * view_sway_intensity * sway_mult,   # Yaw tilt
		-rotation_delta.y * 20.0 * view_sway_intensity * sway_mult   # Roll tilt (gun leans into turns)
	)

	# === STRAFE SWAY (Movement) ===
	var target_strafe_offset = Vector3.ZERO
	var target_strafe_tilt = Vector3.ZERO

	if player_node:
		# Get horizontal velocity
		var horizontal_velocity = Vector3(player_node.velocity.x, 0, player_node.velocity.z)
		var local_velocity = horizontal_velocity.rotated(Vector3.UP, -player_node.rotation.y)

		# Strafe sway - gun moves opposite to strafe direction
		target_strafe_offset = Vector3(
			-local_velocity.x * 0.001 * strafe_sway_intensity * sway_mult,  # Left/right offset
			0,
			0
		)

		# Strafe tilt - gun tilts into the strafe direction
		target_strafe_tilt = Vector3(
			0,
			0,
			local_velocity.x * 0.5 * strafe_sway_intensity * sway_mult  # Roll tilt when strafing
		)

	# === SHOOTING VISUAL RECOIL ===
	# Decay shooting recoil
	shooting_visual_recoil = lerp(shooting_visual_recoil, 0.0, 15.0 * delta)

	var target_shooting_offset = Vector3(0, 0, shooting_visual_recoil)
	var target_shooting_tilt = Vector3(shooting_visual_recoil * -100.0, 0, 0)

	# === VERTICAL VELOCITY SWAY ===
	var target_vertical_offset = Vector3.ZERO
	if player_node:
		# Get vertical velocity (positive = going up, negative = falling down)
		var vertical_velocity = player_node.velocity.y

		# Normalize velocity to 0-1 range based on scale
		var velocity_normalized = clamp(abs(vertical_velocity) / vertical_sway_velocity_scale, 0.0, 1.0)
		var vertical_offset = velocity_normalized * vertical_sway_max

		# Falling (negative velocity) → gun moves UP (positive Y offset)
		# Rising (positive velocity) → gun moves DOWN (negative Y offset)
		var direction = -sign(vertical_velocity)  # Invert: falling = up, rising = down

		target_vertical_offset = Vector3(
			0,
			direction * vertical_offset * vertical_sway_intensity * sway_mult,
			0
		)

	# === COMBINE ALL SWAY ===
	var target_sway_rotation = target_view_tilt + target_strafe_tilt + target_shooting_tilt
	var target_sway_position = target_strafe_offset + target_shooting_offset + target_vertical_offset

	# Smooth interpolation
	sway_rotation_offset = sway_rotation_offset.lerp(target_sway_rotation, 10.0 * delta)
	sway_position_offset = sway_position_offset.lerp(target_sway_position, 8.0 * delta)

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

	# Apply procedural sway offsets
	position = position.lerp(target_pos + sway_position_offset, ANIM_TRANSITION_SPEED * delta)
	rotation_degrees = rotation_degrees.lerp(target_rot + sway_rotation_offset, ANIM_TRANSITION_SPEED * delta)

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

	# Handle melee special abilities (right-click)
	if current_stats.fire_type == "MELEE":
		var weapon_id = weapon_config.weapon_id if weapon_config else ""

		# KATANA: Deflection mode
		if weapon_id == "katana":
			if Input.is_action_pressed("aim") and deflection_cooldown_remaining <= 0:  # Right-click to deflect
				if not is_deflecting:
					is_deflecting = true
					deflection_start_time = Time.get_ticks_msec() / 1000.0
					print("[KATANA] Deflection activated!")
				deflection_duration = (Time.get_ticks_msec() / 1000.0) - deflection_start_time

				# End deflection after max duration
				if deflection_duration >= MAX_DEFLECTION_TIME:
					is_deflecting = false
					deflection_cooldown_remaining = DEFLECTION_COOLDOWN
					deflection_duration = 0.0
					print("[KATANA] Deflection ended (max duration)")
			elif is_deflecting:  # Released right-click early
				is_deflecting = false
				deflection_cooldown_remaining = DEFLECTION_COOLDOWN
				deflection_duration = 0.0
				print("[KATANA] Deflection ended (released) - Cooldown: ", DEFLECTION_COOLDOWN, "s")

		# KNIFE: Charge attack
		elif weapon_id == "knife":
			if Input.is_action_pressed("aim"):  # Right-click to charge
				if not is_charging_attack:
					is_charging_attack = true
					charge_start_time = Time.get_ticks_msec() / 1000.0
				charge_duration = (Time.get_ticks_msec() / 1000.0) - charge_start_time
				charge_duration = min(charge_duration, MAX_CHARGE_TIME)
			elif is_charging_attack:  # Released right-click
				# Execute charged attack
				_melee_attack_charged(charge_duration)
				is_charging_attack = false
				charge_duration = 0.0

	# Determine shoot input based on fire mode
	var shoot_input = false
	match current_stats.fire_type:
		"SEMI_AUTO":
			shoot_input = Input.is_action_just_pressed("shoot")
		"BURST":
			shoot_input = Input.is_action_just_pressed("shoot") or burst_shots_remaining > 0
		"FULL_AUTO":
			shoot_input = Input.is_action_pressed("shoot")
		"MELEE":
			shoot_input = Input.is_action_just_pressed("shoot") and not is_charging_attack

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

	# Handle melee attacks differently
	if current_stats.fire_type == "MELEE":
		_melee_attack()
		return

	# Check ammo
	if current_ammo <= 0:
		return

	# Check fire rate (apply ADS multiplier if aiming)
	var actual_fire_rate = current_stats.fire_rate
	if is_aiming:
		actual_fire_rate *= current_stats.ads_fire_rate_mult

	# For burst fire, use burst_timer for follow-up shots, time_since_shot for initial shot
	if current_stats.fire_type == "BURST":
		if burst_shots_remaining > 0:
			# Currently in a burst - check burst_fire_rate for next shot
			if burst_timer < current_stats.burst_fire_rate:
				return
		else:
			# Starting a new burst - check fire_rate cooldown
			if time_since_shot < actual_fire_rate:
				return
	else:
		# Non-burst weapons use time_since_shot
		if time_since_shot < actual_fire_rate:
			return

	# Fire bullet
	time_since_last_shot = 0.0
	current_ammo -= 1

	# Handle burst fire
	if current_stats.fire_type == "BURST":
		if burst_shots_remaining == 0:
			# Starting a new burst
			burst_shots_remaining = current_stats.burst_count - 1
			burst_timer = 0.0
			time_since_shot = 0.0  # Only reset cooldown when starting new burst
		else:
			# Firing a follow-up burst shot
			burst_timer = 0.0
			burst_shots_remaining -= 1
			# Only reset time_since_shot after the LAST burst shot
			if burst_shots_remaining == 0:
				time_since_shot = 0.0
	else:
		# Non-burst weapons reset time_since_shot every shot
		time_since_shot = 0.0

	# Apply recoil
	_apply_recoil()

	# Apply visual recoil (weapon kickback animation)
	shooting_visual_recoil += 0.02 * shooting_recoil_visual_intensity

	# Show muzzle flash
	_show_muzzle_flash()

	# Play shoot sound
	_play_shoot_sound()

	# Fire bullet
	_fire_bullet()

	# Accumulate spread
	current_spread = min(current_spread + current_stats.spread_growth_rate, current_stats.max_spread)

func _update_burst_fire(delta):
	# Just increment the burst timer - the counter is managed in shoot()
	if burst_shots_remaining > 0:
		burst_timer += delta

func _apply_recoil():
	var recoil_multiplier = 1.0 if is_aiming else 0.5

	# Apply crouch recoil reduction
	var player_node = camera.get_parent()
	if player_node:
		# Check movement_state: CROUCHING = 3, PRONE = 4
		var movement_state = player_node.get("movement_state")
		var is_crouching = (movement_state == 3 or movement_state == 4)
		print("[RECOIL DEBUG] Movement state: ", movement_state, " | crouch_recoil_mult stat: ", current_stats.crouch_recoil_mult)
		if is_crouching:
			recoil_multiplier *= current_stats.crouch_recoil_mult

	print("[RECOIL DEBUG] Aiming: ", is_aiming, " | Crouching: ", (player_node.get("movement_state") == 3 or player_node.get("movement_state") == 4) if player_node else false, " | Final multiplier: ", recoil_multiplier)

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
	if not muzzle_flash:
		print("[MUZZLE FLASH] No muzzle_flash node found!")
		return

	# Check if flashhider is equipped
	var has_flashhider = false
	if weapon_config and weapon_config.equipped_attachments.has("muzzle"):
		var muzzle_id = weapon_config.equipped_attachments["muzzle"]
		if muzzle_id.contains("flashhider") or muzzle_id.contains("flash_hider"):
			has_flashhider = true
			print("[MUZZLE FLASH] Flashhider equipped, hiding flash")

	# Trigger particle effects
	var muzzle_planes = muzzle_flash.get_node_or_null("MuzzlePlanes")
	var muzzle_cone = muzzle_flash.get_node_or_null("MuzzleCone")

	print("[MUZZLE FLASH] MuzzlePlanes found: ", muzzle_planes != null)
	print("[MUZZLE FLASH] MuzzleCone found: ", muzzle_cone != null)

	if not has_flashhider:
		# Show particles only if no flashhider (one_shot mode)
		if muzzle_planes and muzzle_planes is GPUParticles3D:
			muzzle_planes.restart()
			print("[MUZZLE FLASH] Started MuzzlePlanes")
		if muzzle_cone and muzzle_cone is GPUParticles3D:
			muzzle_cone.restart()
			print("[MUZZLE FLASH] Started MuzzleCone")

		# Show light only if no flashhider
		var flash_light = muzzle_flash.get_node_or_null("FlashLight")
		if flash_light:
			flash_light.light_energy = 2.0 * current_stats.muzzle_flash_size
			flash_light.visible = true
			print("[MUZZLE FLASH] Light visible")
			await get_tree().create_timer(0.05).timeout
			if flash_light:
				flash_light.visible = false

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
	"""Fire projectile(s) with spread - supports shotgun pellet system"""
	var total_spread = 0.0

	# Add base inherent spread (for shotguns)
	total_spread = current_stats.base_spread

	# Add shooting spread
	total_spread += current_spread

	var player_node = camera.get_parent()
	if player_node:
		var horizontal_velocity = Vector3(player_node.velocity.x, 0, player_node.velocity.z).length()
		total_spread += horizontal_velocity * 0.01  # Movement spread

	total_spread = min(total_spread, current_stats.max_spread)

	# Get pellet count (1 for normal guns, 8+ for shotguns)
	var pellet_count = current_stats.pellet_count if current_stats.pellet_count > 0 else 1

	# Handle ADS spread differently for shotguns vs rifles
	if is_aiming:
		if pellet_count > 1:
			# Shotguns: Reduce spread but don't eliminate it
			total_spread *= 0.5  # 50% spread reduction when aiming
		else:
			# Rifles/SMGs: Perfect accuracy when aiming
			total_spread = 0.0

	# Calculate shot origin
	var camera_pos = camera.global_position
	var camera_forward = -camera.global_transform.basis.z
	var camera_right = camera.global_transform.basis.x
	var camera_up = camera.global_transform.basis.y

	# Fire pellets (1 for normal guns, multiple for shotguns)
	for i in range(pellet_count):
		# Apply random spread for each pellet
		var spread_x = randf_range(-total_spread, total_spread)
		var spread_y = randf_range(-total_spread, total_spread)

		var spread_direction = (camera_forward + camera_right * spread_x + camera_up * spread_y).normalized()

		# Spawn projectile
		_spawn_projectile(camera_pos, spread_direction)

func _spawn_projectile(start_pos: Vector3, direction: Vector3):
	"""Spawn a physical projectile with gravity and damage falloff"""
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

	# Calculate damage per pellet (total damage divided by pellet count)
	var pellet_count = current_stats.pellet_count if current_stats.pellet_count > 0 else 1
	var projectile_damage = current_stats.damage / float(pellet_count)

	# Get weapon display name
	var wpn_name = weapon_config.weapon_id if weapon_config else "Unknown"

	projectile.setup(
		start_pos,
		direction,
		current_stats.bullet_velocity,
		projectile_damage,
		current_stats.effective_range,
		current_stats.damage_falloff_rate,
		current_stats.damage_falloff_minimum,
		current_stats.bullet_drop,
		player_parent,
		shooter_id,
		ammo_type_id,
		current_stats.armor_damage_mult,
		current_stats.health_damage_mult,
		current_stats.headshot_mult,
		wpn_name
	)

	# Spawn tracer for local player only (visual projectile from muzzle)
	if player_parent and player_parent.get("is_local_player") and player_parent.is_local_player:
		var muzzle_pos = muzzle_flash.global_position if muzzle_flash else start_pos

		# Calculate target point where bullet is aimed
		var target_point = start_pos + direction * 1000.0

		# Calculate direction from muzzle to target (so tracer converges with bullet)
		var tracer_direction = (target_point - muzzle_pos).normalized()

		_spawn_tracer(muzzle_pos, tracer_direction)

	print("[PROJECTILE] Spawned with velocity ", current_stats.bullet_velocity, " m/s, drop ", current_stats.bullet_drop, " m/s^2")

func _melee_attack():
	"""Perform a melee attack using raycast"""
	# Check attack rate
	if time_since_shot < current_stats.fire_rate:
		return

	time_since_shot = 0.0
	time_since_last_shot = 0.0

	# Create raycast for melee hit detection
	var camera_pos = camera.global_position
	var camera_forward = -camera.global_transform.basis.z
	var melee_range = current_stats.effective_range  # Use effective_range for melee range

	var space_state = get_world_3d().direct_space_state
	var ray_query = PhysicsRayQueryParameters3D.create(
		camera_pos,
		camera_pos + camera_forward * melee_range
	)

	var player_node = camera.get_parent()
	if player_node:
		ray_query.exclude = [player_node]
	ray_query.collision_mask = 1

	var result = space_state.intersect_ray(ray_query)

	if result:
		var hit_point = result.position
		var collider = result.collider

		# Check if this is a headshot
		var is_headshot = false
		if collider.has_meta("is_headshot_area"):
			is_headshot = true
			# Get the actual entity (parent of headshot area)
			collider = collider.get_parent()

		# Get the target path for RPC
		var target_path = collider.get_path()

		# Get shooter ID
		var shooter_id = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1

		# Get weapon name
		var wpn_name = weapon_config.weapon_name if weapon_config else "Knife"

		# Apply damage through hit validation system
		if player_node and player_node.has_method("request_hit_validation"):
			player_node.request_hit_validation.rpc_id(1,
				target_path,
				current_stats.damage,
				shooter_id,
				current_stats.armor_damage_mult,
				current_stats.health_damage_mult,
				is_headshot,
				wpn_name
			)

			print("Melee Hit: ", collider.name, " Damage: ", current_stats.damage, " Headshot: ", is_headshot)

func _melee_attack_charged(charge_time: float):
	"""Perform a charged melee attack with damage based on charge time"""
	# Check attack rate
	if time_since_shot < current_stats.fire_rate:
		return

	time_since_shot = 0.0
	time_since_last_shot = 0.0

	# Calculate damage based on charge time (linear interpolation)
	var charge_percent = charge_time / MAX_CHARGE_TIME
	var charged_damage = lerp(MIN_CHARGE_DAMAGE, MAX_CHARGE_DAMAGE, charge_percent)

	print("[CHARGED ATTACK] Charge time: ", charge_time, "s (", charge_percent * 100, "%) | Damage: ", charged_damage)

	# Create raycast for melee hit detection
	var camera_pos = camera.global_position
	var camera_forward = -camera.global_transform.basis.z
	var melee_range = current_stats.effective_range  # Use effective_range for melee range

	var space_state = get_world_3d().direct_space_state
	var ray_query = PhysicsRayQueryParameters3D.create(
		camera_pos,
		camera_pos + camera_forward * melee_range
	)

	var player_node = camera.get_parent()
	if player_node:
		ray_query.exclude = [player_node]
	ray_query.collision_mask = 1

	var result = space_state.intersect_ray(ray_query)

	if result:
		var hit_point = result.position
		var collider = result.collider

		# Check if this is a headshot
		var is_headshot = false
		if collider.has_meta("is_headshot_area"):
			is_headshot = true
			# Get the actual entity (parent of headshot area)
			collider = collider.get_parent()

		# Get the target path for RPC
		var target_path = collider.get_path()

		# Get shooter ID
		var shooter_id = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1

		# Get weapon name
		var wpn_name = weapon_config.weapon_name if weapon_config else "Knife"

		# Apply damage through hit validation system
		if player_node and player_node.has_method("request_hit_validation"):
			player_node.request_hit_validation.rpc_id(1,
				target_path,
				charged_damage,  # Use charged damage instead of base damage
				shooter_id,
				current_stats.armor_damage_mult,
				current_stats.health_damage_mult,
				is_headshot,
				wpn_name
			)

			print("Charged Melee Hit: ", collider.name, " Damage: ", charged_damage, " Headshot: ", is_headshot)

func is_blocking_sprint() -> bool:
	"""Returns true if weapon is blocking sprint (e.g., charging attack, deflecting)"""
	return is_charging_attack or is_deflecting

func _spawn_tracer(muzzle_pos: Vector3, direction: Vector3):
	"""Spawn a visual tracer projectile from muzzle with same physics as bullet"""
	var tracer_scene = preload("res://bullet_tracer.tscn")
	var tracer = tracer_scene.instantiate()

	# Add to world
	get_tree().root.add_child(tracer)

	# Setup tracer with same velocity and drop as bullet (visual only, no collision)
	tracer.setup(muzzle_pos, direction, current_stats.bullet_velocity, current_stats.bullet_drop)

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

func get_total_spread() -> float:
	"""Get total weapon spread for crosshair visualization"""
	if not current_stats:
		return 0.0

	var total_spread = 0.0

	# Get pellet count to determine weapon type
	var pellet_count = current_stats.pellet_count if current_stats.pellet_count > 0 else 1

	# Add base inherent spread (for hipfire)
	total_spread = current_stats.base_spread

	if not is_aiming:
		# Hipfire: Add accumulated spread from firing
		total_spread += current_spread

		# Add movement spread if we have a camera/player
		if camera:
			var player_node = camera.get_parent()
			if player_node:
				var horizontal_velocity = Vector3(player_node.velocity.x, 0, player_node.velocity.z).length()
				total_spread += horizontal_velocity * 0.01  # Movement spread

		total_spread = min(total_spread, current_stats.max_spread)
	else:
		# ADS behavior
		if pellet_count > 1:
			# Shotguns: Reduce spread but don't eliminate it
			total_spread *= 0.5
		else:
			# Rifles/SMGs: Perfect accuracy when aiming
			total_spread = 0.0

	return total_spread

func _update_spread(delta):
	# Determine if we should prevent spread recovery
	var is_actively_shooting = false

	if current_stats.fire_mode == "FULL_AUTO":
		# Full-auto: Only prevent recovery if button is held down
		is_actively_shooting = Input.is_action_pressed("shoot")
	else:
		# Semi-auto/Burst: Allow immediate recovery after firing
		# Only prevent recovery for a brief moment (0.05s) to avoid instant recovery
		is_actively_shooting = time_since_shot < 0.05

	if not is_actively_shooting and current_spread > 0.0:
		current_spread = max(0.0, current_spread - current_stats.spread_recovery_rate * delta)

##############################################################################
# HUD UPDATES
##############################################################################

func _update_hud():
	if ammo_count_label:
		if current_stats.fire_type == "MELEE":
			ammo_count_label.text = "MELEE"
		elif is_reloading:
			ammo_count_label.text = "RELOADING..."
		else:
			ammo_count_label.text = "%d / %d" % [current_ammo, current_stats.mag_capacity]

	if weapon_name_label:
		weapon_name_label.text = weapon_config.weapon_name if weapon_config else "WEAPON"
