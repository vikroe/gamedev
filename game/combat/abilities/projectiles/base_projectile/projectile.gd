class_name Projectile extends StaticBody3D

signal hit

var speed: float
var life_time: float
var curve: Curve3D
var progress := 0.0


func _enter_tree() -> void:
  # Snap to curve start before children's _ready, so the trail captures the correct origin instead of the character's base.
  if curve:
    global_transform = curve.sample_baked_with_rotation(0)


func _physics_process(delta: float) -> void:
  if not curve:
    return
  progress += delta * speed
  global_transform = curve.sample_baked_with_rotation(progress)
  if progress >= curve.get_baked_length():
    hit.emit()
    queue_free()
