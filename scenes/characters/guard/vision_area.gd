extends Area3D

@onready var _vision_cone: CollisionShape3D = $VisionCone
@export var distance: float = 10.0
@export var angle: float = 30.0
@export var num_points: int = 6

var _visible_bodies: Dictionary[Node3D, float] = {}

func _ready() -> void:
  _generate_cone()


func _generate_cone() -> void:
  var shape = ConvexPolygonShape3D.new()
  var _points = PackedVector3Array()
  _points.push_back(Vector3.ZERO)

  var point = Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(angle))
  point *= distance
  for p in num_points:
    if p != 0:
      point = point.rotated(Vector3.FORWARD, 2*PI/float(num_points))
    _points.push_back(point)
  shape.points = _points

  _vision_cone.shape = shape


func _check_visibility(delta: float):
  var detected_bodies = get_overlapping_bodies()
  var detected_characters = detected_bodies.filter(
    func (body): 
      return true if body is GameObject else false
  )

  var tracked_characters = _visible_bodies.keys()
  for character in tracked_characters:
    

  for character in detected_characters:
    if _visible_bodies.has(character):
      _visible_bodies[character] += delta
    else:
      _visible_bodies.set(character, 0.0)

