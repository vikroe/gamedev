@abstract
class_name Behavior extends Node

signal combat_initiated

var ability_caster: AbilityCaster
var turn_agent: TurnAgent
var navigation_agent: NavigationAgent3D
var navigator: Navigator
var _idle_loop: bool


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


func check_in(world: World):
  if world.turn_manager and is_instance_valid(world.turn_manager):
    if not combat_initiated.is_connected(world.turn_manager.start_encounter):
      combat_initiated.connect(world.turn_manager.start_encounter)


func start_idle():
  if _idle_loop:
    return
  _idle_loop = true
  _start_idle_async()


func _start_idle_async():
  await NavigationManager.wait_for_map_sync()
  if not _idle_loop:
    return
  await idle_behavior()


@abstract func idle_behavior()

@abstract func combat_behavior()
