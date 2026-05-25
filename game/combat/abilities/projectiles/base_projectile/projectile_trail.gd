@tool
class_name ProjectileTrail extends MeshInstance3D

@export var enabled: bool = true
@export var speed_scale := 1.0

@export var width: float = 1.0
@export var width_over_lifetime: Curve
@export var motion_threshold: float = 0.1
@export var lifetime: float = 1.0
@export var texture_length: float = 1.0

var points: Array[Vector3] = []
var uvs: Array[float] = []
var age: Array[float] = []
var previous_position: Vector3
var texture_offset: float = 1.0


func _ready() -> void:
  previous_position = get_global_transform().origin
  scale = get_parent().get_global_transform().basis.get_scale()
  mesh = ImmediateMesh.new()
  texture_offset = randf_range(0.0, 2.0)


func _process(delta: float) -> void:
  append_points()
  for i in points.size():
    age[i] += delta * speed_scale
  clear_points()
  mesh.clear_surfaces()
  if points.size() < 2:
    return
  mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)

  var cam: Camera3D
  var cam_pos := Vector3()
  if Engine.is_editor_hint():
    cam = EditorInterface.get_editor_viewport_3d(0).get_camera_3d()
  else:
    cam = get_viewport().get_camera_3d()
  if cam:
    cam_pos = cam.global_position

  # clear_points() guarantees at most one expired point at index 0; everything after is alive.
  var first_alive := 1 if age[0] >= lifetime else 0
  var alive_count := points.size() - first_alive
  var dir := Vector3()
  for i in points.size():
    if i + 1 < points.size():
      dir = (points[i + 1] - points[i]).normalized()
    var normalized_age := clampf(age[i] / lifetime, 0, 1)
    var normalized_alive := 1.0
    if alive_count > 0:
      normalized_alive = 1.0 - clampf(float(i - first_alive) / float(alive_count), 0, 1)
    var w := 1.0
    if width_over_lifetime:
      w = width_over_lifetime.sample(normalized_alive)
    # Billboard offset: perpendicular to both path direction and view vector, so the ribbon always faces the camera.
    var tangent := (
      dir.cross((cam_pos - points[i]).normalized()).normalized() * get_global_scale() * width * w
    )
    var uv_normalized := float(i) / (points.size() - 1)
    var t0 := uvs[i]
    # Vertex color is repurposed as a shader data channel: (age, position-along-strip, alive-fraction).
    mesh.surface_set_uv(Vector2(0, t0))
    mesh.surface_set_color(Color(normalized_age, uv_normalized, normalized_alive, 1))
    mesh.surface_add_vertex(to_local(points[i] + tangent))
    mesh.surface_set_uv(Vector2(1, t0))
    mesh.surface_set_color(Color(normalized_age, uv_normalized, normalized_alive, 1))
    mesh.surface_add_vertex(to_local(points[i] - tangent))
  mesh.surface_end()


func append_points() -> void:
  if !enabled:
    return
  var pos := global_position
  # Insert one sample per motion_threshold of distance traveled, so fast motion stays continuous instead of leaving gaps.
  var amount := int((previous_position - pos).length() / maxf(0.01, motion_threshold))
  if !amount:
    return
  var dir := (pos - previous_position).normalized()
  # Stagger the ages of the batch so they don't all share an identical age and fade in a step.
  var age_delta := 0.0
  if !age.is_empty():
    age_delta = age.back() / float(amount)
  for i in amount:
    var next := previous_position + dir * motion_threshold
    points.append(next)
    uvs.append(texture_offset)
    age.append(i * age_delta)
    # Decrement in texture-space by the segment's world length, keeping the texture locked to world space rather than the moving head.
    texture_offset -= motion_threshold / max(texture_length * get_global_scale(), 0.001)
    previous_position = next


func clear_points() -> void:
  if age.is_empty():
    return
  var oldest_index := -1
  for i in age.size():
    if age[i] < lifetime:
      oldest_index = i
      break
  if oldest_index == -1:
    # Nothing alive: drop the head one-per-frame so the tail fades instead of popping.
    points.remove_at(0)
    uvs.remove_at(0)
    age.remove_at(0)
  elif oldest_index > 1:
    # Keep one expired point before the alive range so the strip's tail has geometry to interpolate from.
    points = points.slice(oldest_index - 1, points.size())
    uvs = uvs.slice(oldest_index - 1, uvs.size())
    age = age.slice(oldest_index - 1, age.size())


func get_global_scale() -> float:
  var t := global_transform
  return maxf(t.basis.y.length(), 0.001)
