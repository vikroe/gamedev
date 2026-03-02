class_name CurveRenderer extends MeshInstance3D

enum Type {
  PATH,
  CURVE,
}

@export var thickness := 0.1
@export var samples := 16
@export var corner_steps := 3
@export var type := Type.PATH
@export var material: Material

var points: PackedVector3Array = []
var curve: Curve3D = null
var camera: Camera3D


func _preprocess_points() -> PackedVector3Array:
  if type == Type.CURVE and curve:
    points = curve.get_baked_points()
  if len(points) < 2:
    return []
  var processed_points = [points[0]]
  for i in range(1, len(points)):
    if points[i] == processed_points[-1]:
      continue
    processed_points.push_back(points[i])
  return processed_points


func _sample_curve() -> PackedVector3Array:
  if not curve:
    return []
  var result = PackedVector3Array([])
  var length = curve.get_baked_length()
  for i in samples:
    var point = curve.sample_baked((float(i) / float(samples - 1)) * length)
    result.push_back(point)
  return result


func _calc_ortho(camera_origin: Vector3, a: Vector3, b: Vector3):
  var ab = b - a
  return (camera_origin - (a + b) / 2).cross(ab).normalized() * thickness


func _process(_delta: float):
  mesh.clear_surfaces()
  var used_points = _preprocess_points()
  if len(used_points) < 2:
    return
  camera = get_viewport().get_camera_3d()
  if camera == null:
    return
  var camera_origin = to_local(camera.global_position)

  mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)

  var uv_remainder = 0
  for i in range(len(used_points) - 1):
    var a = to_local(used_points[i])
    var b = to_local(used_points[i + 1])

    var ab = b - a

    var ortho_ab = _calc_ortho(camera_origin, a, b)

    var a1 = a + ortho_ab
    var a2 = a - ortho_ab
    var b1 = b + ortho_ab
    var b2 = b - ortho_ab

    var ab_length = ab.length()
    var uv_start = uv_remainder
    var uv_end = uv_start + ab_length
    uv_remainder = uv_end

    mesh.surface_set_uv(Vector2(uv_start, 0))
    mesh.surface_add_vertex(a1)
    mesh.surface_set_uv(Vector2(uv_end, 0))
    mesh.surface_add_vertex(b1)
    mesh.surface_set_uv(Vector2(uv_start, 1))
    mesh.surface_add_vertex(a2)
    mesh.surface_set_uv(Vector2(uv_end, 0))
    mesh.surface_add_vertex(b1)
    mesh.surface_set_uv(Vector2(uv_end, 1))
    mesh.surface_add_vertex(b2)
    mesh.surface_set_uv(Vector2(uv_start, 1))
    mesh.surface_add_vertex(a2)

    if i >= len(used_points) - 2 or corner_steps == 0:
      continue
    else:
      var c = to_local(used_points[i + 2])
      var bc_ortho = _calc_ortho(camera_origin, b, c)

      var angle_dot = ab.dot(bc_ortho)
      if angle_dot > 0:
        uv_remainder += corner(b, b1, b + bc_ortho, corner_steps, uv_remainder, true)
      else:
        uv_remainder += corner(b, b - bc_ortho, b2, corner_steps, uv_remainder, false)
  mesh.surface_end()
  mesh.surface_set_material(0, material)


func corner(
  center: Vector3, start: Vector3, end: Vector3, num_steps: int, uv_offset: float, cw: bool
):
  var point_array: Array[Vector3] = []
  var uv_array: Array[float] = []
  for i in range(num_steps + 1):
    point_array.push_back(Vector3(0, 0, 0))
    uv_array.push_back(uv_offset)
  point_array[0] = start
  point_array[-1] = end

  var axis = start.cross(end).normalized()
  if axis == Vector3.ZERO:
    return 0
  var offset = start - center
  var angle = offset.angle_to(end - center)
  var distance := 0.0

  for i in range(1, num_steps):
    point_array[i] = (center + offset.rotated(axis, lerp(0.0, angle, float(i) / num_steps)))
    distance += point_array[i].distance_to(point_array[i - 1])
  distance += point_array[-1].distance_to(point_array[-2])
  distance = distance / 20
  if not cw:
    uv_array[0] = uv_offset + distance
  for i in range(1, num_steps + 1):
    if cw:
      uv_array[i] = uv_offset + lerpf(0, distance, float(i) / num_steps)
    else:
      uv_array[i] = uv_offset + lerpf(distance, 0, float(i) / num_steps)
    mesh.surface_set_uv(Vector2(uv_array[i - 1], 0))
    mesh.surface_add_vertex(point_array[i - 1])
    mesh.surface_set_uv(Vector2(uv_array[i], 0))
    mesh.surface_add_vertex(point_array[i])
    mesh.surface_set_uv(Vector2(uv_array[i], 0.5))
    mesh.surface_add_vertex(center)
  return distance
