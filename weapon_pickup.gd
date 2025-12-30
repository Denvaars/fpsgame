extends RigidBody3D

# Weapon type: modular weapons (see LoadoutManager.ALL_PRIMARY_WEAPONS)
# Examples: "test_ar15", "ar15", "m4a1", "qbz", "pump_shotgun", "striker", "scorpion", "mac", etc.
@export var weapon_type: String = "ar15"
@export var ammo: int = 30

@onready var mesh_instance = $MeshInstance3D
@onready var collision_shape = $CollisionShape3D
@onready var interaction_area = $InteractionArea

var can_pickup = true
var weapon_model_node: Node3D = null
var attachment_config: Dictionary = {}  # Store equipped attachments
var cosmetic_config: Dictionary = {}  # Store cosmetics (materials, etc.)
var network_id: int = -1  # Unique network ID for multiplayer sync
var being_processed: bool = false  # Flag to prevent double-pickup

# Map weapon types to their scene files (all primary weapons use base_weapon.tscn)
const WEAPON_SCENES = {
	# Modular primary weapons
	"test_ar15": "res://base_weapon.tscn",
	"ar15": "res://ar15.tscn",
	"ak47": "res://ak47.tscn",
	"m4a1": "res://base_weapon.tscn",
	"qbz": "res://base_weapon.tscn",
	"lmg": "res://base_weapon.tscn",
	"dmr": "res://base_weapon.tscn",
	"spr": "res://base_weapon.tscn",
	"heavy_sniper": "res://base_weapon.tscn",
	"pump_shotgun": "res://base_weapon.tscn",
	"striker": "res://base_weapon.tscn",
	"revolver": "res://base_weapon.tscn",
	"double_barrel": "res://base_weapon.tscn",
	"rapid_shotgun": "res://base_weapon.tscn",
	"scorpion": "res://base_weapon.tscn",
	"mac": "res://base_weapon.tscn",
	# Modular sidearms
	"cappa": "res://base_weapon.tscn",
	"deagle": "res://base_weapon.tscn",
	"auto_pistol": "res://base_weapon.tscn",
	"burst_pistol": "res://base_weapon.tscn",
	# Legacy weapons (sidearms)
	"pistol": "res://pistol.tscn",
	"knife": "res://knife.tscn"
}

func _ready():
	# Set up the weapon model based on type
	update_weapon_model()

func update_weapon_model():
	# Remove old weapon model if it exists
	if weapon_model_node:
		weapon_model_node.queue_free()
		weapon_model_node = null

	# Hide the default box mesh
	if mesh_instance:
		mesh_instance.visible = false

	# Load the weapon scene
	if weapon_type in WEAPON_SCENES:
		var weapon_scene_path = WEAPON_SCENES[weapon_type]
		var weapon_scene = load(weapon_scene_path)
		if weapon_scene:
			# Instance the weapon
			var weapon_instance = weapon_scene.instantiate()

			# Special handling for modular BaseWeapon system
			# Only include weapons that actually use base_weapon.tscn
			var modular_weapons = [
				"test_ar15", "m4a1", "pump_shotgun", "spr", "qbz", "lmg", "dmr",
				"striker", "scorpion", "mac", "rapid_shotgun", "heavy_sniper", "cappa", "revolver", 
				"double_barrel", "deagle", "auto_pistol", "burst_pistol"
				]
			if weapon_type in modular_weapons:
				# Get weapon name from type
				var weapon_name = ""
				match weapon_type:
					"test_ar15": weapon_name = "Test AR-15"
					"m4a1": weapon_name = "M4A1"
					"revolver": weapon_name = "Revolver"
					"cappa": weapon_name = "Cappa"
					"deagle": weapon_name = "Deagle"
					"auto_pistol": weapon_name = "Auto Pistol"
					"burst_pistol": weapon_name = "Burst Pistol"
					"double_barrel": weapon_name = "Double Barrel"
					"pump_shotgun": weapon_name = "Pump Shotgun"
					"rapid_shotgun": weapon_name = "Rapid Shotgun"
					"spr": weapon_name = "SPR"
					"qbz": weapon_name = "QBZ"
					"lmg": weapon_name = "LMG"
					"dmr": weapon_name = "DMR"
					"striker": weapon_name = "Striker"
					"scorpion": weapon_name = "Scorpion"
					"mac": weapon_name = "Mac"
					"heavy_sniper": weapon_name = "Heavy Sniper"

				# Initialize BaseWeapon with config
				var config = WeaponDefaults.create_default_config(weapon_name)
				# Restore saved attachments
				if not attachment_config.is_empty():
					config.equipped_attachments = attachment_config.duplicate()
				# Restore saved cosmetics (materials)
				if cosmetic_config.has("primary_material"):
					config.primary_material = cosmetic_config["primary_material"]
				if cosmetic_config.has("secondary_material"):
					config.secondary_material = cosmetic_config["secondary_material"]
				if cosmetic_config.has("emissive_material"):
					config.emissive_material = cosmetic_config["emissive_material"]
				weapon_instance.initialize(config)
				# Wait a frame for model to load
				await get_tree().process_frame

			# Find the WeaponModel node
			var weapon_model = weapon_instance.get_node_or_null("WeaponModel")
			if weapon_model:
				# Duplicate the weapon model with all children (deep copy)
				weapon_model_node = weapon_model.duplicate(DUPLICATE_USE_INSTANTIATION | DUPLICATE_SIGNALS | DUPLICATE_GROUPS | DUPLICATE_SCRIPTS)
				add_child(weapon_model_node)

				# Position and scale for world display
				weapon_model_node.position = Vector3.ZERO
				weapon_model_node.rotation_degrees = Vector3(0, 0, 90)  # Rotate to lay flat on side
				# Keep same scale as when holding (already scaled to 0.035 in base_weapon.tscn)

			# Clean up the temporary instance
			weapon_instance.queue_free()

func set_weapon_data(type: String, current_ammo: int, attachments: Dictionary = {}, cosmetics: Dictionary = {}):
	weapon_type = type
	ammo = current_ammo
	attachment_config = attachments
	cosmetic_config = cosmetics
	update_weapon_model()

func get_weapon_type() -> String:
	return weapon_type

func get_ammo() -> int:
	return ammo

func get_attachment_config() -> Dictionary:
	return attachment_config

func get_cosmetic_config() -> Dictionary:
	return cosmetic_config

func set_network_id(id: int):
	network_id = id

func get_network_id() -> int:
	return network_id

func is_being_processed() -> bool:
	return being_processed

func mark_being_processed():
	being_processed = true
