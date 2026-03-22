extends Node

var current_map: RID = RID()
var clean_map: RID = RID()
var source_data_map: Dictionary[RID, NavigationMeshSourceGeometryData3D] = {}
var source_mesh_map: Dictionary[RID, NavigationMesh] = {}
var source_region_map: Dictionary[RID, NavigationRegion3D] = {}
var clean_regions: Array[RID] = []
var sampler: MeshSampler

var _log := GameLogger.new("NavigationManager")
var _permanent_obstacles: Array[NavigationObstacle3D] = []


func register_permanent_obstacle(obstacle: NavigationObstacle3D) -> void:
  if obstacle and not _permanent_obstacles.has(obstacle):
    _permanent_obstacles.append(obstacle)


func unregister_permanent_obstacle(obstacle: NavigationObstacle3D) -> void:
  _permanent_obstacles.erase(obstacle)


func setup_navigation_manager(regions: Array[NavigationRegion3D]):
  clear_navigation_manager()

  # Create and setup a map
  current_map = NavigationServer3D.map_create()
  NavigationServer3D.map_set_cell_size(current_map, 0.1)
  NavigationServer3D.map_set_active(current_map, true)

  sampler = MeshSampler.new()

  # Create a copy of map without obstacles
  clean_map = NavigationServer3D.map_create()
  NavigationServer3D.map_set_cell_size(clean_map, 0.1)
  NavigationServer3D.map_set_active(clean_map, true)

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

    var clean_region = NavigationServer3D.region_create()
    NavigationServer3D.region_set_navigation_mesh(clean_region, navigation_mesh.duplicate(true))
    NavigationServer3D.region_set_map(clean_region, clean_map)
    clean_regions.append(clean_region)

  # Assign game_objects to the new map
  var game_objects = get_tree().get_nodes_in_group("game_objects")
  for go in game_objects:
    if go.navigation_agent:
      go.navigation_agent.set_navigation_map(current_map)

  rebake_with_obstacles([])


func clear_navigation_manager():
  var game_objects = get_tree().get_nodes_in_group("game_objects")
  for go in game_objects:
    if go.navigation_agent:
      go.navigation_agent.set_navigation_map(RID())

  for region_rid in source_region_map.keys():
    if region_rid.is_valid():
      NavigationServer3D.region_set_map(region_rid, RID())

  for clean_region in clean_regions:
    if clean_region.is_valid():
      NavigationServer3D.region_set_map(clean_region, RID())
      NavigationServer3D.free_rid(clean_region)

  if clean_map.is_valid():
    NavigationServer3D.free_rid(clean_map)
  if current_map.is_valid():
    NavigationServer3D.free_rid(current_map)

  current_map = RID()
  clean_map = RID()
  source_data_map.clear()
  source_mesh_map.clear()
  source_region_map.clear()
  clean_regions.clear()
  sampler = null


func _exit_tree():
  clear_navigation_manager()


func setup_sampler():
  for rid in source_region_map.keys():
    # Sampling step - needed for AI
    sampler.sample_region(rid)
  var adj = sampler.build_adjacency(1.2)
  sampler.adjacency_to_csr(adj)


func wait_for_map_sync():
  while not current_map.is_valid():
    await get_tree().process_frame
  while NavigationServer3D.map_get_iteration_id(current_map) < 2:
    NavigationServer3D.map_force_update(current_map)
    await NavigationServer3D.map_changed


func get_navigation_region(position: Vector3) -> RID:
  await wait_for_map_sync()
  return NavigationServer3D.map_get_closest_point_owner(current_map, position)


# In the future we could try doing some
# caching of obstacles per navigation region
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
  if regions_to_update.is_empty():
    for region in source_data_map.keys():
      regions_to_update.set(region, [])

  for obstacle in _permanent_obstacles:
    if not is_instance_valid(obstacle) or not obstacle.affect_navigation_mesh:
      continue
    var region = await get_navigation_region(obstacle.global_position)
    if regions_to_update.has(region):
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
          vertices, obstacle.global_position.y, obstacle.height, obstacle.carve_navigation_mesh
        )
    NavigationServer3D.bake_from_source_geometry_data(navigation_mesh, source_data)
    source_region_map[region].navigation_mesh = navigation_mesh
  await NavigationServer3D.map_changed


func is_traversable_point(pos: Vector3, tolerance := 0.8) -> bool:
  if not current_map.is_valid():
    return false
  await wait_for_map_sync()
  var closest = NavigationServer3D.map_get_closest_point(current_map, pos)
  return closest.distance_to(pos) <= tolerance


func find_point_on_map(pos: Vector3, map := current_map) -> Vector3:
  if not map.is_valid():
    _log.err("Current map is not valid!")
  return NavigationServer3D.map_get_closest_point(map, pos)


func map_get_path(start: Vector3, end: Vector3) -> PackedVector3Array:
  if not current_map.is_valid():
    _log.err("Current map is not valid!")
  return NavigationServer3D.map_get_path(current_map, start, end, true)


# Helper function to find points in distance from target position
# The neighbors need to be traversible and should be reachable (eh)
func find_neighbors(origin: Vector3, target: Vector3, distance: float):
  origin = find_point_on_map(origin)
  target = find_point_on_map(target, clean_map)
  var ab = (origin - target).normalized()
  var normal = NavigationServer3D.map_get_closest_point_normal(current_map, target).normalized()
  var projection = ab - normal.dot(ab) * normal
  if projection.length() <= 1e-6:
    _log.err("The projection vector is degenerated, should not happen pls fix.")
  projection = projection.normalized()

  var neighbors: PackedVector3Array = []
  for i in range(6):
    var angle = TAU * float(i) / 6.0
    var neighbor = target + projection.rotated(normal, angle) * distance
    if await is_traversable_point(neighbor, 0.3):
      neighbors.push_back(neighbor)
  neighbors.push_back(target)
  return neighbors


func get_closest_point(origin: Vector3, candidates: PackedVector3Array):
  var params := NavigationPathQueryParameters3D.new()
  params.map = current_map
  params.start_position = origin

  var result := NavigationPathQueryResult3D.new()
  var closest := Vector3.ZERO
  var closest_distance := INF

  for c in candidates:
    # If euclidian distance is longer the path also must be longer
    if Math.horizontal_distance(c, origin) > closest_distance:
      continue
    params.target_position = c
    NavigationServer3D.query_path(params, result)
    var path := result.path
    var distance = Math.calculate_distance(origin, path)
    if distance < closest_distance:
      closest_distance = distance
      closest = c
  return closest
