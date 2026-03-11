extends Camera3D

var main_camera: Camera3D


func _process(_d: float) -> void:
  if not main_camera:
    return

  fov = main_camera.fov
  global_transform = main_camera.global_transform
  near = main_camera.near
  far = main_camera.far
