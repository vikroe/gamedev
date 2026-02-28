extends GutTest

const AwaiterScript = preload("res://game/shared/awaiter.gd")


class TestEmitter:
  extends RefCounted

  signal fired
  signal fired_with_int(value: int)
  signal fired_with_many(a: int, b: String, c: Vector3)


var _done_count := 0
var _done_payload: Dictionary = {}


func before_each() -> void:
  _done_count = 0
  _done_payload = {}


func _on_done(args: Dictionary) -> void:
  _done_count += 1
  _done_payload = args


func test_emits_threshold_when_signal_threshold_is_reached() -> void:
  var emitter := TestEmitter.new()
  var awaiter := AwaiterScript.new([emitter.fired, emitter.fired_with_int], 2, 1.0)
  awaiter.done.connect(_on_done)

  emitter.fired.emit()
  assert_eq(_done_count, 0, "Should wait until threshold is reached.")

  emitter.fired_with_int.emit(7)
  assert_eq(_done_count, 1)
  assert_eq(_done_payload.get("type"), "THRESHOLD")


func test_handles_signals_with_payload_arguments() -> void:
  var emitter := TestEmitter.new()
  var awaiter := AwaiterScript.new([emitter.fired_with_many], 1, 1.0)
  awaiter.done.connect(_on_done, ConnectFlags.CONNECT_ONE_SHOT)

  emitter.fired_with_many.emit(1, "x", Vector3(1, 2, 3))
  assert_eq(_done_payload.get("type"), "THRESHOLD")


func test_emits_timeout_when_threshold_is_not_met() -> void:
  var emitter := TestEmitter.new()
  var awaiter := AwaiterScript.new([emitter.fired], 1, 0.05)
  awaiter.done.connect(_on_done, ConnectFlags.CONNECT_ONE_SHOT)

  var emitted: bool = await wait_for_signal(awaiter.done, 0.5)
  assert_true(emitted)
  assert_eq(_done_payload.get("type"), "TIMEOUT")


func test_emits_done_only_once_after_timeout() -> void:
  var emitter := TestEmitter.new()
  var awaiter := AwaiterScript.new([emitter.fired], 1, 0.05)
  awaiter.done.connect(_on_done)

  var emitted: bool = await wait_for_signal(awaiter.done, 0.5)
  assert_true(emitted)

  emitter.fired.emit()
  await wait_process_frames(1)
  assert_eq(_done_count, 1)


func test_threshold_zero_is_treated_as_one() -> void:
  var emitter := TestEmitter.new()
  var awaiter := AwaiterScript.new([emitter.fired], 0, 1.0)
  awaiter.done.connect(_on_done, ConnectFlags.CONNECT_ONE_SHOT)

  emitter.fired.emit()
  assert_eq(_done_payload.get("type"), "THRESHOLD")
