class_name ProjectileData extends Resource

@export var scene: PackedScene = null
@export var speed: float = 30.0
@export var life_time: float = 180.0
@export var arc_height_ratio: float = 0.15


func instantiate(curve: Curve3D, callback: Callable) -> Node:
  if not scene:
    return
  var projectile := scene.instantiate()
  projectile.curve = curve
  projectile.speed = speed
  projectile.life_time = life_time
  projectile.hit.connect(callback)

  return projectile
