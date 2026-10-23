class_name TurnAgent
extends Node3D

signal encounter_joined
signal encounter_left
signal turn_started
signal turn_finished
signal distance_travelled(new_distance: float)
signal action_point_update(new_ap: int)
signal max_distance_reached

var base_initiative := 0
var max_distance := 6.0
var max_action_points := 2

var current_distance:
  set = _set_current_distance
var current_action_points:
  set = _set_current_action_points
var acting := false
var encounter: TurnManager
var _context: GameObjectContext


func _ready():
  current_distance = 0.0
  current_action_points = max_action_points
  add_to_group("turn_taker")


func setup(context: GameObjectContext, data: GameObjectData):
  if _context and _context.navigator:
    Signals.safe_disconnect(_context.navigator.character_moved, _parent_moved)
    _context.navigator.unregister_interrupt(max_distance_reached)

  if _context and _context.ability_caster:
    Signals.safe_disconnect(_context.ability_caster.ability_cast, _spend_action_points)

  assert(context)
  assert(context.navigator)
  assert(context.ability_caster)
  _context = context

  Signals.safe_connect(_context.navigator.character_moved, _parent_moved)
  _context.navigator.register_interrupt(max_distance_reached)
  Signals.safe_connect(_context.ability_caster.ability_cast, _spend_action_points)

  # Setting data from resource
  if data:
    base_initiative = data.base_initiative
    max_distance = data.max_distance
    max_action_points = data.max_action_points


func _set_current_distance(new_distance: float):
  distance_travelled.emit(new_distance)
  current_distance = new_distance
  if current_distance >= max_distance - 0.01:
    max_distance_reached.emit()


func _set_current_action_points(new_ap: int):
  action_point_update.emit(new_ap)
  current_action_points = new_ap


func act():
  acting = true
  current_distance = 0
  current_action_points = max_action_points

  turn_started.emit()
  print("{0} is currently acting".format([owner.name]))


func get_max_distance() -> float:
  if encounter:
    return max_distance
  return INF


func get_distance() -> float:
  if encounter:
    return max_distance - current_distance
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


func can_spend_action_points(ap: int) -> bool:
  if current_action_points - ap < 0:
    return false
  return true


func _spend_action_points(entry: AbilityEntry) -> void:
  var ap = entry.action.action_point_cost
  if encounter and can_spend_action_points(ap):
    current_action_points -= ap


func calculate_initiative(offset: int):
  return randf_range(1, 21) + base_initiative + offset


func join_encounter(turn_manager: TurnManager):
  if Game.relationship_with(_context.faction) == Globals.FactionRelationship.NEUTRAL:
    return false

  current_distance = 0
  current_action_points = max_action_points

  encounter = turn_manager
  Signals.safe_connect(turn_finished, encounter.on_actor_finished_turn)
  if _context.obstacle:
    _context.obstacle.affect_navigation_mesh = true
  if is_instance_valid(_context.navigator):
    _context.navigator.interrupt()
  
  encounter_joined.emit()
  return true


func leave_encounter():
  acting = 0
  current_distance = 0
  current_action_points = max_action_points

  if encounter:
    Signals.safe_disconnect(turn_finished, encounter.on_actor_finished_turn)

  encounter = null
  if _context and _context.obstacle:
    _context.obstacle.affect_navigation_mesh = false
  if _can_start_idle_behavior():
    _context.behavior.start_idle()
  
  encounter_left.emit()


func end_turn():
  acting = false
  turn_finished.emit()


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
  return {
    "acting": acting,
    "current_distance": current_distance,
    "current_action_points": current_action_points
  }


func load_save_data(data: Dictionary):
  acting = data.get("acting", acting)
  current_distance = data.get("current_distance", current_distance)
  current_action_points = data.get("current_action_points", current_action_points)
#endregion
