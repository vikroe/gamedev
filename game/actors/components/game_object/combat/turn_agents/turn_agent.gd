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
    if _context.navigator.character_moved.is_connected(_parent_moved):
      _context.navigator.character_moved.disconnect(_parent_moved)
    _context.navigator.unregister_interrupt(max_distance_reached)

  assert(context)
  assert(context.navigator)
  _context = context

  _context.navigator.character_moved.connect(_parent_moved)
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


func _parent_moved(from: Vector3, to: Vector3):
  if not encounter:
    return

  current_distance += Math.horizontal(to - from).length()


func calculate_initiative(offset: int):
  return randf_range(1, 21) + base_initiative + offset


func join_encounter(turn_manager: TurnManager):
  current_distance = 0

  encounter = turn_manager
  action_finished.connect(encounter.current_actor_did_action)
  if _context.obstacle:
    _context.obstacle.affect_navigation_mesh = true


func leave_encounter():
  acting = 0

  if action_finished.is_connected(encounter.current_actor_did_action):
    action_finished.disconnect(encounter.current_actor_did_action)

  encounter = null
  if _context and _context.obstacle:
    _context.obstacle.affect_navigation_mesh = false
  if _context and _context.behavior:
    _context.behavior.start_idle()


func end_turn():
  acting = false
  action_finished.emit()
  current_distance = 0


func deinitialize():
  if encounter:
    encounter.remove_actor(self)


#region save_utils
func get_save_data():
  return {"acting": acting, "current_distance": current_distance}


func load_save_data(data: Dictionary):
  acting = data.get("acting", acting)
  current_distance = data.get("current_distance", current_distance)
#endregion
