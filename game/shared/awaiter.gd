class_name Awaiter extends RefCounted

signal done(args: Dictionary)

var _threshold: int
var _counter: int
var _finished := false
var _filters: Dictionary = {}
var _persistent_connections: Array = []
var _log := GameLogger.new("Awaiter")


func _init(
  signals: Array[Signal], threshold: int = 1, timeout: float = 0.0, filters: Dictionary = {}
) -> void:
  _threshold = max(1, threshold)
  _counter = 0
  _filters = filters

  for sig in signals:
    var sig_name := sig.get_name()
    var bound_callable := _on_signal.bind(sig_name)

    if _filters.has(sig_name):
      sig.connect(bound_callable)
      _persistent_connections.append({"signal": sig, "callable": bound_callable})
    else:
      sig.connect(bound_callable, ConnectFlags.CONNECT_ONE_SHOT)

  if timeout > 0:
    var timer = Signals.get_timer(timeout)
    if timer != null:
      timer.timeout.connect(_on_timeout, ConnectFlags.CONNECT_ONE_SHOT)


func _on_signal(...args):
  if _finished:
    return

  var signal_name := str(args[-1]) if args.size() > 0 else "<unknown>"

  if _filters.has(signal_name):
    var signal_args = args.slice(0, -1)
    if not _match_filter(_filters[signal_name], signal_args):
      return

  _counter += 1
  _log.info("Signal %s fired." % signal_name)

  if _counter >= _threshold:
    _log.info("Signal threshold reached.")
    _finish("THRESHOLD")


func _match_filter(filter: Variant, signal_args: Array) -> bool:
  if filter == null:
    return true

  if filter is Callable:
    return filter.callv(signal_args)

  if filter is Dictionary:
    for arg in signal_args:
      if arg is Dictionary:
        for key in filter:
          if not arg.has(key) or arg[key] != filter[key]:
            return false
        return true
    return false

  if signal_args.size() > 0:
    return signal_args[0] == filter
  return false


func _on_timeout():
  if _finished:
    return

  if _counter >= _threshold:
    return

  _log.info("Timeout.")
  _finish("TIMEOUT")


func _finish(result_type: String) -> void:
  _finished = true
  _counter = _threshold
  _disconnect_persistent()
  done.emit({"type": result_type})


func _disconnect_persistent() -> void:
  for entry in _persistent_connections:
    var sig: Signal = entry["signal"]
    var callable: Callable = entry["callable"]
    Signals.safe_disconnect(sig, callable)
  _persistent_connections.clear()


func cancel() -> void:
  if _finished:
    return
  _finish("CANCELLED")
