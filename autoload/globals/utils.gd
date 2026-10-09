extends Node


func get_timer(timeout: float) -> SceneTreeTimer:
  if timeout <= 0:
    return null
  return get_tree().create_timer(timeout)


func node_exists(target: Variant) -> bool:
  return target and is_instance_valid(target)
