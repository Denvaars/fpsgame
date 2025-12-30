##############################################################################
# Burn Effect
# Damage-over-time status effect for incendiary ammo
##############################################################################

extends Node
class_name BurnEffect

#region CONFIGURATION
const DEFAULT_BURN_DAMAGE_PER_TICK: float = 1.0  # Default damage per tick
const TICKS_PER_SECOND: int = 3  # How many times per second to deal damage
const BURN_DURATION: float = 3.0  # Total burn duration in seconds
#endregion

#region STATE
var is_burning: bool = false
var burn_timer: float = 0.0
var tick_timer: float = 0.0
var tick_interval: float = 1.0 / TICKS_PER_SECOND
var target_node: Node  # The entity being burned
var burn_damage_per_tick: float = DEFAULT_BURN_DAMAGE_PER_TICK  # Can be customized per source
#endregion

##############################################################################
# INITIALIZATION
##############################################################################

func _ready():
	target_node = get_parent()
	set_process(false)  # Only process when burning

##############################################################################
# BURN APPLICATION
##############################################################################

func apply_burn(custom_damage_per_tick: float = -1.0):
	"""Apply or refresh burn effect - doesn't stack, just refreshes duration"""
	# Set custom damage if provided, otherwise use existing/default
	if custom_damage_per_tick > 0.0:
		burn_damage_per_tick = custom_damage_per_tick
	elif not is_burning:
		burn_damage_per_tick = DEFAULT_BURN_DAMAGE_PER_TICK

	if is_burning:
		# Already burning - refresh duration instead of stacking
		burn_timer = BURN_DURATION
		print("[BURN] Refreshed burn on ", target_node.name, " (duration reset to ", BURN_DURATION, "s, ", burn_damage_per_tick, " dmg/tick)")
	else:
		# Start new burn
		is_burning = true
		burn_timer = BURN_DURATION
		tick_timer = 0.0
		set_process(true)
		print("[BURN] Applied burn to ", target_node.name, " (", burn_damage_per_tick, " dmg x ", TICKS_PER_SECOND, "/sec for ", BURN_DURATION, "s)")

##############################################################################
# UPDATE LOOP
##############################################################################

func _process(delta):
	if not is_burning:
		set_process(false)
		return

	# Update timers
	burn_timer -= delta
	tick_timer += delta

	# Apply damage tick
	if tick_timer >= tick_interval:
		tick_timer = 0.0
		_apply_burn_tick()

	# Check if burn expired
	if burn_timer <= 0.0:
		_end_burn()

func _apply_burn_tick():
	"""Deal one tick of burn damage"""
	if target_node and target_node.has_method("take_damage"):
		target_node.take_damage(burn_damage_per_tick)
		print("[BURN] Dealt ", burn_damage_per_tick, " burn damage to ", target_node.name)

func _end_burn():
	"""Stop burning"""
	is_burning = false
	burn_timer = 0.0
	tick_timer = 0.0
	set_process(false)
	print("[BURN] Burn effect ended on ", target_node.name)
