##############################################################################
# Tactical Grenade - Flash/Slow Grenade
# Bouncy grenade that explodes 0.25s after first bounce
# Slows and flashes enemies in radius
##############################################################################

extends RigidBody3D

# Grenade settings
const BOUNCE_DELAY = 0.25  # Seconds after first bounce until explosion
const EXPLOSION_RADIUS = 7.5  # Meters
const MAX_SLOW = 0.7  # 70% slow at center (multiply speed by 0.3)
const MIN_SLOW = 0.2  # 20% slow at edge
const SLOW_DURATION = 3.0  # Seconds of slow effect
const MAX_FLASH_DURATION = 3.5  # Max flash duration at center
const MIN_FLASH_DURATION = 1.0  # Min flash duration at edge

# State
var has_bounced: bool = false
var bounce_timer: float = 0.0
var thrower_id: int = -1  # Peer ID of who threw this grenade
var has_exploded: bool = false

# Visual
var mesh_instance: MeshInstance3D
var explosion_particles: GPUParticles3D

func _ready():
	# Create grenade mesh
	_create_grenade_mesh()

	# Set physics properties for bouncy grenade
	gravity_scale = 1.0
	mass = 0.3  # Lighter than lethal grenade

	# Set collision layers - grenades on layer 2, detect layer 1 (players/world)
	collision_layer = 2  # Grenade is on layer 2
	collision_mask = 1   # Detect layer 1 (players won't be pushed by grenades)

	# Create physics material for high bounce
	var physics_material = PhysicsMaterial.new()
	physics_material.bounce = 0.7  # Higher bounce than lethal
	physics_material.friction = 0.4  # Lower friction for more sliding
	physics_material_override = physics_material

	# Add damping to slow down over time
	linear_damp = 0.3  # Less damping than lethal
	angular_damp = 1.5

	# Enable contact monitoring for bounce detection
	contact_monitor = true
	max_contacts_reported = 4

	# Enable continuous collision detection
	continuous_cd = true

	# Connect to body collision signal to detect bounces
	body_entered.connect(_on_body_entered)

	print("[TACTICAL GRENADE] Tactical grenade spawned")

func _create_grenade_mesh():
	"""Create a simple sphere mesh for the grenade"""
	mesh_instance = MeshInstance3D.new()
	var sphere_mesh = SphereMesh.new()
	sphere_mesh.radius = 0.08  # Slightly smaller than lethal
	sphere_mesh.height = 0.16
	mesh_instance.mesh = sphere_mesh

	# Create material - white/blue for tactical
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.8, 0.9, 1.0, 1.0)  # Light blue
	mesh_instance.set_surface_override_material(0, material)

	add_child(mesh_instance)

	# Add collision shape
	var collision = CollisionShape3D.new()
	var sphere_shape = SphereShape3D.new()
	sphere_shape.radius = 0.08
	collision.shape = sphere_shape
	add_child(collision)

func _on_body_entered(body):
	"""Called when grenade collides with something"""
	if not has_bounced and not has_exploded:
		has_bounced = true
		print("[TACTICAL GRENADE] First bounce detected, exploding in ", BOUNCE_DELAY, "s")

func _physics_process(delta):
	if has_exploded:
		return

	# Count down bounce timer
	if has_bounced:
		bounce_timer += delta

		# Flash faster as explosion approaches
		var flash_speed = 20.0
		var flash = abs(sin(bounce_timer * flash_speed))
		if mesh_instance:
			var material = mesh_instance.get_active_material(0)
			if material:
				material.albedo_color = Color(1.0, flash, flash, 1.0)  # Flash white

		# Explode when timer runs out
		if bounce_timer >= BOUNCE_DELAY:
			_explode()

func set_thrower(peer_id: int):
	"""Set who threw this grenade"""
	thrower_id = peer_id

