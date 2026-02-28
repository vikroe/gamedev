class_name TurnAgent
extends Node3D

signal turn_started
signal action_finished
signal distance_travelled(new_distance)
signal max_distance_reached

@export var base_initiative := 0
@export var max_distance := 10.0
@export var obstacle: NavigationObstacle3D = null

var current_distance := 0.0:
  set = _set_current_distance
var encounter: TurnManager
var behavior: Behavior
var acting := false


func _ready():
  add_to_group("turn_taker")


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
  if obstacle:
    obstacle.affect_navigation_mesh = true


func leave_encounter():
  acting = 0

  if action_finished.is_connected(encounter.current_actor_did_action):
    action_finished.disconnect(encounter.current_actor_did_action)
  if obstacle:
    obstacle.affect_navigation_mesh = false
  encounter = null
  if behavior and is_instance_valid(behavior):
    behavior.start_idle()


func end_turn():
  acting = false
  action_finished.emit()
  current_distance = 0


func deinitialize():
  if encounter:
    encounter.remove_actor(self)


func get_save_data():
  return {"acting": acting, "current_distance": current_distance}


func load_save_data(data: Dictionary):
  acting = data.get("acting", acting)
  current_distance = data.get("current_distance", current_distance)
