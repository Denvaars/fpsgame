##############################################################################
# Sticky Grenade - Lethal Ability
# Thrown projectile that sticks to surfaces/players with short fuse
# Hold E to prepare, release to throw - 1.5 second fuse starts on impact
##############################################################################

extends RigidBody3D

# Sticky grenade settings
const FUSE_TIME = 1.5  # Seconds until explosion after sticking
const EXPLOSION_RADIUS = 7.5  # Meters (same as normal grenade)
const MAX_DAMAGE = 180.0  # Damage at center (same as normal grenade)
const MIN_DAMAGE = 30.0  # Damage at edge of radius (same as normal grenade)
const EXPLOSION_FORCE = 10.0  # Knockback force (same as normal grenade)

# State
var fuse_timer: float = -1.0  # Starts at -1, begins counting when stuck
var thrower_id: int = -1  # Peer ID of who threw this grenade
var has_exploded: bool = false
var is_stuck: bool = false
var stuck_to: Node3D = null  # What we're stuck to (surface or player)
var stuck_offset: Vector3 = Vector3.ZERO  # Offset from stuck object

# Visual
var mesh_instance: MeshInstance3D
var explosion_particles: GPUParticles3D

func _ready():
	# Create sticky grenade mesh
	_create_sticky_grenade_mesh()

	# Set physics properties for throwing (before sticking)
	gravity_scale = 1.0
	mass = 0.5

	# Set collision layers - grenades on layer 2, detect layer 1 (players/world)
	collision_layer = 2  # Grenade is on layer 2
	collision_mask = 1   # Detect layer 1 (players won't be pushed by grenades)

	# Create physics material - less bouncy than normal grenade
	var physics_material = PhysicsMaterial.new()
	physics_material.bounce = 0.2  # Low bounce (sticks instead of bouncing)
	physics_material.friction = 0.9  # High friction
	physics_material_override = physics_material

	# Add damping
	linear_damp = 0.3
	angular_damp = 1.5

	# Enable contact monitoring for collision detection
	contact_monitor = true
	max_contacts_reported = 4

	# Enable continuous collision detection
	continuous_cd = true

	# Connect to collision signal to detect impact
	body_entered.connect(_on_body_entered)

	print("[STICKY GRENADE] Sticky grenade spawned")

func _create_sticky_grenade_mesh():
	"""Create a sticky grenade mesh (blue to differentiate from normal grenade)"""
	mesh_instance = MeshInstance3D.new()
	var sphere_mesh = SphereMesh.new()
	sphere_mesh.radius = 0.1
	sphere_mesh.height = 0.2
	mesh_instance.mesh = sphere_mesh

	# Create material - blue for sticky grenade
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.0, 0.3, 0.8, 1.0)  # Blue
	mesh_instance.set_surface_override_material(0, material)

	add_child(mesh_instance)

	# Add collision shape
	var collision = CollisionShape3D.new()
	var sphere_shape = SphereShape3D.new()
	sphere_shape.radius = 0.1
	collision.shape = sphere_shape
	add_child(collision)

func _on_body_entered(body):
	"""Called when grenade collides with something - stick to it!"""
	if not is_stuck and not has_exploded:
		_stick_to(body)

func _stick_to(target: Node3D):
	"""Stick the grenade to a surface or player"""
	is_stuck = true
	stuck_to = target

	# Freeze physics - no more movement
	freeze = true
	collision_layer = 0
	collision_mask = 0

	# Calculate offset from target for following
	if target:
		stuck_offset = global_position - target.global_position

	# Start fuse timer
	fuse_timer = FUSE_TIME

	print("[STICKY GRENADE] Stuck to: ", target.name, " - Fuse: ", FUSE_TIME, "s")

func _physics_process(delta):
	if has_exploded:
		return

	# Follow stuck target if it moves
	if is_stuck and stuck_to and is_instance_valid(stuck_to):
		global_position = stuck_to.global_position + stuck_offset

	# Count down fuse (only if stuck)
	if is_stuck and fuse_timer > 0.0:
		fuse_timer -= delta

		# Flash faster as fuse gets shorter
		if fuse_timer < 1.0:
			var flash_speed = 12.0
			var flash = abs(sin(fuse_timer * flash_speed))
			if mesh_instance:
				var material = mesh_instance.get_active_material(0)
				if material:
					material.albedo_color = Color(flash, flash, 1.0, 1.0)  # Flash white/blue

		# Explode when fuse runs out
		if fuse_timer <= 0.0:
			_explode()

