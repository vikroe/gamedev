extends Node


func was_interrupted(signal_result: Dictionary) -> bool:
  return signal_result.get("interrupted", false)


func log_emission(args: Dictionary, caller: Node, signal_name: String):
  print("[SIGNAL]: ", signal_name, ", Caller: ", caller.name, ", args: ", args)


func get_timer(timeout: float) -> SceneTreeTimer:
  if timeout <= 0:
    return null
  return get_tree().create_timer(timeout)
