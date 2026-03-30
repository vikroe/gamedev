class_name RayCastHit extends RefCounted

var position: Vector3
var collider: Node3D


func _init(ray_cast: Array = [Vector3.INF, null]) -> void:
  position = ray_cast[0]
  collider = ray_cast[1]


func update(ray_cast: Array = [Vector3.INF, null]) -> void:
  collider = ray_cast[1]
  position = ray_cast[0]
  if collider is GameObject:
    position = collider.origin
  elif collider is Bin or collider is Item:
    position = collider.global_position
