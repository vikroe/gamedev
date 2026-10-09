class_name Math extends Object


static func horizontal(vector: Vector3) -> Vector3:
  return Vector3(vector.x, 0, vector.z)


static func horizontal_distance(vector1: Vector3, vector2: Vector3) -> float:
  return horizontal(vector1).distance_to(horizontal(vector2))


static func calculate_distance(start: Vector3, path: PackedVector3Array) -> float:
  var distance = 0
  var current_waypoint = start
  if path.is_empty():
    return 0
  for waypoint in path:
    distance += horizontal_distance(current_waypoint, waypoint)
    current_waypoint = waypoint
  return distance


static func trim_path(path: PackedVector3Array, max_distance: float) -> PackedVector3Array:
  if len(path) == 0:
    return path
  var distance = 0
  var trimmed_path: PackedVector3Array = [path[0]]
  for i in range(len(path)):
    if i == len(path) - 1:
      break
    var step = horizontal_distance(path[i], path[i + 1])
    if step + distance < max_distance:
      trimmed_path.push_back(path[i + 1])
    else:
      var last_stretch = path[i + 1] - path[i]
      last_stretch *= (max_distance - distance) / step
      trimmed_path.push_back(path[i] + last_stretch)
      break
    distance += step
  return trimmed_path


# Similar to trim path but also returns the remainder
static func split_path_by_distance(
  path: PackedVector3Array, max_distance: float
) -> Array[PackedVector3Array]:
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
    var step = horizontal_distance(path[i], path[i + 1])
    if step + distance < max_distance:
      actual_path.push_back(path[i + 1])
    else:
      var last_stretch = path[i + 1] - path[i]
      last_stretch *= (max_distance - distance) / step
      actual_path.push_back(path[i] + last_stretch)
      remainder.push_back(path[i] + last_stretch)
      remainder.append_array(path.slice(i + 1))
      break
    distance += step
  return [actual_path, remainder]


static func die_roll(dice: Array[int], coefficient: int = 0) -> int:
  var result = coefficient
  for die in dice:
    result += randi_range(1, die)
  return result
