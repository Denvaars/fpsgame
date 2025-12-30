##############################################################################
# Bullet Projectile
# Physical projectile with gravity and damage falloff
##############################################################################

extends Area3D
class_name BulletProjectile

#region CONFIGURATION
var velocity: Vector3  # Direction and speed (affected by gravity)
var damage: float  # Base damage
var effective_range: float  # Range where full damage is dealt
var damage_falloff_rate: float  # Damage lost per 5 meters beyond effective range
var min_damage_mult: float  # Minimum damage multiplier
var bullet_drop: float  # Gravity affecting bullet (m/s^2)
var distance_traveled: float = 0.0  # Total distance traveled from spawn
var shooter_id: int  # Multiplayer shooter ID
var shooter_parent  # Reference to shooter's player node
var ammo_type: String = ""  # Ammo type for special effects (incendiary, etc.)
var armor_damage_mult: float = 1.0  # Damage multiplier vs armor
var health_damage_mult: float = 1.0  # Damage multiplier vs health
var headshot_mult: float = 2.0  # Headshot damage multiplier
var weapon_name: String = "Unknown"  # Weapon name for kill feed
#endregion

#region CONSTANTS
const MAX_LIFETIME: float = 10.0  # Seconds before despawn
const RAYCAST_STEP: float = 0.1  # Meters to raycast ahead each frame
#endregion

var lifetime: float = 0.0

##############################################################################
# INITIALIZATION
##############################################################################

func _ready():
	# Setup collision detection
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

	# Set collision mask (same as raycast - detect world and players)
	collision_layer = 0  # Projectile doesn't block anything
	collision_mask = 1  # Detect world geometry and players

func setup(start_pos: Vector3, direction: Vector3, speed: float, base_damage: float, eff_range: float, falloff_rate: float, min_damage: float, drop: float, shooter_player, shooter_net_id: int, ammo_type_id: String = "", armor_mult: float = 1.0, health_mult: float = 1.0, hs_mult: float = 2.0, wpn_name: String = "Unknown"):
	"""Initialize the projectile with all necessary data"""
	global_position = start_pos
	velocity = direction.normalized() * speed
	damage = base_damage
	effective_range = eff_range
	damage_falloff_rate = falloff_rate
	min_damage_mult = min_damage
	bullet_drop = drop
	shooter_parent = shooter_player
	shooter_id = shooter_net_id
	ammo_type = ammo_type_id
	armor_damage_mult = armor_mult
	health_damage_mult = health_mult
	headshot_mult = hs_mult
	weapon_name = wpn_name

	# Hide bullet mesh for player bullets (they use tracers instead)
	# Only show mesh for non-player shooters like turrets
	var visual_mesh = get_node_or_null("VisualMesh")
	if visual_mesh:
		# If shooter is a player (in "players" group), hide the bullet mesh
		if shooter_player and shooter_player.is_in_group("players"):
			visual_mesh.visible = false
		else:
			visual_mesh.visible = true

##############################################################################
# PHYSICS UPDATE
##############################################################################

func _physics_process(delta):
	lifetime += delta

	# Despawn after max lifetime
	if lifetime >= MAX_LIFETIME:
		queue_free()
		return

	# Apply gravity to velocity
	velocity.y -= bullet_drop * delta

	# Calculate movement this frame
	var move_distance = velocity.length() * delta
	var move_direction = velocity.normalized()

	# Raycast ahead to detect hits
	var space_state = get_world_3d().direct_space_state

	# First check for headshot (Area3D check)
	var is_headshot = false
	var headshot_query = PhysicsRayQueryParameters3D.create(
		global_position,
		global_position + move_direction * move_distance
	)
	headshot_query.collide_with_areas = true
	headshot_query.collide_with_bodies = false
	headshot_query.exclude = [self]
	var headshot_result = space_state.intersect_ray(headshot_query)

	if headshot_result and headshot_result.collider.has_meta("is_headshot_area"):
		is_headshot = true

	# Then check for body hit
	var query = PhysicsRayQueryParameters3D.create(
		global_position,
		global_position + move_direction * move_distance
	)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [self]

	var result = space_state.intersect_ray(query)

	if result:
		# Hit something - calculate damage and apply
		var should_destroy = _handle_impact(result, is_headshot)
		if should_destroy:
			queue_free()
			return

	# Move projectile
	global_position += velocity * delta
	distance_traveled += move_distance

