##############################################################################
# Weapon Config Resource
# Stores complete weapon configuration including base stats and attachments
##############################################################################

extends Resource
class_name WeaponConfig

## Unique identifier for this weapon
@export var weapon_id: String = "ar15"

## Display name for UI
@export var weapon_name: String = "AR-15"

## Base weapon stats (before attachment modifiers)
@export var base_stats: WeaponStats

## Path to base weapon 3D model
@export var base_mesh_path: String = "res://ar15.glb"

## Attachment socket positions and rotations
## Format: {"socket_name": {"position": Vector3, "rotation": Vector3}}
## Example: {"muzzle": {"position": Vector3(0, 0.05, -0.5), "rotation": Vector3.ZERO}}
@export var attachment_sockets: Dictionary = {}

## Currently equipped attachments
## Format: {"socket_name": "attachment_id"}
## Example: {"muzzle": "suppressor_01", "optic": "reflex_red_dot"}
@export var equipped_attachments: Dictionary = {}

#region COSMETICS
## Primary material preset ID (weapon body)
## Can be a color name like "black", "white", "red" or a material resource name like "dark_aether"
@export var primary_material: String = "white"

## Secondary material preset ID (accents, rails, stock)
@export var secondary_material: String = "black"

## Emissive material preset ID (glowing parts, lights)
@export var emissive_material: String = "orange"

## Equipped decal ID
@export var equipped_decal: String = ""

## Equipped charm ID
@export var equipped_charm: String = ""

## Equipped skin ID (overrides materials with texture)
@export var equipped_skin: String = ""

## Tracer type (LOCKED TO GUN BASE - not affected by attachments)
@export_enum("none", "blue", "red", "green", "orange", "purple", "rainbow") var tracer_type: String = "none"

## Reactive animation type (LOCKED TO GUN BASE - kill counter, etc.)
@export_enum("none", "kill_counter", "glow_on_kill", "pulse") var reactive_anim: String = "none"
#endregion

#region WEAPON-SPECIFIC ATTACHMENT CONSTRAINTS
## Allowed attachment slots for this specific weapon
## If empty (default), all slots from attachment_sockets are allowed
## If populated, only the specified slots will be available in the gunsmith
## Example: Pump Shotgun uses ["bolt"] instead of ["rail"]
@export var allowed_attachment_slots: Array = []

## Allowed attachments per slot for this specific weapon
## Format: {"slot_name": ["attachment_id1", "attachment_id2", ...]}
## Example: {"ammo_type": ["ammo_standard", "ammo_fmj", "ammo_ap"]}
## If a slot is not in this dict, ALL attachments for that slot are allowed
@export var allowed_attachments: Dictionary = {}

## Override attachment stat modifiers for this specific weapon
## Format: {"attachment_id": {"stat_name": value, ...}}
## Example: {"mag_drum": {"mag_capacity": 30}}  # Drum mag gives 30 rounds for shotguns instead of default
## These overrides replace the attachment's stat_modifiers for this weapon only
@export var attachment_stat_overrides: Dictionary = {}
#endregion

## Default socket positions (shared by all weapons)
const DEFAULT_SOCKET_POSITIONS = {
	"muzzle": {"position": Vector3(0, 0.05, -0.5), "rotation": Vector3.ZERO},
	"barrel": {"position": Vector3(0, 0, -0.3), "rotation": Vector3.ZERO},
	"optic": {"position": Vector3(0, 0.1, -0.1), "rotation": Vector3.ZERO},
	"rail": {"position": Vector3(0, 0.08, -0.2), "rotation": Vector3.ZERO},
	"bolt": {"position": Vector3(0, 0.08, -0.1), "rotation": Vector3.ZERO},  # Alternative to rail for shotguns
	"stock": {"position": Vector3(0, 0, 0.2), "rotation": Vector3.ZERO},
	"rear_grip": {"position": Vector3(0, -0.05, 0.1), "rotation": Vector3.ZERO},
	"foregrip": {"position": Vector3(0, -0.05, -0.25), "rotation": Vector3.ZERO},
	"underbarrel": {"position": Vector3(0, -0.08, -0.3), "rotation": Vector3.ZERO},
	"magazine": {"position": Vector3(0, -0.1, 0), "rotation": Vector3.ZERO},
	"hop_up": {"position": Vector3(0, 0, 0), "rotation": Vector3.ZERO},  # Internal, no visual
	"ammo_type": {"position": Vector3(0, 0, 0), "rotation": Vector3.ZERO}  # Internal, no visual
}

## Initialize sockets from a list of slot names (uses default positions)
## Example: initialize_sockets(["muzzle", "barrel", "optic", "bolt", "stock", ...])
func initialize_sockets(slot_names: Array):
	attachment_sockets = {}
	for slot_name in slot_names:
		if DEFAULT_SOCKET_POSITIONS.has(slot_name):
			attachment_sockets[slot_name] = DEFAULT_SOCKET_POSITIONS[slot_name].duplicate(true)
		else:
			push_warning("Unknown socket: ", slot_name)
			# Use default zero position for unknown sockets
			attachment_sockets[slot_name] = {"position": Vector3.ZERO, "rotation": Vector3.ZERO}

## Initialize default attachment sockets for AR-15 style weapon
func initialize_default_sockets():
	initialize_sockets(["muzzle", "barrel", "optic", "rail", "stock", "rear_grip", "foregrip", "underbarrel", "magazine", "hop_up", "ammo_type"])

## Initialize default equipped attachments (automatically from sockets)
func initialize_default_attachments():
	equipped_attachments = {}
	# Automatically create entries for all sockets
	for slot_name in attachment_sockets.keys():
		equipped_attachments[slot_name] = ""

## Get allowed attachment slots for this weapon
## Returns the weapon-specific allowed slots, or all socket keys if not specified
func get_allowed_attachment_slots() -> Array:
	if allowed_attachment_slots.is_empty():
		# If no constraints, return all available slots
		return attachment_sockets.keys()
	else:
		# Return weapon-specific allowed slots
		return allowed_attachment_slots.duplicate()

## Get allowed attachments for a specific slot on this weapon
## Returns array of allowed attachment IDs, or empty array if all are allowed
func get_allowed_attachments_for_slot(slot_name: String) -> Array:
	if allowed_attachments.has(slot_name):
		return allowed_attachments[slot_name].duplicate()
	else:
		# No restrictions for this slot, all attachments allowed
		return []
