class_name Awaiter extends RefCounted

signal done(args: Dictionary)

var _threshold: int
var _counter: int
var _finished := false


func _init(signals: Array[Signal], threshold: int = 1, timeout: float = 0.0) -> void:
  _threshold = max(1, threshold)
  _counter = 0

  for sig in signals:
    sig.connect(_on_signal.bind(sig.get_name()), ConnectFlags.CONNECT_ONE_SHOT)

  if timeout > 0:
    var timer = Signals.get_timer(timeout)
    if timer != null:
      timer.timeout.connect(_on_timeout, ConnectFlags.CONNECT_ONE_SHOT)


func _on_signal(...args):
  if _finished:
    return

  var signal_name := str(args[-1]) if args.size() > 0 else "<unknown>"
  _counter += 1
  print("[AWAITER]: Signal {0} fired.".format([signal_name]))

  if _counter >= _threshold:
    print("[AWAITER]: Signal threshold reached.")
    _finish("THRESHOLD")


func _on_timeout():
  if _finished:
    return

  if _counter >= _threshold:
    return

  print("[AWAITER]: Timeout.")
  _finish("TIMEOUT")


func _finish(result_type: String) -> void:
  _finished = true
  _counter = _threshold
  done.emit({"type": result_type})


func cancel() -> void:
  if _finished:
    return
  _finish("CANCELLED")