##############################################################################
# COLLISION HANDLING
##############################################################################

func _on_body_entered(body):
	"""Fallback collision detection if raycast misses (high speed edge case)"""
	var result = {
		"position": global_position,
		"normal": Vector3.UP,
		"collider": body
	}
	var should_destroy = _handle_impact(result)
	if should_destroy:
		queue_free()

func _on_area_entered(area):
	"""Handle area-based collisions"""
	if area.get_parent() and area.get_parent().has_method("take_damage"):
		var result = {
			"position": global_position,
			"normal": Vector3.UP,
			"collider": area.get_parent()
		}
		var should_destroy = _handle_impact(result)
		if should_destroy:
			queue_free()

func _handle_impact(result: Dictionary, is_headshot: bool = false) -> bool:
	"""Handle bullet impact. Returns true if bullet should be destroyed, false if it should continue (deflection)."""
	var hit_point = result.position
	var hit_normal = result.normal
	var collider = result.collider

	# Check for katana deflection
	if collider.has_method("take_damage"):  # It's a player or target
		var weapons_array = collider.get("weapons")
		if weapons_array:
			var current_weapon_index = collider.get("current_weapon_index")
			if current_weapon_index != null and current_weapon_index < weapons_array.size():
				var current_weapon = weapons_array[current_weapon_index]
				if current_weapon and current_weapon.get("is_deflecting"):
					# Get the deflecting player's camera direction
					var deflector_camera = collider.get_node_or_null("Camera3D")
					if deflector_camera:
						# Check if bullet is coming from the front (only deflect frontal bullets)
						var player_forward = -deflector_camera.global_transform.basis.z
						var bullet_direction = velocity.normalized()
						var dot_product = player_forward.dot(bullet_direction)

						# Only deflect if bullet is coming from the front (negative dot product)
						if dot_product <= 0:
							# Bullet is being deflected!
							print("[DEFLECTION] Bullet deflected by ", collider.name)
							var deflect_direction = -deflector_camera.global_transform.basis.z

							# Add random spread for inaccuracy (±1.5 degrees in each axis)
							var spread_amount = 0.0262  # ~1.5 degrees in radians
							var random_spread = Vector3(
								randf_range(-spread_amount, spread_amount),
								randf_range(-spread_amount, spread_amount),
								randf_range(-spread_amount, spread_amount)
							)
							deflect_direction = (deflect_direction + random_spread).normalized()

							var current_speed = velocity.length()

							# Redirect bullet toward deflecting player's crosshair (with spread)
							velocity = deflect_direction * current_speed

							# Move bullet away from player to prevent immediate re-collision
							global_position += deflect_direction.normalized() * 0.5

							# Reset distance traveled so deflected bullets have full range
							distance_traveled = 0.0

							# Change ownership so deflected bullet can damage original shooter
							var original_shooter = shooter_parent
							var original_shooter_id = shooter_id
							shooter_parent = collider
							var new_shooter_id = collider.get("player_id")
							shooter_id = new_shooter_id if new_shooter_id != null else 1

							print("[DEFLECTION] Bullet redirected toward ", deflect_direction, " | Speed: ", current_speed)
							print("[DEFLECTION] New owner: ", shooter_parent.name, " | Original shooter can now be damaged")

							# Play deflection sound with random pitch
							_play_deflect_sound()

							# Don't despawn - bullet continues flying
							return false
						else:
							# Bullet from behind - don't deflect, take damage normally
							print("[DEFLECTION] Bullet from behind - taking damage")
					else:
						print("[DEFLECTION] Warning: Could not find deflector's camera")

	# Calculate damage with falloff
	var final_damage = _calculate_damage()

	# Apply headshot multiplier if headshot
	if is_headshot:
		final_damage *= headshot_mult
		print("[PROJECTILE HEADSHOT] Damage multiplied by ", headshot_mult, "x")

	var hit_type = "PROJECTILE HEADSHOT" if is_headshot else "PROJECTILE"
	print("[", hit_type, "] Hit: ", collider.name, " at distance ", distance_traveled, "m beyond effective range, damage: ", final_damage)

	# Apply damage to damageable targets
	if collider.has_method("take_damage"):
		# Prevent self-damage
		if collider != shooter_parent:
			if shooter_parent and shooter_parent.has_method("request_hit_validation"):
				# Multiplayer player shooter - use RPC validation
				var target_path = collider.get_path()
				shooter_parent.request_hit_validation.rpc_id(1, target_path, final_damage, shooter_id,
					armor_damage_mult, health_damage_mult, is_headshot, weapon_name)
			else:
				# Non-player shooter (turret, NPC, etc.) - apply damage directly
				# Pass shooter position for damage indicator (only for players)
				if collider.is_in_group("players") or collider.get("is_local_player") != null:
					# Target is a player - pass attacker position for damage indicator
					var attacker_pos = shooter_parent.global_position if shooter_parent else global_position
					collider.take_damage(final_damage, armor_damage_mult, health_damage_mult, attacker_pos)
				else:
					# Target is not a player (target, destructible, etc.) - don't pass position
					collider.take_damage(final_damage, armor_damage_mult, health_damage_mult)

			print("  → Damage applied: ", final_damage)

			# Apply burn effect if incendiary ammo
			_apply_burn_if_incendiary(collider)
		else:
			print("  → Prevented self-damage")
	else:
		# Hit world geometry - create bullet hole
		print("  → Hit world geometry")
		_create_bullet_hole(hit_point, hit_normal)

	# Bullet should be destroyed in all cases except deflection
	return true

