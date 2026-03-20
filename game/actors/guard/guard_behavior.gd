class_name GuardBehavior extends Behavior

@export var idle_step_time: float = 0.2

var _vision_area: VisionArea
var _waypoints: Node3D
var _current_target: int = 0
var _idle_awaiter: Awaiter = null


func setup_guard(vision_area: VisionArea, waypoints: Node3D):
  _vision_area = vision_area
  _waypoints = waypoints


func stop_idle():
  _idle_loop = false

  if _vision_area:
    _vision_area.end_tracking()
    Signals.safe_disconnect(_vision_area.object_seen, _initiate_combat)

  if _context and _context.navigator and _vision_area:
    _context.navigator.unregister_interrupt(_vision_area.object_seen)

  if _idle_awaiter:
    _idle_awaiter.cancel()
    _idle_awaiter = null


func _idle_step(first := true):
  if not _context or not _context.navigator or not _vision_area or not _waypoints:
    _idle_loop = false
    return
  var points := _waypoints.get_children()

  if points.is_empty():
    _idle_loop = false
    return

  if not first:
    _current_target += 1
    if _current_target >= len(points):
      _current_target = 0
  var current_point := points[_current_target]

  _context.navigator.move_to_point(current_point.global_position)

  _idle_awaiter = Awaiter.new([_context.navigator.target_reached])  #, _vision_area.object_seen])
  await _idle_awaiter.done


# Run the idle behavior in an interruptible loop in process
func idle_behavior():
  if not _context or not _context.navigator or not _vision_area:
    return

  _vision_area.start_tracking()

  # _context.navigator.register_interrupt(_vision_area.object_seen)
  # Signals.safe_connect(_vision_area.object_seen, _initiate_combat)

  var first_step := true
  while _idle_loop:
    await _idle_step(first_step)
    first_step = false

  stop_idle()


func _initiate_combat(target: GameObject):
  stop_idle()

  if not _context or not _context.turn_agent:
    return
  if target and target.turn_agent and target.turn_agent.encounter:
    _context.turn_agent.join_encounter(target.turn_agent.encounter)
  else:
    combat_initiated.emit()


func _on_health_change(_current_health: int, change: int) -> void:
  if _idle_loop and change < 0:
    _initiate_combat(null)


func _exit_tree():
  stop_idle()


#region COMBAT
func _find_combat_ability(ability: AbilityEntry):
  if ability.action.role == Globals.AbilityRole.WEAPON_ATTACK:
    if (
      _context.turn_agent
      and not _context.turn_agent.can_spend_action_points(ability.action.action_point_cost)
    ):
      return false
    return true
  return false


# What happens here is:
# 1. We get abilities
# 2. We get possible targets
# 3. We evaluate feasibility and utility of each combination of action / target
# 4. Some actions could just be escape so we need that utility as well


func get_combat_action() -> Dictionary[String, Variant]:
  if not _context or not _context.ability_caster:
    return {}
  var targets = _get_enemies()
  if not len(targets):
    return {}

  # At this point we should get score and feasibility of action
  # Do the feasible action with highest score, or move towards best target
  # Something like get_best_action_target(targets, actions) -> {pos, action, target}
  var target = targets[0]
  print("Guard selected target: ", target)

  var attacks := _context.ability_caster.find_abilities(_find_combat_ability)
  if not len(attacks):
    return {}
  var attack := attacks[0]

  # At this point we should get score and feasibility of action
  # Do the feasible action with highest score, or move towards best target
  # Something like get_best_action_target(targets, actions) -> {pos, action, target}

  var pos = await _context.ability_caster.find_casting_position(
    attack.id, target, func(_p, d, max_d): return max_d - d
  )

  return {"action": attack, "target": target, "position": pos}


func combat_behavior():
  if (
    not _context or not _context.turn_agent or not _context.navigator or not _context.ability_caster
  ):
    return

  while true:
    var combat_action = await get_combat_action()
    if combat_action.is_empty():
      print("[GUARD]: No suitable combat action was found.")
      break

    # TODO: Check stuck condition
    var pos := combat_action.get("position", Vector3.INF) as Vector3
    var ability := combat_action.get("action") as AbilityEntry
    var target := combat_action.get("target") as GameObject

    if pos == Vector3.INF:
      if not _context.navigation_agent:
        print("[GUARD]: Can't act due to missing turn_agent.")
        break
      var position = _context.host.position
      var min_distance = target.navigation_agent.radius + _context.navigation_agent.radius
      var neighbors = await NavigationManager.find_neighbors(
        _context.host.position, target.global_position, min_distance
      )
      if neighbors.is_empty():
        # TODO: Act if can't find target
        print("[GUARD]: Did not find a suitable position.")
        break

      # TODO: Check stuck condition
      var target_point = NavigationManager.get_closest_point(position, neighbors)
      _context.navigator.move_to_point(target_point, _context.turn_agent.max_distance, false)

    # TODO: Check stuck condition
    else:
      _context.navigator.move_to_point(pos, _context.turn_agent.max_distance, false)

    # TODO: Check stuck condition
    var result = await _context.navigator.target_reached
    if Signals.was_interrupted(result):
      print("[GUARD]: Combat action was interrupted by navigator. Ending turn.")
      break
    if _context.ability_caster.can_cast(ability.id, target, target.origin):
      await _context.ability_caster.cast_ability(ability.id, target, target.origin)
  _context.turn_agent.end_turn()
#endregion
