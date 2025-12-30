##############################################################################
# Test Turret
# Simple turret for testing bullet deflection - shoots every 0.25 seconds
##############################################################################

extends Node3D

#region CONFIGURATION
@export var fire_rate: float = 0.25  # Seconds between shots
@export var bullet_damage: float = 0.1
@export var bullet_speed: float = 100.0
@export var shoot_at_player: bool = true  # If false, shoots straight ahead
#endregion

var time_since_shot: float = 0.0
var bullet_scene = preload("res://bullet_projectile.tscn")
var enabled: bool = false  # Turret starts disabled

func _ready():
	print("[TURRET] Test turret initialized at position: ", global_position)
	print("[TURRET] Fire rate: ", fire_rate, "s | Damage: ", bullet_damage)
	print("[TURRET] Shoot at player: ", shoot_at_player)
	print("[TURRET] Press P to toggle turret (currently OFF)")

func _input(event):
	# Toggle turret with P key
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_P:
			enabled = !enabled
			print("[TURRET] Turret ", "ENABLED" if enabled else "DISABLED")

func _process(delta):
	if not enabled:
		return

	time_since_shot += delta

	# Shoot every fire_rate seconds
	if time_since_shot >= fire_rate:
		time_since_shot = 0.0
		_shoot()

func _shoot():
	"""Spawn a bullet projectile"""
	if not bullet_scene:
		print("[TURRET ERROR] Bullet scene is null!")
		return

	var bullet = bullet_scene.instantiate()
	if not bullet:
		print("[TURRET ERROR] Failed to instantiate bullet!")
		return

	get_tree().root.add_child(bullet)

	# Determine shoot direction
	var shoot_direction = -global_transform.basis.z  # Default: forward

	if shoot_at_player:
		# Find player and shoot at them
		var player = get_tree().get_first_node_in_group("players")
		if player:
			var player_pos = player.global_position + Vector3(0, 0.8, 0)  # Aim at chest height (lowered from 1.5)
			shoot_direction = (player_pos - global_position).normalized()
		else:
			print("[TURRET WARNING] No player found in 'players' group, shooting forward")

	# Setup bullet
	bullet.setup(
		global_position,  # Start position
		shoot_direction,  # Direction
		bullet_speed,  # Speed
		bullet_damage,  # Damage
		50.0,  # Effective range
		0.0,  # Falloff rate (no falloff for test turret)
		1.0,  # Min damage mult
		0.0,  # Bullet drop (no gravity for test)
		self,  # Shooter
		0,  # Shooter ID (0 for turret)
		"",  # Ammo type
		1.0,  # Armor mult
		1.0,  # Health mult
		1.0,  # Headshot mult (no headshot for turret)
		"Test Turret"  # Weapon name
	)

	print("[TURRET] Fired bullet toward ", shoot_direction)
