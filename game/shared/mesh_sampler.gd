class_name MeshSampler extends RefCounted

@export var cell_size := 0.2

var nodes: PackedVector3Array = []
var edges: PackedInt32Array = []
var first_edge: PackedInt32Array = []  # Index of first edge in edges for node with id
var degree: PackedInt32Array = []  # Number of edges for each node

var bins: Dictionary[Vector3i, int] = {}
var owner_range: Dictionary[RID, PackedInt32Array] = {}


func _add_node(p: Vector3) -> int:
  var node_key = Vector3i(p / cell_size)
  var node_id = len(nodes)  # Reuse unused ids

  # Consider resizing here first if needed
  nodes.push_back(p)
  first_edge.push_back(-1)
  bins.set(node_key, node_id)
  return node_id


func _get_neighbors(key: Vector3i) -> Array[Vector3i]:
  if not bins.has(key):
    return []
  var result: Array[Vector3i] = []
  var r := 2
  for dx in range(-r, r + 1):
    for dy in range(-r, r + 1):
      for dz in range(-r, r + 1):
        var neighbor := Vector3i(key.x + dx, key.y + dy, key.z + dz)
        if bins.has(neighbor):
          result.push_back(neighbor)
  return result


func _get_bin_neighbors(node: int) -> PackedInt32Array:
  if node >= len(nodes):
    printerr("Out of bounds check")
    return []
  var start := first_edge[node]
  if start < 0:
    return []
  return edges.slice(start, start + degree[node])


func _check_reachability(start: Vector3, end: Vector3) -> bool:
  var map = NavigationManager.current_map
  # For close nodes, check if the midpoint is on the navmesh — much cheaper than a full path query
  var midpoint = (start + end) * 0.5
  var closest_mid = NavigationServer3D.map_get_closest_point(map, midpoint)
  if closest_mid.distance_to(midpoint) <= cell_size * 0.5:
    return true
  # Fall back to full path query for edges near obstacles/gaps
  var path := NavigationServer3D.map_get_path(map, start, end, true)
  if len(path) < 2:
    return false
  if path[-1].distance_to(end) > cell_size:
    return false
  var euclidian = start.distance_to(end)
  var path_length = 0.0
  for i in range(1, len(path)):
    path_length += path[i - 1].distance_to(path[i])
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
    var neighbors := _get_neighbors(Vector3i(node / cell_size))
    for n_key in neighbors:
      var j := bins[n_key]
      if j <= i:
        continue
      var neighbor := nodes[j]
      if node.distance_to(neighbor) > max_edge_distance:
        continue
      if _check_reachability(node, neighbor):
        adjacency[i].push_back(j)
        adjacency[j].push_back(i)
  return adjacency


func adjacency_to_csr(adjacency: Array[Array]):
  var num_nodes = len(nodes)
  first_edge.resize(num_nodes)
  degree.resize(num_nodes)
  edges = PackedInt32Array()

  var offset = 0
  for i in num_nodes:
    var node_edges := adjacency[i]
    degree[i] = len(node_edges)
    if len(node_edges) == 0:
      first_edge[i] = -1
    else:
      edges.append_array(node_edges)
      first_edge[i] = offset
      offset += len(node_edges)


func sample_region(region: RID):
  var added = PackedInt32Array()
  var aabb := NavigationServer3D.region_get_bounds(region)
  if aabb.size == Vector3.ZERO:
    return []
  owner_range.set(region, PackedInt32Array())

  var y_start = Vector3(0, aabb.position.y, 0)
  var y_end = Vector3(0, aabb.end.y, 0)

  var step_x := cell_size * sqrt(3.0)
  var step_z := cell_size * 1.5

  var min_xi = floor(aabb.position.x / step_x)
  var max_xi = ceil(aabb.end.x / step_x)
  var min_zi = floor(aabb.position.z / step_z)
  var max_zi = ceil(aabb.end.z / step_z)

  for zi in range(min_zi, max_zi + 1):
    var x_offset = (zi & 1) * (step_x * 0.5)  # stagger every other row
    var z = zi * step_z

    for xi in range(min_xi, max_xi + 1):
      var horizontal = Vector3(xi * step_x + x_offset, 0, z)
      var original_point_start = horizontal + y_start
      var original_point_end = horizontal + y_end
      var point := NavigationServer3D.region_get_closest_point_to_segment(
        region, original_point_start, original_point_end
      )
      if point == Vector3.INF:
        continue
      if Math.horizontal_distance(point, original_point_start) > cell_size:
        continue
      var id := _add_node(point)
      added.push_back(id)
      owner_range[region].push_back(id)
  return added


func closest_node_in_region(region: RID, position: Vector3) -> int:
  var region_range = owner_range.get(region, [])

  var best_node: int = -1
  var best_distance: float = INF

  for id in region_range:
    var node_position = nodes[id]
    var distance = node_position.distance_to(position)
    if best_distance > distance:
      best_distance = distance
      best_node = id
  return best_node


func bfs(start_id: int, max_distance: float, quality_func: Callable) -> Vector3:
  var current_candidate = start_id
  var candidate_score = -INF

  var frontier := [start_id]
  var distances := {start_id: 0.0}
  var visited: Array[int] = []

  while len(frontier):
    var current_point = frontier.pop_front()
    visited.push_back(current_point)

    var quality = quality_func.call(nodes[current_point], distances[current_point], max_distance)
    if quality > candidate_score:
      candidate_score = quality
      current_candidate = current_point
    var neighbors = _get_bin_neighbors(current_point)
    for n in neighbors:
      if n in visited or n in frontier:
        continue
      var step = nodes[current_point].distance_to(nodes[n])
      var distance = distances.get(current_point) + step
      if distance > max_distance:
        continue
      distances.set(n, distance)
      frontier.push_back(n)
  if candidate_score == -INF:
    return Vector3.INF
  return nodes[current_candidate]


func bfs_from_point(
  region: RID, start: Vector3, max_distance: float, quality_func: Callable
) -> Vector3:
  var start_id := closest_node_in_region(region, start)
  var current_candidate := start_id
  var candidate_score := -INF

  var frontier := [start_id]
  var distances := {start_id: start.distance_to(nodes[start_id])}
  var visited: Array[int] = []

  while len(frontier):
    var current_point = frontier.pop_front()
    visited.push_back(current_point)

    var quality = quality_func.call(nodes[current_point], distances[current_point], max_distance)
    if quality > candidate_score:
      candidate_score = quality
      current_candidate = current_point
    var neighbors = _get_bin_neighbors(current_point)
    for n in neighbors:
      if n in visited or n in frontier:
        continue
      var step = nodes[current_point].distance_to(nodes[n])
      var distance = distances.get(current_point) + step
      if distance > max_distance:
        continue
      distances.set(n, distance)
      frontier.push_back(n)
  if candidate_score == -INF:
    return Vector3.INF
  return nodes[current_candidate]
