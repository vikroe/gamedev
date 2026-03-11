class_name TurnAgent
extends Node3D

signal turn_started
signal action_finished
signal distance_travelled(new_distance)
signal max_distance_reached

@export var base_initiative := 0
@export var max_distance := 10.0

var current_distance := 0.0:
  set = _set_current_distance
var acting := false
var encounter: TurnManager
var _context: GameObjectContext


func _ready():
  add_to_group("turn_taker")


func setup(context: GameObjectContext):
  if _context and _context.navigator:
    Signals.safe_disconnect(_context.navigator.character_moved, _parent_moved)
    _context.navigator.unregister_interrupt(max_distance_reached)

  assert(context)
  assert(context.navigator)
  _context = context

  Signals.safe_connect(_context.navigator.character_moved, _parent_moved)
  _context.navigator.register_interrupt(max_distance_reached)


func _set_current_distance(new_distance):
  distance_travelled.emit(new_distance)
  current_distance = new_distance
  if current_distance >= max_distance - 0.01:
    max_distance_reached.emit()


func act():
  acting = true

  turn_started.emit()
  print("{0} is currently acting".format([owner.name]))


func get_distance() -> float:
  if encounter:
    return max_distance - current_distance
  else:
    return INF


func get_navigation_obstacle() -> NavigationObstacle3D:
  if not _context:
    return null
  if not _context.obstacle:
    return null
  if not is_instance_valid(_context.obstacle):
    return null
  return _context.obstacle


func _parent_moved(from: Vector3, to: Vector3):
  if not encounter:
    return

  current_distance += Math.horizontal(to - from).length()


func calculate_initiative(offset: int):
  return randf_range(1, 21) + base_initiative + offset


func join_encounter(turn_manager: TurnManager):
  current_distance = 0

  encounter = turn_manager
  Signals.safe_connect(action_finished, encounter.current_actor_did_action)
  if _context.obstacle:
    _context.obstacle.affect_navigation_mesh = true
  if is_instance_valid(_context.navigator):
    _context.navigator.interrupt()


func leave_encounter():
  acting = 0
  current_distance = 0

  if encounter:
    Signals.safe_disconnect(action_finished, encounter.current_actor_did_action)

  encounter = null
  if _context and _context.obstacle:
    _context.obstacle.affect_navigation_mesh = false
  if _can_start_idle_behavior():
    _context.behavior.start_idle()


func end_turn():
  acting = false
  action_finished.emit()
  current_distance = 0


func deinitialize():
  if encounter:
    encounter.remove_actor(self)


func _can_start_idle_behavior() -> bool:
  if not _context or not _context.behavior:
    return false
  if not _context.host or not is_instance_valid(_context.host):
    return false
  if _context.host.is_queued_for_deletion():
    return false
  return _context.host.is_inside_tree()


#region save_utils
func get_save_data():
  return {"acting": acting, "current_distance": current_distance}


func load_save_data(data: Dictionary):
  acting = data.get("acting", acting)
  current_distance = data.get("current_distance", current_distance)
#endregion
