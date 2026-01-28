class_name GuardBehavior extends Behavior

@export var idle_step_time: float = 0.2
var _running = true


func _idle_step():
  # Check visibility
  var possible_enemies: Array[Character] = get_tree() \
    .get_nodes_in_group('turn_taker') \
    .map(func (t): return t.owner) \
    .filter(func (c): return true if c.faction != owner.faction else false)

  for enemy in possible_enemies:
    pass

  await get_tree().create_timer(idle_step_time).timeout


# Run the idle behavior in an interruptible loop in process
func idle_behavior():
  while _running:
    await _idle_step()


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
  var target = targets[0]
  print("Guard selected target: ", target)

  var attacks := ability_caster.find_abilities(_find_combat_ability)
  var attack := attacks[0]

  # At this point we should get score and feasibility of action
  # Do the feasible action with highest score, or move towards best target 
  # Something like get_best_action_target(targets, actions) -> {pos, action, target}

  var pos = await ability_caster.find_casting_position(
    attack.id, 
    target, 
    func (_p, d, max_d): return max_d - d
  )

  return { 'action': attack, 'target': target, 'position': pos }


func combat_behavior():
  var combat_action = await get_combat_action()
  if combat_action.is_empty():
    turn_agent.end_turn()
  var pos := combat_action.get("position", Vector3.INF) as Vector3
  var ability := combat_action.get('action') as AbilityEntry
  var target := combat_action.get('target') as Character

  if pos == Vector3.INF:
    var position = owner.position
    var min_distance = target.navigation_agent.radius + navigation_agent.radius
    var neighbors = await NavigationManager.find_neighbors(
      owner.position,
      target.global_position,
      min_distance
    )
    if neighbors.is_empty():
      # TODO: Act if can't find target
      print("Did not find a suitable position")
      turn_agent.end_turn()
    var target_point = NavigationManager.get_closest_point(position, neighbors)
    navigator.move_to_point(target_point, turn_agent.max_distance, false)
  else:
    navigator.move_to_point(pos, turn_agent.max_distance, false)

  # TODO: Check stuck condition
  await navigator.reached_target

  if ability_caster.can_cast(ability.id, target, target.origin):
    ability_caster.cast_ability(ability.id, target, target.origin)

  turn_agent.end_turn()
