extends GutTest

const PlayerControllerScript = preload("res://game/world/player_controller/player.gd")
const GameObjectScript = preload("res://game/actors/scripts/game_object.gd")
const BinScript = preload("res://game/actors/scripts/bin.gd")


class TestPlayer:
  extends PlayerControllerScript

  func _physics_process(_delta: float) -> void:
    pass

  func reset_guides() -> void:
    pass


var _player: TestPlayer
var _character: GameObject
var _bin_a: Bin
var _bin_b: Bin


func before_each() -> void:
  _player = TestPlayer.new()
  _stub_player_children(_player)
  add_child(_player)

  _character = GameObjectScript.new()
  add_child(_character)

  _bin_a = BinScript.new()
  add_child(_bin_a)

  _bin_b = BinScript.new()
  add_child(_bin_b)

  _player.set_selected_character(_character)


func after_each() -> void:
  if is_instance_valid(_player):
    _player.free()
  if is_instance_valid(_character):
    _character.free()
  if is_instance_valid(_bin_a):
    _bin_a.free()
  if is_instance_valid(_bin_b):
    _bin_b.free()


func _stub_player_children(player: Node) -> void:
  var camera_controller := Node3D.new()
  camera_controller.name = "CameraController"
  var path := Node3D.new()
  path.name = "Path3D"
  var path_follow := Node3D.new()
  path_follow.name = "PathFollow3D"
  var camera := Camera3D.new()
  camera.name = "Camera3D"
  path_follow.add_child(camera)
  path.add_child(path_follow)
  camera_controller.add_child(path)
  player.add_child(camera_controller)

  var action_curve := CurveRenderer.new()
  action_curve.name = "ActionCurve"
  player.add_child(action_curve)


func _make_interaction(type: int, collider: Node3D = null) -> InteractionResult:
  var interaction := InteractionResult.new()
  interaction.type = type
  interaction.collider = collider
  interaction.max_distance = 0.0
  return interaction


func test_bin_open_sets_open_bin() -> void:
  _player._trigger_interaction(_make_interaction(InteractionResult.Type.BIN_OPEN, _bin_a))

  assert_true(_bin_a.opened)
  assert_eq(_player._open_bin, _bin_a)


func test_non_bin_interaction_closes_open_bin() -> void:
  _player._trigger_interaction(_make_interaction(InteractionResult.Type.BIN_OPEN, _bin_a))
  assert_true(_bin_a.opened)

  _player._trigger_interaction(_make_interaction(InteractionResult.Type.SPEAK, _bin_a))

  assert_false(_bin_a.opened)
  assert_null(_player._open_bin)


func test_different_bin_closes_first_then_opens_new() -> void:
  _player._trigger_interaction(_make_interaction(InteractionResult.Type.BIN_OPEN, _bin_a))
  assert_eq(_player._open_bin, _bin_a)

  _player._trigger_interaction(_make_interaction(InteractionResult.Type.BIN_OPEN, _bin_b))

  assert_false(_bin_a.opened)
  assert_true(_bin_b.opened)
  assert_eq(_player._open_bin, _bin_b)


func test_same_bin_toggles_closed() -> void:
  _player._trigger_interaction(_make_interaction(InteractionResult.Type.BIN_OPEN, _bin_a))
  assert_true(_bin_a.opened)

  _player._trigger_interaction(_make_interaction(InteractionResult.Type.BIN_OPEN, _bin_a))
  assert_false(_bin_a.opened)

  _player._trigger_interaction(_make_interaction(InteractionResult.Type.SPEAK, null))
  assert_null(_player._open_bin)


func test_external_close_self_heals() -> void:
  _player._trigger_interaction(_make_interaction(InteractionResult.Type.BIN_OPEN, _bin_a))
  assert_true(_bin_a.opened)

  _bin_a.close()
  assert_false(_bin_a.opened)

  _player._trigger_interaction(_make_interaction(InteractionResult.Type.SPEAK, null))
  assert_null(_player._open_bin)
