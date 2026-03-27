class_name Projectile extends StaticBody3D

signal hit

@export var smoothing := 10.0

var speed: float
var life_time: float
var curve: Curve3D
var progress := 0.0


func _physics_process(delta: float) -> void:
  if not curve:
    return
  progress += delta * speed
  var target_xform := curve.sample_baked_with_rotation(progress)
  global_transform.origin = target_xform.origin
  global_transform.basis = global_transform.basis.slerp(
    target_xform.basis, clampf(smoothing * delta, 0.0, 1.0)
  )
  if progress >= curve.get_baked_length():
    hit.emit()
    queue_free()
