class_name MeshSampler extends RefCounted

@export var cell_size := 0.5

@export var nodes: PackedVector3Array = []
@export var edges: PackedInt64Array = []
@export var first_edge: PackedInt64Array = [] # Index of first edge in edges for node with id
@export var degree: PackedInt64Array = [] # Number of edges for each node

@export var bins: Dictionary[Vector3i, int] = {}
@export var owner_range: Dictionary[RID, PackedInt64Array] = {}

func add_node(p: Vector3) -> int:
	var node_key = Vector3i(p / cell_size)
	var node_id = len(nodes) # Reuse unused ids
	
	# Consider resizing here first if needed
	nodes.push_back(p)
	first_edge.push_back(-1)
	bins.set(node_key, node_id)
	return node_id


func get_neighbors(key: Vector3i) -> Array[Vector3i]:
	var keys = bins.keys()
	if key not in keys:
		return []
	var result: Array[Vector3i] = []
	var r := int(ceil(1.2 / cell_size))
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var neighbor := Vector3i(key.x + dx, key.y + dy, key.z + dz)
				if keys.has(neighbor):
					result.push_back(neighbor)
	return result


func get_bin_neighbors(node: int) -> PackedInt64Array:
	if node >= len(nodes):
		printerr("Out of bounds check")
		return []
	var start := first_edge[node]
	if start < 0: return []
	return edges.slice(start, degree[node])


func check_reachability(start: Vector3, end: Vector3) -> bool:
	var map = NavigationManager.current_map
	print(NavigationServer3D.map_get_iteration_id(map))
	var path := NavigationServer3D.map_get_path(map, start, end, true)
	if len(path) < 2: return false
	if path[-1].distance_to(end) > cell_size: return false
	var euclidian = start.distance_to(end)
	var path_length = 0.0
	for i in range(1, len(path)):
		path_length += path[i-1].distance_to(path[i])
	return path_length <= euclidian * 1.2


func _alloc_adjacency() -> Array[Array]:
	var adj: Array[Array] = []
	for i in range(len(nodes)):
		adj.push_back([])
	return adj

# This does a complete rebuild regardless of which regions were affected
# For large maps this will be too exhaustive
func build_adjacency(max_edge_distance: float) -> Array[Array]:
	var adjacency := _alloc_adjacency()
	for i in nodes.size():
		var node := nodes[i]
		var neighbors := get_neighbors(Vector3i(node / cell_size))
		for n_key in neighbors:
			var j := bins[n_key]
			if j <= i: continue
			var neighbor := nodes[j]
			if node.distance_to(neighbor) > max_edge_distance + 1: continue
			if check_reachability(node, neighbor):
				adjacency[i].push_back(j)
				adjacency[j].push_back(i)
	return adjacency


func adjacency_to_csr(adjacency: Array[Array]):
	var num_nodes = len(nodes)
	first_edge.resize(num_nodes)
	degree.resize(num_nodes)
	edges = PackedInt64Array()
	
	var offset = 0
	for i in num_nodes:
		var node_edges := adjacency[i]
		degree[i] = len(node_edges)
		if len(node_edges) == 0:
			first_edge[i] == -1
		else:
			edges.append_array(node_edges)
			first_edge[i] = offset
			offset += len(node_edges)


func sample_region(region: RID):
	var added = PackedInt64Array()
	var aabb := NavigationServer3D.region_get_bounds(region)
	if aabb.size == Vector3.ZERO: return []
	var y = Vector3(0, aabb.position.y, 0)
	
	var step_x := cell_size * sqrt(3.0)
	var step_z := cell_size * 1.5
	
	var min_xi = floor(aabb.position.x / step_x)
	var max_xi = ceil(aabb.end.x / step_x)
	var min_zi = floor(aabb.position.z / step_z)
	var max_zi = ceil(aabb.end.z / step_z)
	
	for zi in range(min_zi, max_zi+1):
		var x_offset = (zi & 1) * (step_x * 0.5) # stagger every other row
		var z = zi * step_z
		
		for xi in range(min_xi, max_xi+1):
			var original_point = Vector3(xi * step_x + x_offset, 0, z) + y
			var point := NavigationServer3D.region_get_closest_point(region, original_point)
			if point == Vector3.INF: continue
			
			if Math.horizontal_distance(point, original_point) > cell_size: continue
			var id := add_node(point)
			added.push_back(id)
	return added
