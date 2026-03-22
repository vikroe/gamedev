extends Node

var _log := GameLogger.new("Signals")


func was_interrupted(signal_result: Dictionary) -> bool:
  return signal_result.get("interrupted", false)


func log_emission(args: Dictionary, caller: Node, signal_name: String):
  _log.info("Signal: %s, Caller: %s, args: %s" % [signal_name, caller.name, str(args)])


func get_timer(timeout: float) -> SceneTreeTimer:
  if timeout <= 0:
    return null
  return get_tree().create_timer(timeout)


func safe_disconnect(signal_ref: Signal, callable: Callable) -> void:
  if signal_ref.is_connected(callable):
    signal_ref.disconnect(callable)


func safe_connect(signal_ref: Signal, callable: Callable, flags: int = 0) -> void:
  if signal_ref.is_connected(callable):
    return
  signal_ref.connect(callable, flags)
