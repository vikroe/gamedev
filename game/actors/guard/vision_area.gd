class_name VisionArea extends Area3D

signal object_seen(object: GameObject)

@export var distance: float = 10.0
@export var angle: float = 30.0
@export var num_points: int = 6
@export var threshold: float = 0.1

var _visible_bodies: Dictionary[Node3D, float] = {}
var _ray_query := PhysicsRayQueryParameters3D.new()

@onready var _vision_cone: CollisionShape3D = $VisionCone


func _ready() -> void:
  _generate_cone()


func _physics_process(delta: float) -> void:
  if monitoring:
    _check_visibility(delta)


func _generate_cone() -> void:
  var shape = ConvexPolygonShape3D.new()
  var points = PackedVector3Array()
  points.push_back(Vector3.ZERO)

  var point = Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(angle))
  point *= distance
  for p in num_points:
    if p != 0:
      point = point.rotated(Vector3.FORWARD, 2 * PI / float(num_points))
    points.push_back(point)
  shape.points = points

  _vision_cone.shape = shape


func start_tracking():
  _visible_bodies.clear()
  monitoring = true


func end_tracking():
  _visible_bodies.clear()
  monitoring = false


func _check_visibility(delta: float):
  var detected_bodies := get_overlapping_bodies()
  var tracked_bodies: Dictionary[Node3D, bool] = {}

  for body in detected_bodies:
    if body is GameObject and body != owner:
      tracked_bodies[body] = true

  var keys = tracked_bodies.keys()
  for character in keys:
    var new_value = _visible_bodies.get(character, 0.0) + delta
    _visible_bodies[character] = new_value

    var seen = _ray_test(character)
    if seen and new_value >= threshold:
      print("Spotted an enemy body {0}".format([character.name]))
      object_seen.emit(character)
  keys = _visible_bodies.keys()
  for k in keys:
    if not tracked_bodies.has(k):
      _visible_bodies.erase(k)


func _ray_test(target: GameObject) -> bool:
  var points: PackedVector3Array = []
  if not target.collider or not is_instance_valid(target.collider):
    points.push_back(target.origin)
  else:
    points = _scatter_ray_test(target.collider, 5)

  _ray_query.from = owner.origin
  _ray_query.exclude = [owner.get_rid()]
  for point in points:
    _ray_query.to = point
    var result = get_world_3d().direct_space_state.intersect_ray(_ray_query)
    if result.get("collider") == target:
      return true
  return false


func _scatter_ray_test(collider: CollisionShape3D, scatter_count: int) -> PackedVector3Array:
  var debug_shape := collider.shape.get_debug_mesh()
  var vertices = debug_shape.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  var points: PackedVector3Array = []

  for point in scatter_count:
    var local_point = vertices[randi_range(0, vertices.size() - 1)]
    points.push_back(collider.global_transform * local_point)

  return points
