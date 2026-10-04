class_name Signals extends Object


static func was_interrupted(signal_result: Dictionary) -> bool:
  return signal_result.get("interrupted", false)


static func log_emission(args: Dictionary, caller: Node, signal_name: String):
  print("[SIGNAL]: ", signal_name, ", Caller: ", caller.name, ", args: ", args)


static func safe_disconnect(signal_ref: Signal, callable: Callable) -> void:
  if signal_ref.is_connected(callable):
    signal_ref.disconnect(callable)


static func safe_connect(signal_ref: Signal, callable: Callable, flags: int = 0) -> void:
  if signal_ref.is_connected(callable):
    return
  signal_ref.connect(callable, flags)
