class_name TurnManager extends Node

signal queue_updated
signal encounter_started
signal encounter_ended

@export var encounter_radius := 12.0

var actors: Array[TurnAgent] = []
var initiatives = []
var current_index = 0
var waiting := true
var player_controller: PlayerController = null
var region: NavigationRegion3D = null


func _process(_delta: float) -> void:
  if not waiting:
    waiting = true
    trigger_current_actor()


func add_actor(actor: TurnAgent):
  var joined = actor.join_encounter(self)
  if not joined:
    return

  var new_initiative = actor.calculate_initiative(0)
  var found_place = false
  for i in range(len(initiatives)):
    if new_initiative > initiatives[i]:
      initiatives.insert(i, new_initiative)
      actors.insert(i, actor)
      found_place = true
      break
  if not found_place:
    initiatives.push_back(new_initiative)
    actors.push_back(actor)
  queue_updated.emit()


func remove_actor(actor: TurnAgent, check_end := true):
  for i in range(len(actors)):
    if actor == actors[i]:
      initiatives.remove_at(i)
      actors[i].leave_encounter()
      actors.remove_at(i)
      if current_index > i or current_index == len(actors):
        current_index -= 1
      break

  queue_updated.emit()
  if check_end:
    _check_end_conditions()


func _check_end_conditions():
  var faction_dict: Dictionary[Globals.Faction, bool] = {}
  for a in actors:
    faction_dict.set(a.owner.faction, true)
  if faction_dict.keys().size() <= 1:
    print("[TURN_MANAGER]: Encounter ended.")
    end_encounter()


func _gather_candidates(initiator: TurnAgent, radius: float) -> Array[TurnAgent]:
  var candidates: Array[TurnAgent] = [initiator]
  var origin := _agent_position(initiator)
  var radius_sq := radius * radius
  for entity in get_tree().get_nodes_in_group("turn_taker"):
    if not entity is TurnAgent or entity == initiator:
      continue
    if origin.distance_squared_to(_agent_position(entity)) <= radius_sq:
      candidates.push_back(entity)
  return candidates


func _agent_position(agent: TurnAgent) -> Vector3:
  if agent.owner is Node3D:
    return (agent.owner as Node3D).global_position
  return agent.global_position


func _collect_navigation_obstacles(excluded_actor: TurnAgent = null) -> Array[NavigationObstacle3D]:
  var obstacles: Array[NavigationObstacle3D] = []
  for actor in actors:
    if actor == excluded_actor:
      continue
    var obstacle := actor.get_navigation_obstacle()
    if obstacle:
      obstacles.append(obstacle)
  return obstacles


# In the future we might have multiple encounters at once on one map
func start_encounter(initiator: TurnAgent, rebake := true):
  if len(actors):
    printerr("Could not start an encounter as one is already started")
    return
  if not initiator or not is_instance_valid(initiator):
    printerr("start_encounter called without a valid initiator")
    return

  for candidate in _gather_candidates(initiator, encounter_radius):
    add_actor(candidate)
  waiting = true

  if rebake:
    var current_actor: TurnAgent = null
    if len(actors):
      current_actor = actors[0]
    var obstacles := _collect_navigation_obstacles(current_actor)
    await NavigationManager.rebake_with_obstacles(obstacles)

  queue_updated.emit()
  encounter_started.emit()
  trigger_current_actor()


func end_encounter(rebake := true):
  for actor in actors:
    remove_actor(actor, false)
  if rebake:
    await NavigationManager.rebake_with_obstacles([])
  queue_updated.emit()
  encounter_ended.emit()


func trigger_current_actor():
  print("Triggered action from ", actors[current_index].owner.name)
  var current_actor = actors[current_index]
  current_actor.act()


func on_actor_finished_turn():
  # For now wait indefinitely if encounter ends
  if len(actors) == 1:
    return

  # Rebake navigation region
  current_index = (current_index + 1) % len(actors)

  # Rebake navigation region
  var current_actor := actors[current_index]
  var obstacles := _collect_navigation_obstacles(current_actor)
  await NavigationManager.rebake_with_obstacles(obstacles)

  waiting = false
  queue_updated.emit()


func end_turn_button_pressed():
  if not player_controller or not player_controller.current_character:
    return
  if not len(actors) or current_index < 0 or current_index >= len(actors):
    return
  if not player_controller.current_character.turn_agent:
    return
  if player_controller.current_character.turn_agent == actors[current_index]:
    actors[current_index].end_turn()


#region save utils
func _enter_tree():
  SaveManager.turn_manager = self


func get_save_data():
  var data = {"current_index": current_index}
  var actor_guids = []
  if len(actors):
    data.set("initiatives", initiatives)
    for a in actors:
      actor_guids.push_back(a.owner.guid)
    data.set("actors", actor_guids)
  return data


func load_save_data(data: Dictionary):
  # First unload the previous encounter
  for actor in actors:
    remove_actor(actor)
  current_index = data.get("current_index", current_index)
  var inits = data.get("initiatives", [])
  var actor_guids = data.get("actors", [])
  initiatives = []
  actors = []
  waiting = true
  for i in len(actor_guids):
    initiatives.push_back(inits[i])
    if EntityRegistry.has(actor_guids[i]):
      var turn_agent = EntityRegistry.get_node_by_guid(actor_guids[i]).turn_agent
      actors.push_back(turn_agent)
      turn_agent.join_encounter(self)
#endregion
