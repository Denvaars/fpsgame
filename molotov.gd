##############################################################################
# Molotov Cocktail - Lethal Ability
# Breaks on impact and creates a fire area with dual damage:
# 1. Direct fire damage (25 dmg/sec) while standing in fire
# 2. Burn effect (6 dmg/sec) that lingers for 3 seconds after leaving
# Total: ~31 dmg/sec in fire, 6 dmg/sec after leaving
##############################################################################

extends RigidBody3D

# Molotov settings
const FIRE_DURATION = 7.0  # How long the fire lasts (seconds)
const FIRE_RADIUS = 4.0  # Radius of the fire circle (meters)
const DAMAGE_PER_SECOND = 25.0  # Damage dealt per second to players in fire
const DAMAGE_TICK_RATE = 0.25  # How often to apply damage (4 times per second)

# State
var has_broken: bool = false
var thrower_id: int = -1  # Peer ID of who threw this molotov
var fire_area: Area3D = null
var fire_timer: float = 0.0
var damage_tick_timer: float = 0.0

# Visual
var mesh_instance: MeshInstance3D
var fire_particles: GPUParticles3D

func _ready():
	# Create molotov mesh
	_create_molotov_mesh()

	# Set physics properties for glass bottle
	gravity_scale = 1.0
	mass = 0.4

	# Set collision layers - grenades on layer 2, detect layer 1 (players/world)
	collision_layer = 2  # Grenade is on layer 2
	collision_mask = 1   # Detect layer 1 (players won't be pushed by grenades)

	# Create physics material - breaks easily
	var physics_material = PhysicsMaterial.new()
	physics_material.bounce = 0.1  # Very low bounce (glass shatters)
	physics_material.friction = 0.7
	physics_material_override = physics_material

	# Add light damping
	linear_damp = 0.4
	angular_damp = 1.5

	# Enable contact monitoring for impact detection
	contact_monitor = true
	max_contacts_reported = 4

	# Enable continuous collision detection
	continuous_cd = true

	# Connect to body collision signal to detect impact
	body_entered.connect(_on_body_entered)

	print("[MOLOTOV] Molotov spawned")

func _create_molotov_mesh():
	"""Create a simple bottle mesh for the molotov"""
	mesh_instance = MeshInstance3D.new()
	var cylinder_mesh = CylinderMesh.new()
	cylinder_mesh.top_radius = 0.05
	cylinder_mesh.bottom_radius = 0.08
	cylinder_mesh.height = 0.2
	mesh_instance.mesh = cylinder_mesh

	# Create material - orange/red for molotov
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.5, 0.0, 0.8)  # Orange glass
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_instance.set_surface_override_material(0, material)

	add_child(mesh_instance)

	# Add collision shape
	var collision = CollisionShape3D.new()
	var cylinder_shape = CylinderShape3D.new()
	cylinder_shape.radius = 0.08
	cylinder_shape.height = 0.2
	collision.shape = cylinder_shape
	add_child(collision)

func _on_body_entered(body):
	"""Called when molotov collides with something"""
	if not has_broken:
		has_broken = true
		print("[MOLOTOV] Impact detected, creating fire area!")
		_break_and_create_fire()

func set_thrower(peer_id: int):
	"""Set who threw this molotov"""
	thrower_id = peer_id

func _break_and_create_fire():
	"""Break the molotov and create fire area"""
	# Hide the bottle mesh
	if mesh_instance:
		mesh_instance.visible = false

	# Disable physics
	freeze = true
	collision_layer = 0
	collision_mask = 0

	# Create fire area at impact position
	fire_area = Area3D.new()
	fire_area.name = "MolotovFire"
	get_parent().add_child(fire_area)
	fire_area.global_position = global_position

	# Create collision shape for fire area
	var fire_collision = CollisionShape3D.new()
	var fire_shape = CylinderShape3D.new()
	fire_shape.radius = FIRE_RADIUS
	fire_shape.height = 0.5  # Thin cylinder (fire on ground)
	fire_collision.shape = fire_shape
	fire_area.add_child(fire_collision)

	# Set fire area to detect players
	fire_area.collision_layer = 0
	fire_area.collision_mask = 1  # Detect default layer

	# Create fire visual effect
	_create_fire_visual(fire_area)

	# Start fire timer
	fire_timer = FIRE_DURATION
	print("[MOLOTOV] Fire created, will last ", FIRE_DURATION, "s")

