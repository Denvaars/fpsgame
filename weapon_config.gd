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
## Primary material color (weapon body)
@export var primary_material: Color = Color.WHITE

## Secondary material color (accents, rails, stock)
@export var secondary_material: Color = Color.BLACK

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

## Initialize default attachment sockets for AR-15 style weapon
func initialize_default_sockets():
	attachment_sockets = {
		"muzzle": {"position": Vector3(0, 0.05, -0.5), "rotation": Vector3.ZERO},
		"barrel": {"position": Vector3(0, 0, -0.3), "rotation": Vector3.ZERO},
		"optic": {"position": Vector3(0, 0.1, -0.1), "rotation": Vector3.ZERO},
		"rail": {"position": Vector3(0, 0.08, -0.2), "rotation": Vector3.ZERO},
		"stock": {"position": Vector3(0, 0, 0.2), "rotation": Vector3.ZERO},
		"rear_grip": {"position": Vector3(0, -0.05, 0.1), "rotation": Vector3.ZERO},
		"foregrip": {"position": Vector3(0, -0.05, -0.25), "rotation": Vector3.ZERO},
		"underbarrel": {"position": Vector3(0, -0.08, -0.3), "rotation": Vector3.ZERO},
		"magazine": {"position": Vector3(0, -0.1, 0), "rotation": Vector3.ZERO},
		"hop_up": {"position": Vector3(0, 0, 0), "rotation": Vector3.ZERO},  # Internal, no visual
		"ammo_type": {"position": Vector3(0, 0, 0), "rotation": Vector3.ZERO}  # Internal, no visual
	}

## Initialize default equipped attachments (all empty)
func initialize_default_attachments():
	equipped_attachments = {
		"muzzle": "",
		"barrel": "",
		"optic": "",
		"rail": "",
		"stock": "",
		"rear_grip": "",
		"foregrip": "",
		"underbarrel": "",
		"magazine": "",
		"hop_up": "",
		"ammo_type": ""
	}