func set_thrower(peer_id: int):
	"""Set who threw this grenade"""
	thrower_id = peer_id

func _explode():
	"""Trigger explosion and deal damage"""
	if has_exploded:
		return

	has_exploded = true
	print("[STICKY GRENADE] BOOM! at ", global_position)

	# Create explosion visual
	_create_explosion_effect()

	# Deal damage to all players in radius
	_deal_explosion_damage()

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

	# Create bright material - blue-white for sticky grenade
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.6, 1.0, 0.8)  # Blue-white
	material.emission_enabled = true
	material.emission = Color(0.5, 0.8, 1.0)  # Light blue glow
	material.emission_energy_multiplier = 3.0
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

func _deal_explosion_damage():
	"""Deal damage to all players and targets within explosion radius"""
	# Get all damageable entities (players and targets)
	var players = get_tree().get_nodes_in_group("players")
	var targets = get_tree().get_nodes_in_group("targets")
	var all_entities = players + targets

	# Track if we got any hits for hitmarkers
	var got_any_hit = false

	for entity in all_entities:
		if not entity or not is_instance_valid(entity):
			continue

		# Calculate distance to entity
		var distance = global_position.distance_to(entity.global_position)

		# Check if within explosion radius
		if distance <= EXPLOSION_RADIUS:
			# Calculate damage based on distance (linear falloff)
			var damage_percent = 1.0 - (distance / EXPLOSION_RADIUS)
			var damage = lerp(MIN_DAMAGE, MAX_DAMAGE, damage_percent)

			print("[STICKY GRENADE] Hit entity at distance ", distance, "m - Damage: ", damage)

			# Deal damage to entity and get damage result
			var damage_result = null
			if entity.has_method("take_damage"):
				# Check if it's a target (different signature)
				if entity.is_in_group("targets"):
					damage_result = entity.take_damage(damage, 1.0, 1.0, thrower_id)
				else:
					# Player signature
					damage_result = entity.take_damage(damage, thrower_id)

			# Send hitmarker to thrower based on damage result
			if damage_result:
				got_any_hit = true
				_send_hitmarker_to_thrower(damage_result)

			# Apply knockback (only to players, not targets)
			if entity.is_in_group("players"):
				if entity is RigidBody3D or entity is CharacterBody3D:
					var knockback_dir = (entity.global_position - global_position).normalized()
					knockback_dir.y = 0.5  # Add upward component
					var knockback_strength = EXPLOSION_FORCE * (1.0 - distance / EXPLOSION_RADIUS)

					if entity.has_method("apply_impulse"):
						entity.apply_impulse(knockback_dir * knockback_strength)
					elif entity is CharacterBody3D and entity.has_method("apply_knockback"):
						entity.apply_knockback(knockback_dir * knockback_strength)

func _send_hitmarker_to_thrower(damage_result: Dictionary):
	"""Send hitmarker feedback to the player who threw the grenade"""
	if thrower_id == -1:
		return

	# Determine hit type based on damage result
	var hit_type = "health"

	if damage_result.get("was_killed", false):
		hit_type = "kill"
	elif damage_result.get("shield_damage", 0.0) > 0.0:
		var shield_before = damage_result.get("shield_damage", 0.0)
		var health_damage = damage_result.get("health_damage", 0.0)
		if health_damage > 0.0:
			hit_type = "shield_break"  # Shield was broken
		else:
			hit_type = "shield"  # Only hit shield
	elif damage_result.get("health_damage", 0.0) > 0.0:
		hit_type = "health"

	# Find the thrower's player instance and show hitmarker
	var players = get_tree().get_nodes_in_group("players")
	for player in players:
		if player.get_multiplayer_authority() == thrower_id:
			# Send hitmarker to thrower
			if player.has_method("_receive_hit_confirmation"):
				player._receive_hit_confirmation.rpc_id(thrower_id, hit_type, false, damage_result.get("health_damage", 0.0) + damage_result.get("shield_damage", 0.0))
				print("[STICKY GRENADE] Sent hitmarker '", hit_type, "' to thrower ", thrower_id)
			break
