extends Area3D

@onready var _vision_cone: CollisionShape3D = $VisionCone
@export var distance: float = 10.0
@export var angle: float = 30.0
@export var points: int = 6

func _ready() -> void:
  var shape: ConvexPolygonShape3D = _vision_cone.shape
  _generate_cone(shape)


func _generate_cone(shape: ConvexPolygonShape3D) -> void:
  shape.points.push_back(Vector3.ZERO)

  var first_point = Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(angle))
  