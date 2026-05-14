@abstract
class_name Behavior extends Node

signal combat_initiated(initiator: TurnAgent)

var _context: GameObjectContext
var _turn_manager: TurnManager
var _idle_loop: bool


func setup(context: GameObjectContext, _data: GameObjectData):
  if _context and _context.health:
    Signals.safe_disconnect(_context.health.health_changed, _on_health_change)

  _context = context

  if _context and _context.health:
    Signals.safe_connect(_context.health.health_changed, _on_health_change)


func bind_turn_manager(turn_manager: TurnManager):
  if _turn_manager and is_instance_valid(_turn_manager):
    Signals.safe_disconnect(combat_initiated, _turn_manager.start_encounter)
  _turn_manager = turn_manager
  if _turn_manager and is_instance_valid(_turn_manager):
    Signals.safe_connect(combat_initiated, _turn_manager.start_encounter)


# If you are not with me you are against me!
func _get_enemies() -> Array[GameObject]:
  if not _context or not _context.turn_agent or not _context.turn_agent.encounter:
    return []
  print("what ", _context.host.name, " ", _context.faction)
  var enemies: Array[GameObject] = []
  var actors = _context.turn_agent.encounter.actors
  for a in actors:
    var enemy := a.owner as GameObject
    if enemy and enemy.faction != _context.faction:
      enemies.push_back(enemy)
  return enemies


func start_idle():
  if _idle_loop:
    return
  _idle_loop = true
  _start_idle_async()


func _start_idle_async():
  await NavigationManager.wait_for_map_sync()
  if not _idle_loop:
    return
  idle_behavior()


@abstract func idle_behavior() -> void

@abstract func combat_behavior() -> void

@abstract func _on_health_change(current_health: int, change: int) -> void


func get_save_data() -> Dictionary:
  return {}


func load_save_data(_data: Dictionary) -> void:
  pass
