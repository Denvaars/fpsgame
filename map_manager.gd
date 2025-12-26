##############################################################################
# Map Manager - Global Singleton
# Manages available maps and current selection
##############################################################################

extends Node

# Map data structure
var maps = {
	"nuke_town": {
		"name": "Nuketown",
		"path": "res://nuke_town.tscn",
		"thumbnail": null  # Can add thumbnails later
	},
	"test_level": {
		"name": "Test Level 2",
		"path": "res://test_level2.tscn",
		"thumbnail": null
	}
}

var selected_map_id = "nuke_town"  # Default map

##############################################################################
# PUBLIC API
##############################################################################

func get_available_maps() -> Array:
	"""Returns array of map IDs"""
	return maps.keys()

func get_map_name(map_id: String) -> String:
	"""Get display name for a map"""
	if maps.has(map_id):
		return maps[map_id]["name"]
	return "Unknown"

func get_map_path(map_id: String) -> String:
	"""Get scene path for a map"""
	if maps.has(map_id):
		return maps[map_id]["path"]
	return ""

func set_selected_map(map_id: String):
	"""Set the currently selected map"""
	if maps.has(map_id):
		selected_map_id = map_id
		print("Selected map: ", get_map_name(map_id))

func get_selected_map_id() -> String:
	"""Get currently selected map ID"""
	return selected_map_id

func get_selected_map_path() -> String:
	"""Get path to currently selected map"""
	return get_map_path(selected_map_id)

func add_map(map_id: String, display_name: String, scene_path: String):
	"""Add a new map to the registry"""
	maps[map_id] = {
		"name": display_name,
		"path": scene_path,
		"thumbnail": null
	}
	print("Added map: ", display_name)
