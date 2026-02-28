class_name GuardBehavior extends Behavior

@export var idle_step_time: float = 0.2

var vision_area: VisionArea
var waypoints: Node3D
var _current_target: int = 0
var _running = false
var _idle_awaiter: Awaiter = null


func start_idle():
  if _running:
    return
  _running = true
  _start_idle_async()


func stop_idle():
  _running = false

  if vision_area:
    vision_area.end_tracking()
    if vision_area.object_seen.is_connected(_initiate_combat):
      vision_area.object_seen.disconnect(_initiate_combat)

  if navigator and vision_area:
    navigator.unregister_interrupt(vision_area.object_seen)

  if _idle_awaiter:
    _idle_awaiter.cancel()
    _idle_awaiter = null


func _start_idle_async():
  await NavigationManager.wait_for_map_sync()
  if not _running:
    return
  await idle_behavior()


func _idle_step(first := true):
  var points := waypoints.get_children()

  if points.is_empty():
    _running = false
    return

  if not first:
    _current_target += 1
    if _current_target >= len(points):
      _current_target = 0
  var current_point := points[_current_target]

  navigator.move_to_point(current_point.global_position)

  _idle_awaiter = Awaiter.new([navigator.target_reached, vision_area.object_seen])
  await _idle_awaiter.done


# Run the idle behavior in an interruptible loop in process
func idle_behavior():
  vision_area.start_tracking()

  navigator.register_interrupt(vision_area.object_seen)
  if not vision_area.object_seen.is_connected(_initiate_combat):
    vision_area.object_seen.connect(_initiate_combat)

  var first_step := true
  while _running:
    await _idle_step(first_step)
    first_step = false

  stop_idle()


func _initiate_combat(target: GameObject):
  stop_idle()

  if target.turn_agent and target.turn_agent.encounter:
    turn_agent.join_encounter(target.turn_agent.encounter)
  else:
    combat_initiated.emit()


func _exit_tree():
  stop_idle()


func _find_combat_ability(ability: AbilityEntry):
  if ability.action.role == Globals.AbilityRole.WEAPON_ATTACK:
    return true
  return false


# What happens here is:
# 1. We get abilities
# 2. We get possible targets
# 3. We evaluate feasibility and utility of each combination of action / target
# 4. Some actions could just be escape so we need that utility as well


func get_combat_action() -> Dictionary[String, Variant]:
  var targets = _get_enemies()
  if not len(targets):
    return {}

  # At this point we should get score and feasibility of action
  # Do the feasible action with highest score, or move towards best target
  # Something like get_best_action_target(targets, actions) -> {pos, action, target}
  var target = targets[0]
  print("Guard selected target: ", target)

  var attacks := ability_caster.find_abilities(_find_combat_ability)
  var attack := attacks[0]

  # At this point we should get score and feasibility of action
  # Do the feasible action with highest score, or move towards best target
  # Something like get_best_action_target(targets, actions) -> {pos, action, target}

  var pos = await ability_caster.find_casting_position(
    attack.id, target, func(_p, d, max_d): return max_d - d
  )

  return {"action": attack, "target": target, "position": pos}


func combat_behavior():
  var combat_action = await get_combat_action()
  if combat_action.is_empty():
    turn_agent.end_turn()
    return

  # TODO: Act if can't find target

  # TODO: Check stuck condition
  var pos := combat_action.get("position", Vector3.INF) as Vector3
  var ability := combat_action.get("action") as AbilityEntry
  var target := combat_action.get("target") as Character

  if pos == Vector3.INF:
    var position = owner.position
    var min_distance = target.navigation_agent.radius + navigation_agent.radius
    var neighbors = await NavigationManager.find_neighbors(
      owner.position, target.global_position, min_distance
    )
    if neighbors.is_empty():
      # TODO: Act if can't find target
      print("Did not find a suitable position")
      turn_agent.end_turn()
      return

    # TODO: Check stuck condition
    var target_point = NavigationManager.get_closest_point(position, neighbors)
    navigator.move_to_point(target_point, turn_agent.max_distance, false)

  # TODO: Check stuck condition
  else:
    navigator.move_to_point(pos, turn_agent.max_distance, false)

  # TODO: Check stuck condition
  var result = await navigator.target_reached
  if Signals.was_interrupted(result):
    turn_agent.end_turn()
    return
  if ability_caster.can_cast(ability.id, target, target.origin):
    await ability_caster.cast_ability(ability.id, target, target.origin)
  turn_agent.end_turn()
