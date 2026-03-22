class_name VisionArea extends Area3D

signal object_seen(object: GameObject)

@export var distance: float = 10.0
@export var angle: float = 30.0
@export var num_points: int = 6
@export var threshold: float = 0.1

var _visible_bodies: Dictionary[Node3D, float] = {}
var _log: GameLogger

@onready var _vision_cone: CollisionShape3D = $VisionCone


func _ready() -> void:
  _log = GameLogger.new(owner.name, "VisionArea")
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

  #TODO: Should only track if objects are also visible by raycast
  var keys = tracked_bodies.keys()
  for character in keys:
    var new_value = _visible_bodies.get(character, 0.0) + delta
    _visible_bodies[character] = new_value

    if new_value >= threshold:
      _log.info("Spotted an enemy body " + character.name)
      object_seen.emit(character)
  keys = _visible_bodies.keys()
  for k in keys:
    if not tracked_bodies.has(k):
      _visible_bodies.erase(k)
