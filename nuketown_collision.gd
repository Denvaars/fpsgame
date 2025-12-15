extends Node3D

# This script runs once when the scene loads and adds collision to all meshes
# It only runs once, then removes itself

var collision_added = false

func _ready():
	if not collision_added:
		print("=== Adding collision to Nuketown meshes ===")
		call_deferred("_add_collision_to_all_meshes")

func _add_collision_to_all_meshes():
	# Get the parent (NukeTown root) and then find Sketchfab_Scene
	var parent = get_parent()
	if not parent:
		print("ERROR: Parent not found!")
		return

	var nuketown_scene = parent.get_node_or_null("Sketchfab_Scene")
	if not nuketown_scene:
		print("ERROR: Sketchfab_Scene not found!")
		print("Available nodes:")
		for child in parent.get_children():
			print("  - ", child.name)
		return

	var mesh_count = 0
	mesh_count = _add_collision_recursive(nuketown_scene)

	print("=== Finished! Added collision to ", mesh_count, " meshes ===")
	collision_added = true

	# Remove this script after collision is added (only needs to run once)
	queue_free()

func _add_collision_recursive(node) -> int:
	var count = 0

	if node is MeshInstance3D:
		var mesh_instance = node as MeshInstance3D
		if mesh_instance.mesh:
			# Check if collision already exists
			var has_collision = false
			for child in mesh_instance.get_children():
				if child is StaticBody3D:
					has_collision = true
					break

			if not has_collision:
				# Create trimesh collision
				mesh_instance.create_trimesh_collision()
				count += 1

				if count % 100 == 0:
					print("  Processed ", count, " meshes...")

	# Recurse through children
	for child in node.get_children():
		count += _add_collision_recursive(child)

	return count
