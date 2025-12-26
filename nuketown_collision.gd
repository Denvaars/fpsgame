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

	# Remove any existing collision first
	print("Removing old collision...")
	_remove_existing_collision(nuketown_scene)

	# First pass: collect meshes and categorize them
	var large_meshes = []
	var small_meshes = []
	_collect_meshes(nuketown_scene, large_meshes, small_meshes)

	print("Found ", large_meshes.size(), " large meshes and ", small_meshes.size(), " small meshes")

	# Add collision to large meshes individually
	print("Adding trimesh collision to ", large_meshes.size(), " large meshes...")
	for mesh in large_meshes:
		mesh.create_trimesh_collision()

	# Group and add collision to small meshes
	var groups = _group_nearby_meshes(small_meshes, 5.0)  # 5m grouping distance
	print("Grouped small meshes into ", groups.size(), " collision groups")

	for i in range(groups.size()):
		var group = groups[i]
		print("  Group ", i, ": ", group.size(), " meshes")
		_create_group_collision(group, parent)

	print("=== Finished! Processed ", large_meshes.size() + small_meshes.size(), " meshes ===")
	collision_added = true

	# Remove this script after collision is added (only needs to run once)
	queue_free()

func _remove_existing_collision(node):
	"""Recursively remove all existing collision bodies"""
	if node is MeshInstance3D:
		var to_remove = []
		for child in node.get_children():
			if child is StaticBody3D:
				to_remove.append(child)

		for child in to_remove:
			child.queue_free()

	# Recurse
	for child in node.get_children():
		_remove_existing_collision(child)

func _collect_meshes(node, large_meshes: Array, small_meshes: Array):
	"""Recursively collect and categorize meshes"""
	if node is MeshInstance3D:
		var mesh_instance = node as MeshInstance3D
		if mesh_instance.mesh:
			# Get mesh size
			var aabb = mesh_instance.mesh.get_aabb()
			var max_dimension = max(aabb.size.x, max(aabb.size.y, aabb.size.z))

			if max_dimension > 1.0:
				large_meshes.append(mesh_instance)
			else:
				small_meshes.append(mesh_instance)

	# Recurse
	for child in node.get_children():
		_collect_meshes(child, large_meshes, small_meshes)

func _group_nearby_meshes(meshes: Array, max_distance: float) -> Array:
	"""Group meshes by proximity using simple clustering"""
	var groups = []
	var ungrouped = meshes.duplicate()

	while not ungrouped.is_empty():
		var group = []
		var seed = ungrouped.pop_front()
		group.append(seed)

		# Find all meshes near this seed
		var i = 0
		while i < ungrouped.size():
			var mesh = ungrouped[i]
			var is_near_group = false

			# Check if mesh is near any mesh in current group
			for group_mesh in group:
				var dist = mesh.global_position.distance_to(group_mesh.global_position)
				if dist < max_distance:
					is_near_group = true
					break

			if is_near_group:
				group.append(mesh)
				ungrouped.remove_at(i)
			else:
				i += 1

		groups.append(group)

	return groups

func _create_group_collision(group: Array, parent: Node):
	"""Create a single collision shape for a group of meshes"""
	if group.is_empty():
		return

	# Create a StaticBody3D for this group
	var static_body = StaticBody3D.new()
	static_body.name = "CollisionGroup_" + str(randi())
	parent.add_child(static_body)

	# Collect all vertices from all meshes in the group
	var all_vertices = PackedVector3Array()

	for mesh_instance in group:
		var mesh = mesh_instance.mesh
		var global_transform = mesh_instance.global_transform

		# Get vertices from mesh
		if mesh:
			var surface_count = mesh.get_surface_count()
			for i in range(surface_count):
				var arrays = mesh.surface_get_arrays(i)
				var vertices = arrays[Mesh.ARRAY_VERTEX]

				# Transform vertices to world space
				for vertex in vertices:
					all_vertices.append(global_transform * vertex)

	# Create a single convex collision from all vertices
	if all_vertices.size() > 0:
		var shape = ConvexPolygonShape3D.new()
		shape.points = all_vertices

		var collision_shape = CollisionShape3D.new()
		collision_shape.shape = shape
		static_body.add_child(collision_shape)
