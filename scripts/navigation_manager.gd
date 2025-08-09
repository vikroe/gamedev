extends Node

var current_map: RID = RID()
var source_data_map: Dictionary[RID, NavigationMeshSourceGeometryData3D] = {}
var source_mesh_map: Dictionary[RID, NavigationMesh] = {}
var source_region_map: Dictionary[RID, NavigationRegion3D] = {}

func setup_navigation_manager(regions: Array[NavigationRegion3D]):
	# Create and setup a map
	current_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(current_map, 0.1)
	NavigationServer3D.map_set_active(current_map, true)
	
	# Add the regions to the map and save their data
	for region in regions:
		var rid = region.get_rid()
		NavigationServer3D.region_set_map(rid, current_map)
		var navigation_mesh := region.navigation_mesh
		var source_data = NavigationMeshSourceGeometryData3D.new()
		NavigationServer3D.parse_source_geometry_data(navigation_mesh, source_data, region)
		source_data_map.set(rid, source_data)
		source_mesh_map.set(rid, navigation_mesh)
		source_region_map.set(rid, region)
		
	# Assign navigators to the new map
	var navigators = get_tree().get_nodes_in_group("Navigator")
	for navigator in navigators:
		if navigator is Navigator:
			navigator.navigation_agent.set_navigation_map(current_map)


func wait_for_map_sync():
	while NavigationServer3D.map_get_iteration_id(current_map) == 0:
		NavigationServer3D.map_force_update(current_map)
		await NavigationServer3D.map_changed


func get_navigation_region(position: Vector3):
	await wait_for_map_sync()
	return NavigationServer3D.map_get_closest_point_owner(current_map, position)


# In the future we could try doing some caching of obstacles per navigation region
func rebake_with_obstacles(obstacles: Array[NavigationObstacle3D]):
	await wait_for_map_sync()
	
	var regions_to_update: Dictionary[RID, Array] = {}
	for obstacle in obstacles:
		if obstacle.affect_navigation_mesh:
			var region = await get_navigation_region(obstacle.global_position)
			if not regions_to_update.has(region):
				regions_to_update.set(region, [obstacle])
			else:
				regions_to_update[region].append(obstacle)

	for region in regions_to_update.keys():
		var source_data := source_data_map[region].duplicate() as NavigationMeshSourceGeometryData3D
		var navigation_mesh := source_mesh_map[region]
		for obstacle in regions_to_update[region] as Array[NavigationObstacle3D]:
			if obstacle.affect_navigation_mesh:
				var vertices = PackedVector3Array([])
				for vertex in obstacle.vertices:
					vertices.append(obstacle.to_global(vertex))
				source_data.add_projected_obstruction(
						vertices,
						obstacle.global_position.y,
						obstacle.height,
						obstacle.carve_navigation_mesh
					)
		NavigationServer3D.bake_from_source_geometry_data(
			navigation_mesh,
			source_data
		)
		source_region_map[region].navigation_mesh = navigation_mesh
	await NavigationServer3D.map_changed


func is_traversable_point(pos: Vector3, tolerance := 0.8) -> bool:
	if not current_map.is_valid(): return false
	await wait_for_map_sync()
	var closest = NavigationServer3D.map_get_closest_point(current_map, pos)
	return closest.distance_to(pos) <= tolerance

func find_point_on_map(pos: Vector3) -> Vector3:
	if not current_map.is_valid(): printerr("Current map is not valid!")
	return NavigationServer3D.map_get_closest_point(current_map, pos)
	
func map_get_path(start: Vector3, end: Vector3) -> PackedVector3Array:
	if not current_map.is_valid(): printerr("Current map is not valid!")
	return NavigationServer3D.map_get_path(current_map, start, end, true)

func horizontal(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0, vector.z)

func horizontal_distance(vector1: Vector3, vector2: Vector3) -> float:
	return horizontal(vector1).distance_to(horizontal(vector2))

func calculate_distance(start: Vector3, path: PackedVector3Array):
	var distance = 0
	var current_waypoint = start
	for waypoint in path:
		distance += NavigationManager.horizontal_distance(current_waypoint, waypoint)
		current_waypoint = waypoint
	return distance

func trim_path(path: PackedVector3Array, max_distance: float) -> PackedVector3Array:
	if len(path) == 0:
		return path
	
	var distance = 0
	var trimmed_path: PackedVector3Array = [path[0]]
	for i in range(len(path)):
		if i == len(path) - 1:
			break
		var step = NavigationManager.horizontal_distance(path[i], path[i+1])
		if step + distance < max_distance:
			trimmed_path.push_back(path[i+1])
		else:
			var last_stretch = path[i+1] - path[i]
			last_stretch *= (max_distance - distance) / step
			trimmed_path.push_back(path[i] + last_stretch)
			break
		distance += step
	
	return trimmed_path

# Similar to trim path but also returns the remainder
func split_path_by_distance(path: PackedVector3Array, max_distance: float) -> Array[PackedVector3Array]:
	if len(path) == 0:
		return [path, []]
	if max_distance == INF:
		return [path, []]
	
	var distance = 0
	var actual_path: PackedVector3Array = [path[0]]
	var remainder: PackedVector3Array = []
	for i in range(len(path)):
		if i == len(path) - 1:
			break
		var step = NavigationManager.horizontal_distance(path[i], path[i+1])
		if step + distance < max_distance:
			actual_path.push_back(path[i+1])
		else:
			var last_stretch = path[i+1] - path[i]
			last_stretch *= (max_distance - distance) / step
			actual_path.push_back(path[i] + last_stretch)
			remainder.push_back(path[i] + last_stretch)
			remainder.append_array(path.slice(i+1))
			break
		distance += step
	
	return [actual_path, remainder]
