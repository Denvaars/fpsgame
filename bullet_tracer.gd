##############################################################################
# Bullet Tracer
# Visual projectile that represents the bullet (laser bolt with physics)
##############################################################################

extends Node3D
class_name BulletTracer

const MAX_LIFETIME: float = 10.0  # Maximum time before despawn

var velocity: Vector3  # Current velocity (affected by gravity)
var bullet_drop: float  # Gravity affecting tracer
var lifetime: float = 0.0

##############################################################################
# INITIALIZATION
##############################################################################

func setup(start_pos: Vector3, direction: Vector3, speed: float, drop: float):
	"""Initialize tracer with same physics as bullet"""
	global_position = start_pos
	velocity = direction.normalized() * speed
	bullet_drop = drop

	# Set initial rotation to face velocity direction
	if velocity.length() > 0.01:
		var vel_direction = velocity.normalized()
		var up = Vector3.UP
		if abs(vel_direction.dot(up)) > 0.99:
			up = Vector3.RIGHT
		look_at(global_position + vel_direction, up)

##############################################################################
# UPDATE
##############################################################################

func _physics_process(delta):
	lifetime += delta
	if lifetime >= MAX_LIFETIME:
		queue_free()
		return

	# Apply gravity to velocity (same as bullet)
	velocity.y -= bullet_drop * delta

	# Move tracer
	global_position += velocity * delta

	# Align tracer along velocity direction
	if velocity.length() > 0.01:
		var direction = velocity.normalized()
		var up = Vector3.UP
		if abs(direction.dot(up)) > 0.99:
			up = Vector3.RIGHT
		look_at(global_position + direction, up)
