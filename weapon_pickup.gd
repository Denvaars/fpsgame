extends RigidBody3D

# Weapon type: "ar15", "ak47", "m4a1", "scar", "g36", "shotgun", "smg", "sniper", "pistol", "knife"
@export var weapon_type: String = "ar15"
@export var ammo: int = 30

@onready var mesh_instance = $MeshInstance3D
@onready var collision_shape = $CollisionShape3D
@onready var interaction_area = $InteractionArea

var can_pickup = true
var weapon_model_node: Node3D = null
var attachment_config: Dictionary = {}  # Store equipped attachments

# Map weapon types to their scene files
const WEAPON_SCENES = {
	"test_ar15": "res://base_weapon.tscn",
	"ar15": "res://ar15.tscn",
	"ak47": "res://ak47.tscn",
	"m4a1": "res://m4a1.tscn",
	"scar": "res://scar.tscn",
	"g36": "res://g36.tscn",
	"shotgun": "res://shotgun.tscn",
	"smg": "res://smg.tscn",
	"sniper": "res://sniper.tscn",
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

			# Special handling for modular BaseWeapon
			if weapon_type == "test_ar15":
				# Initialize BaseWeapon with config
				var config = WeaponDefaults.create_test_ar15_config()
				# Restore saved attachments
				if not attachment_config.is_empty():
					config.equipped_attachments = attachment_config.duplicate()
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

func set_weapon_data(type: String, current_ammo: int, attachments: Dictionary = {}):
	weapon_type = type
	ammo = current_ammo
	attachment_config = attachments
	update_weapon_model()

func get_weapon_type() -> String:
	return weapon_type

func get_ammo() -> int:
	return ammo

func get_attachment_config() -> Dictionary:
	return attachment_config