func _calculate_damage() -> float:
	"""Calculate damage based on distance traveled (full damage within effective range)"""
	var final_damage = damage

	# Only apply falloff beyond effective range
	if distance_traveled > effective_range:
		var distance_beyond_effective = distance_traveled - effective_range

		# Damage lost per meter = damage_falloff_rate / 5
		var damage_lost_per_meter = damage_falloff_rate / 5.0
		var total_damage_lost = damage_lost_per_meter * distance_beyond_effective

		# Calculate final damage
		final_damage = damage - total_damage_lost

		# Clamp to minimum damage
		var min_damage = damage * min_damage_mult
		final_damage = max(final_damage, min_damage)

	return final_damage

func _apply_burn_if_incendiary(target: Node):
	"""Check if incendiary ammo was used and apply burn effect to target"""
	if ammo_type != "ammo_incendiary":
		return

	# Incendiary ammo - apply burn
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
	"""Create visual bullet impact"""
	var bullet_hole = MeshInstance3D.new()
	var sphere_mesh = SphereMesh.new()
	sphere_mesh.radius = 0.05
	sphere_mesh.height = 0.1
	bullet_hole.mesh = sphere_mesh

	get_tree().root.add_child(bullet_hole)
	bullet_hole.global_position = hit_point + hit_normal * 0.01

	# Auto-cleanup after 30 seconds
	await get_tree().create_timer(30.0).timeout
	if bullet_hole:
		bullet_hole.queue_free()

func _play_deflect_sound():
	"""Play deflection sound effect with random pitch variation"""
	var audio_player = AudioStreamPlayer3D.new()
	var deflect_sound = load("res://sounds/deflect.mp3")

	if deflect_sound:
		audio_player.stream = deflect_sound
		audio_player.pitch_scale = randf_range(0.9, 1.1)  # Random pitch variation ±10%
		audio_player.global_position = global_position

		get_tree().root.add_child(audio_player)
		audio_player.play()

		# Auto-cleanup after sound finishes
		await audio_player.finished
		audio_player.queue_free()
	else:
		print("[DEFLECTION] Warning: Could not load deflect.mp3 sound")
