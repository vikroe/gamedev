@abstract
class_name Behavior extends Node

var ability_caster: AbilityCaster
var turn_agent: TurnAgent
var navigation_agent: NavigationAgent3D
var navigator: Navigator


# If you are not with me you are against me!
func _get_enemies() -> Array[Character]:
  if not turn_agent.encounter:
    return []

  var enemies: Array[Character] = []
  var actors = turn_agent.encounter.actors
  for a in actors:
    if a.owner.faction != owner.faction:
      enemies.push_back(a.owner)
  return enemies

@abstract
func idle_behavior()

@abstract
func combat_behavior()