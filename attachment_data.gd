##############################################################################
# Attachment Data Resource
# Defines properties and stat modifiers for weapon attachments
##############################################################################

extends Resource
class_name AttachmentData

@export var attachment_id: String = ""
@export var attachment_name: String = ""
@export_enum("muzzle", "barrel", "rail", "stock", "optic", "rear_grip", "foregrip", "underbarrel", "magazine", "hop_up", "ammo_type") var attachment_slot: String = "muzzle"
@export var mesh_scene_path: String = ""  # Path to visual mesh scene (e.g., "res://attachments/suppressor_01.tscn")

## Stat modifiers applied when this attachment is equipped
## Format: {"stat_name": {"type": "additive|multiplicative|override", "value": float}}
## Examples:
##   {"damage": {"type": "additive", "value": 5.0}}  # +5 damage
##   {"fire_rate": {"type": "multiplicative", "value": 0.9}}  # 10% faster fire rate
##   {"ads_zoom": {"type": "override", "value": 45.0}}  # Set ADS FOV to 45
@export var stat_modifiers: Dictionary = {}

## Material overrides for this attachment
## Can override specific material slots with custom materials
@export var material_overrides: Dictionary = {}

## If true, attachment inherits weapon's primary/secondary materials
## If false, uses its own materials exclusively
@export var inherits_weapon_material: bool = true

## Description for UI display
@export_multiline var description: String = ""

## Icon for UI display
@export var icon_path: String = ""

## Automatic positioning system
## If set, this attachment will mount to another attachment instead of the base weapon
## Example: "barrel" means muzzle attachments mount to the barrel's end, not the weapon
@export var parent_attachment_slot: String = ""

## Where on the parent to mount this attachment
## "end" = furthest point forward (for barrel/muzzle chaining)
## "top" = highest point (for optics)
## "bottom" = lowest point (for foregrips)
## "rear" = furthest point backward (for stocks)
@export_enum("end", "top", "bottom", "rear", "center") var mount_point: String = "end"

## Fine-tune offset from auto-calculated position (in local space)
@export var position_offset: Vector3 = Vector3.ZERO
