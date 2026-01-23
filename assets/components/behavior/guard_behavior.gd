class_name GuardBehavior extends Behavior

func idle_behaviour():
  pass


func _find_combat_ability(ability: AbilityEntry):
  if ability.action.role == Globals.AbilityRole.WEAPON_ATTACK:
    return true
  return false


# What happens here is:
  # 1. We get abilities
  # 2. We get possible targets
  # 3. We evaluate feasibility and utility of each combination of action / target
  # 4. Some actions could just be escape so we need that utility as well

func combat_behaviour():
  var targets = _get_enemies()
  if not len(targets):
    return
  var target = targets[0]


  var position = owner.position

  var attacks := ability_caster.find_abilities(_find_combat_ability)
  var attack := attacks[0]


  var check_firing_pos_score = func (posi: Vector3, dist: float) -> float:
    var can_fire = ability_caster.can_cast_from_position(owner.attack_ability, posi, target, target.origin)
    return turn_agent.max_distance - dist if can_fire else -INF


  # Second find best position next to target (the closest to guard)
  var sampler = NavigationManager.sampler
  var region := await NavigationManager.get_navigation_region(position)
  var node = sampler.closest_node_in_region(region, position)
  var pos = sampler.bfs(node, turn_agent.max_distance, check_firing_pos_score)

  if pos == Vector3.INF:
    var neighbors = await NavigationManager.find_neighbors(position, target.global_position, target.navigation_agent.radius + navigation_agent.radius)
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

  if ability_caster.can_cast(attack.id, target, target.origin):
    ability_caster.cast_ability(attack.id, target, target.origin)

  turn_agent.end_turn()