func _explode():
	"""Trigger explosion and apply slow/flash effects"""
	if has_exploded:
		return

	has_exploded = true
	print("[TACTICAL GRENADE] FLASH! at ", global_position)

	# Create explosion visual
	_create_explosion_effect()

	# Apply slow and flash effects to all players in radius
	_apply_tactical_effects()

	# Remove grenade after a short delay (to show explosion effect)
	await get_tree().create_timer(0.5).timeout
	queue_free()

func _create_explosion_effect():
	"""Create visual explosion effect"""
	# Create a bright flash sphere
	var explosion_visual = MeshInstance3D.new()
	var explosion_mesh = SphereMesh.new()
	explosion_mesh.radius = EXPLOSION_RADIUS
	explosion_mesh.height = EXPLOSION_RADIUS * 2
	explosion_visual.mesh = explosion_mesh

	# Create bright white/blue material
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 1.0, 1.0, 0.9)  # Bright white
	material.emission_enabled = true
	material.emission = Color(0.8, 0.9, 1.0)  # Light blue glow
	material.emission_energy_multiplier = 5.0
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	explosion_visual.set_surface_override_material(0, material)

	get_parent().add_child(explosion_visual)
	explosion_visual.global_position = global_position

	# Animate explosion (scale up and fade out)
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(explosion_visual, "scale", Vector3.ONE * 1.5, 0.3)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.5)

	# Clean up explosion visual
	await tween.finished
	explosion_visual.queue_free()

func _apply_tactical_effects():
	"""Apply slow and flash effects to all players within radius"""
	var players = get_tree().get_nodes_in_group("players")

	for player in players:
		if not player or not is_instance_valid(player):
			continue

		# Calculate distance to player
		var distance = global_position.distance_to(player.global_position)

		# Check if within explosion radius
		if distance <= EXPLOSION_RADIUS:
			# Calculate slow strength based on distance (linear falloff)
			var effect_percent = 1.0 - (distance / EXPLOSION_RADIUS)
			var slow_amount = lerp(MIN_SLOW, MAX_SLOW, effect_percent)

			print("[TACTICAL GRENADE] Hit player at distance ", distance, "m - Slow: ", slow_amount * 100, "%")

			# Apply slow effect
			if player.has_method("apply_slow_effect"):
				player.apply_slow_effect(slow_amount, SLOW_DURATION)

			# Check if player has line of sight to explosion (for flash)
			if _has_line_of_sight(player):
				# Calculate flash duration based on distance (same falloff as slow)
				var flash_duration = lerp(MIN_FLASH_DURATION, MAX_FLASH_DURATION, effect_percent)
				print("[TACTICAL GRENADE] Player has LOS - applying flash for ", flash_duration, "s")
				if player.has_method("apply_flash_effect"):
					player.apply_flash_effect(flash_duration)

func _has_line_of_sight(player) -> bool:
	"""Check if player has line of sight to the grenade explosion"""
	if not player:
		return false

	# Get player's camera position
	var player_camera = player.get_node_or_null("Camera3D")
	if not player_camera:
		return false

	var camera_pos = player_camera.global_position

	# First check if player is looking at the grenade (within FOV)
	var camera_forward = -player_camera.global_transform.basis.z
	var to_grenade = (global_position - camera_pos).normalized()
	var dot = camera_forward.dot(to_grenade)

	print("[FLASH CHECK] Player looking at grenade? Dot: ", dot, " (need > 0.3)")

	# Only flash if grenade is in front of player and within FOV
	if dot < 0.3:  # ~70 degree FOV for flash
		return false

	# Now check if there's a clear line of sight (no walls blocking)
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(camera_pos, global_position)
	query.exclude = [player, self]  # Exclude player and grenade from raycast

	var result = space_state.intersect_ray(query)

	# If raycast hit something, there's a wall blocking
	if not result.is_empty():
		print("[FLASH CHECK] Line of sight blocked by: ", result.collider.name)
		return false

	print("[FLASH CHECK] Clear line of sight - WILL FLASH!")
	return true
