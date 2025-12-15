@tool
extends EditorScenePostImport

# This script automatically adds collision to all MeshInstance3D nodes
# when the GLB is imported - using Godot's built-in collision generation

func _post_import(scene):
	print("=== Starting collision generation for Nuketown ===")
	var mesh_count = 0
	mesh_count = _add_collision_recursive(scene)
	print("=== Finished! Added collision to ", mesh_count, " meshes ===")
	return scene

func _add_collision_recursive(node) -> int:
	var count = 0

	if node is MeshInstance3D:
		var mesh_instance = node as MeshInstance3D
		if mesh_instance.mesh:
			# Use Godot's built-in method to create trimesh collision
			# This is much faster and more reliable
			mesh_instance.create_trimesh_collision()
			count += 1

			if count % 50 == 0:
				print("  Processed ", count, " meshes...")

	# Recurse through children
	for child in node.get_children():
		count += _add_collision_recursive(child)

	return count
