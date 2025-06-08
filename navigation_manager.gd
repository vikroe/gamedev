extends Node

var current_map: RID = RID()

func set_navigation_map(region: NavigationRegion3D):
	current_map = region.get_navigation_map()

func is_traversable_point(pos: Vector3, tolerance := 0.5) -> bool:
	if not current_map.is_valid(): return false
	var closest = NavigationServer3D.map_get_closest_point(current_map, pos)
	return closest.distance_to(pos) <= tolerance

func find_point_on_map(pos: Vector3) -> Vector3:
	if not current_map.is_valid(): printerr("Current map is not valid!")
	return NavigationServer3D.map_get_closest_point(current_map, pos)
