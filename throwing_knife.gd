##############################################################################
# Throwing Knife - Lethal Ability
# Fast projectile that deals direct damage and can be picked up for instant recharge
# Hold E to prepare, release to throw at high speed
##############################################################################

extends RigidBody3D

# Throwing knife settings
const DAMAGE = 90.0  # Direct damage on hit
const FLIGHT_SPEED = 45.0  # Fast throw speed
const GRAVITY_SCALE_FLIGHT = 0.8  # Moderate gravity during flight

# State
var has_hit: bool = false
var thrower_id: int = -1  # Peer ID of who threw this knife
var thrower_node: Node = null  # Reference to thrower for pickup
var stuck_to: Node3D = null  # What the knife is stuck in
var stuck_offset: Vector3 = Vector3.ZERO  # Offset from stuck object
var pickup_area: Area3D = null  # Area for picking up the knife

# Visual
var mesh_instance: MeshInstance3D

func _ready():
	# Create knife mesh
	_create_knife_mesh()

	# Set physics properties for throwing
	gravity_scale = GRAVITY_SCALE_FLIGHT
	mass = 0.15  # Light knife

	# Create physics material - no bounce (sticks)
	var physics_material = PhysicsMaterial.new()
	physics_material.bounce = 0.0  # No bounce
	physics_material.friction = 1.0
	physics_material_override = physics_material

	# Add damping
	linear_damp = 0.1  # Very little air resistance
	angular_damp = 0.5

	# Enable contact monitoring for collision detection
	contact_monitor = true
	max_contacts_reported = 4

	# Enable continuous collision detection
	continuous_cd = true

	# Connect to collision signal to detect impact
	body_entered.connect(_on_body_entered)

	print("[THROWING KNIFE] Knife spawned")

func _create_knife_mesh():
	"""Create a knife mesh"""
	mesh_instance = MeshInstance3D.new()

	# Create a box mesh for the knife blade
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(0.03, 0.25, 0.01)  # Thin blade
	mesh_instance.mesh = box_mesh

	# Create material - silver/metallic
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.8, 0.8, 0.9, 1.0)  # Silver
	material.metallic = 0.8
	material.roughness = 0.3
	mesh_instance.set_surface_override_material(0, material)

	# Rotate mesh to point forward
	mesh_instance.rotation_degrees = Vector3(0, 0, 0)

	add_child(mesh_instance)

	# Add collision shape
	var collision = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(0.03, 0.25, 0.01)
	collision.shape = box_shape
	add_child(collision)

func _physics_process(delta):
	# Rotate knife to face direction of travel (only while flying)
	if not has_hit and linear_velocity.length() > 0.1:
		var velocity_dir = linear_velocity.normalized()
		look_at(global_position + velocity_dir, Vector3.UP)
		rotate_object_local(Vector3.RIGHT, PI / 2)  # Adjust for knife orientation

	# Follow stuck target if it moves
	if has_hit and stuck_to and is_instance_valid(stuck_to):
		global_position = stuck_to.global_position + stuck_offset

func _on_body_entered(body):
	"""Called when knife collides with something"""
	if has_hit:
		return

	has_hit = true

	# Check if we hit a damageable entity (player or target)
	if (body.is_in_group("players") or body.is_in_group("targets")) and body != thrower_node:
		print("[THROWING KNIFE] Hit damageable entity: ", body.name)
		_deal_damage(body)
		_stick_to_target(body)
	else:
		# Hit world geometry or other object
		print("[THROWING KNIFE] Hit surface: ", body.name if body else "unknown")
		_stick_to_target(body)

func _deal_damage(target: Node):
	"""Deal damage to the target"""
	if not target.has_method("take_damage"):
		return

	print("[THROWING KNIFE] Dealing ", DAMAGE, " damage to ", target.name)

	# Deal damage - use different signature for targets vs players
	var damage_result = null
	if target.is_in_group("targets"):
		# Targets use (damage, armor_mult, health_mult, shooter_id)
		damage_result = target.take_damage(DAMAGE, 1.0, 1.0, thrower_id)
	else:
		# Players use (damage, shooter_id)
		damage_result = target.take_damage(DAMAGE, thrower_id)

	# Send hitmarker to thrower
	if damage_result:
		_send_hitmarker_to_thrower(damage_result)

func _stick_to_target(target: Node3D):
	"""Stick the knife to the target"""
	stuck_to = target

	# Freeze physics - no more movement
	freeze = true
	collision_layer = 0
	collision_mask = 0

	# Calculate offset from target for following
	if target:
		stuck_offset = global_position - target.global_position

	# Create pickup area
	_create_pickup_area()

	print("[THROWING KNIFE] Stuck to: ", target.name if target else "surface")

func _create_pickup_area():
	"""Create an area that allows the thrower to pick up the knife"""
	pickup_area = Area3D.new()
	pickup_area.name = "KnifePickupArea"
	add_child(pickup_area)

	# Create collision shape for pickup area
	var pickup_collision = CollisionShape3D.new()
	var pickup_shape = SphereShape3D.new()
	pickup_shape.radius = 1.5  # Pickup radius in meters
	pickup_collision.shape = pickup_shape
	pickup_area.add_child(pickup_collision)

	# Set pickup area to detect players
	pickup_area.collision_layer = 0
	pickup_area.collision_mask = 1  # Detect default layer (players)

	# Wait 0.5 seconds before enabling pickup (prevent instant pickup after throw)
	await get_tree().create_timer(0.5).timeout

	# Connect to area signals after delay
	if pickup_area and is_instance_valid(pickup_area):
		pickup_area.body_entered.connect(_on_pickup_area_entered)
		print("[THROWING KNIFE] Pickup area now active")

func _on_pickup_area_entered(body):
	"""Called when a player enters the pickup area"""
	# Only allow the thrower to pick it up
	if body == thrower_node:
		print("[THROWING KNIFE] Thrower picked up knife - instant recharge!")

		# Reset the thrower's throwing knife cooldown
		if thrower_node.has_method("_pickup_throwing_knife"):
			thrower_node._pickup_throwing_knife()

		# Remove the knife
		queue_free()

func set_thrower(peer_id: int, thrower_player: Node):
	"""Set who threw this knife"""
	thrower_id = peer_id
	thrower_node = thrower_player

	# Add thrower as collision exception so knife doesn't hit them
	if thrower_player:
		add_collision_exception_with(thrower_player)
		print("[THROWING KNIFE] Added collision exception for thrower")

func _send_hitmarker_to_thrower(damage_result: Dictionary):
	"""Send hitmarker feedback to the player who threw the knife"""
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
				print("[THROWING KNIFE] Sent hitmarker '", hit_type, "' to thrower ", thrower_id)
			break
