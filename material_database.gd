##############################################################################
# Material Database
# Manages weapon material presets (colors and material resources)
##############################################################################

extends Node

# Material type enum
enum MaterialType {
	COLOR,      # Solid color material
	RESOURCE    # Material resource file (.tres)
}

# Material preset structure
class MaterialPreset:
	var id: String
	var display_name: String
	var type: MaterialType
	var color_value: Color  # Used if type == COLOR
	var resource_path: String  # Used if type == RESOURCE

	func _init(p_id: String, p_name: String, p_type: MaterialType, p_color: Color = Color.WHITE, p_path: String = ""):
		id = p_id
		display_name = p_name
		type = p_type
		color_value = p_color
		resource_path = p_path

# Database of available materials
var materials: Dictionary = {}

func _ready():
	_load_materials()

func _load_materials():
	"""Load all available materials (colors and resources)"""

	# === SOLID COLOR PRESETS ===
	materials["white"] = MaterialPreset.new("white", "White", MaterialType.COLOR, Color.WHITE)
	materials["black"] = MaterialPreset.new("black", "Black", MaterialType.COLOR, Color.BLACK)
	materials["gray"] = MaterialPreset.new("gray", "Gray", MaterialType.COLOR, Color(0.5, 0.5, 0.5))
	materials["red"] = MaterialPreset.new("red", "Red", MaterialType.COLOR, Color(0.8, 0.1, 0.1))
	materials["dark_red"] = MaterialPreset.new("dark_red", "Dark Red", MaterialType.COLOR, Color(0.4, 0.05, 0.05))
	materials["orange"] = MaterialPreset.new("orange", "Orange", MaterialType.COLOR, Color(1.0, 0.5, 0.0))
	materials["yellow"] = MaterialPreset.new("yellow", "Yellow", MaterialType.COLOR, Color(1.0, 0.9, 0.0))
	materials["green"] = MaterialPreset.new("green", "Green", MaterialType.COLOR, Color(0.1, 0.7, 0.1))
	materials["dark_green"] = MaterialPreset.new("dark_green", "Dark Green", MaterialType.COLOR, Color(0.05, 0.3, 0.05))
	materials["cyan"] = MaterialPreset.new("cyan", "Cyan", MaterialType.COLOR, Color(0.0, 0.8, 0.8))
	materials["blue"] = MaterialPreset.new("blue", "Blue", MaterialType.COLOR, Color(0.1, 0.3, 0.9))
	materials["dark_blue"] = MaterialPreset.new("dark_blue", "Dark Blue", MaterialType.COLOR, Color(0.05, 0.1, 0.4))
	materials["purple"] = MaterialPreset.new("purple", "Purple", MaterialType.COLOR, Color(0.6, 0.1, 0.8))
	materials["pink"] = MaterialPreset.new("pink", "Pink", MaterialType.COLOR, Color(1.0, 0.4, 0.8))
	materials["brown"] = MaterialPreset.new("brown", "Brown", MaterialType.COLOR, Color(0.4, 0.25, 0.1))
	materials["tan"] = MaterialPreset.new("tan", "Tan", MaterialType.COLOR, Color(0.8, 0.7, 0.5))
	materials["olive"] = MaterialPreset.new("olive", "Olive Drab", MaterialType.COLOR, Color(0.42, 0.47, 0.26))

	# === METALLIC COLORS ===
	materials["gold"] = MaterialPreset.new("gold", "Gold", MaterialType.COLOR, Color(1.0, 0.84, 0.0))
	materials["silver"] = MaterialPreset.new("silver", "Silver", MaterialType.COLOR, Color(0.75, 0.75, 0.75))
	materials["bronze"] = MaterialPreset.new("bronze", "Bronze", MaterialType.COLOR, Color(0.8, 0.5, 0.2))

	# === MATERIAL RESOURCES ===
	# Automatically load all .tres materials from materials folder
	var material_files = _get_material_files("res://materials")
	for file_path in material_files:
		var file_name = file_path.get_file().get_basename()
		var display_name = file_name.capitalize()
		materials[file_name] = MaterialPreset.new(file_name, display_name, MaterialType.RESOURCE, Color.WHITE, file_path)
		print("Loaded material resource: ", display_name, " (", file_path, ")")

func _get_material_files(path: String) -> Array:
	"""Recursively find all .tres material files in directory"""
	var files = []
	var dir = DirAccess.open(path)
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			var file_path = path + "/" + file_name
			if dir.current_is_dir():
				# Recursively search subdirectories
				if file_name != "." and file_name != "..":
					files.append_array(_get_material_files(file_path))
			elif file_name.ends_with(".tres"):
				# Check if it's a material resource
				var resource = load(file_path)
				if resource is Material:
					files.append(file_path)
			file_name = dir.get_next()
	return files

func get_material_preset(id: String) -> MaterialPreset:
	"""Get material preset by ID"""
	if materials.has(id):
		return materials[id]
	# Return white as default
	return materials["white"]

func get_all_material_ids() -> Array:
	"""Get list of all material IDs"""
	return materials.keys()

func get_all_material_names() -> Array:
	"""Get list of all material display names"""
	var names = []
	for preset in materials.values():
		names.append(preset.display_name)
	return names

func create_material_for_preset(preset: MaterialPreset) -> Material:
	"""Create a Material instance from a preset"""
	if preset.type == MaterialType.RESOURCE:
		# Load the material resource
		var mat = load(preset.resource_path)
		if mat and mat is Material:
			return mat.duplicate()
		else:
			push_error("Failed to load material resource: " + preset.resource_path)
			return _create_color_material(Color.WHITE)
	else:
		# Create a solid color material
		return _create_color_material(preset.color_value)

func _create_color_material(color: Color) -> StandardMaterial3D:
	"""Create a StandardMaterial3D with given color"""
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.2
	mat.roughness = 0.8
	return mat

func get_material_by_id(id: String) -> Material:
	"""Get a Material instance by preset ID"""
	var preset = get_material_preset(id)
	return create_material_for_preset(preset)
