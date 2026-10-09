class_name MouseHandler extends Node3D

@export var camera: Camera3D

var last_collider: Node3D
var last_position: Vector3

var _ray_query := PhysicsRayQueryParameters3D.new()
var _hovered_object: Node3D


func _physics_process(_delta: float) -> void:
  request_ray_hit()
  update_outline(last_collider)


func update_outline(ray_collider: Node3D) -> void:
  var object = ray_collider
  if not object is GameObject and not object is Item and not object is Bin:
    object = null
  if _hovered_object != object:
    WorldEvents.new_hover.emit(object)
    _hovered_object = object


func request_ray_hit() -> bool:
  var mouse_position = camera.get_viewport().get_mouse_position()
  var from = camera.project_ray_origin(mouse_position)
  var to = from + camera.project_ray_normal(mouse_position) * 1000

  _ray_query.from = from
  _ray_query.to = to
  var result := get_world_3d().direct_space_state.intersect_ray(_ray_query)
  if result and result.has("position"):
    last_collider = result.collider
    last_position = result.position
    return true
  else:
    last_collider = null
    last_position = Vector3.INF
    return false
