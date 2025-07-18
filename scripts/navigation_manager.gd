extends Node

var current_map: RID = RID()

func set_navigation_map(region: NavigationRegion3D):
	current_map = region.get_navigation_map()

func is_traversable_point(pos: Vector3, tolerance := 0.8) -> bool:
	if not current_map.is_valid(): return false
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
