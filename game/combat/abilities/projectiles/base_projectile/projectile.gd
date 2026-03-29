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
  global_transform = curve.sample_baked_with_rotation(progress)
  if progress >= curve.get_baked_length():
    hit.emit()
    queue_free()