func _create_fire_visual(fire_node: Node3D):
	"""Create visual fire effect"""
	# Create multiple fire particles in a circle pattern
	for i in range(8):
		var angle = (i / 8.0) * TAU  # Full circle
		var offset = Vector3(cos(angle) * FIRE_RADIUS * 0.6, 0.1, sin(angle) * FIRE_RADIUS * 0.6)

		var fire_mesh = MeshInstance3D.new()
		var plane_mesh = PlaneMesh.new()
		plane_mesh.size = Vector2(1.5, 1.5)
		fire_mesh.mesh = plane_mesh
		fire_mesh.position = offset

		# Create animated fire material
		var material = StandardMaterial3D.new()
		material.albedo_color = Color(1.0, 0.5 + randf() * 0.3, 0.0, 0.8)
		material.emission_enabled = true
		material.emission = Color(1.0, 0.4, 0.0)
		material.emission_energy_multiplier = 3.0
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		fire_mesh.set_surface_override_material(0, material)

		fire_node.add_child(fire_mesh)

	# Add center fire
	var center_fire = MeshInstance3D.new()
	var sphere_mesh = SphereMesh.new()
	sphere_mesh.radius = FIRE_RADIUS * 0.8
	sphere_mesh.height = 0.5
	center_fire.mesh = sphere_mesh
	center_fire.position = Vector3(0, 0.1, 0)

	var center_material = StandardMaterial3D.new()
	center_material.albedo_color = Color(1.0, 0.3, 0.0, 0.4)
	center_material.emission_enabled = true
	center_material.emission = Color(1.0, 0.5, 0.0)
	center_material.emission_energy_multiplier = 4.0
	center_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	center_fire.set_surface_override_material(0, center_material)

	fire_node.add_child(center_fire)

func _physics_process(delta):
	if not has_broken:
		return

	if fire_timer > 0.0:
		fire_timer -= delta
		damage_tick_timer -= delta

		# Apply damage to players in fire area
		if damage_tick_timer <= 0.0:
			_damage_players_in_fire()
			damage_tick_timer = DAMAGE_TICK_RATE

		# Check if fire expired
		if fire_timer <= 0.0:
			print("[MOLOTOV] Fire expired")
			_extinguish_fire()
	else:
		# Clean up after fire is gone
		queue_free()

func _damage_players_in_fire():
	"""Deal direct fire damage AND apply burn effect to all players in the fire area"""
	if not fire_area:
		return

	var bodies = fire_area.get_overlapping_bodies()

	for body in bodies:
		# Check if it's a player
		if body.is_in_group("players"):
			# 1. Deal direct fire damage (immediate damage while in fire)
			var direct_damage = DAMAGE_PER_SECOND * DAMAGE_TICK_RATE
			if body.has_method("take_damage"):
				body.take_damage(direct_damage, thrower_id)
				print("[MOLOTOV] Direct fire damage: ", direct_damage)

			# 2. Apply burn effect (2 dmg/tick, lingers 3 seconds after leaving fire)
			var burn_effect = body.get_node_or_null("BurnEffect")

			if not burn_effect:
				# Create burn effect node if it doesn't exist
				burn_effect = Node.new()
				burn_effect.name = "BurnEffect"
				burn_effect.set_script(preload("res://burn_effect.gd"))
				body.add_child(burn_effect)

			# Apply/refresh burn with 2 damage per tick (6 dmg/sec for molotov)
			if burn_effect.has_method("apply_burn"):
				burn_effect.apply_burn(2.0)  # Molotov burn does 2 dmg/tick instead of 1
				print("[MOLOTOV] Applied burn effect (2 dmg/tick)")

func _extinguish_fire():
	"""Remove fire area and clean up"""
	if fire_area:
		# Fade out fire visually (optional - for now just remove)
		fire_area.queue_free()
		fire_area = null

	print("[MOLOTOV] Fire extinguished")
