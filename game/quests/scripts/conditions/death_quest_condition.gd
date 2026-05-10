class_name DeathQuestCondition extends QuestCondition

@export var character_guid: StringName = &""


func check() -> bool:
  if EntityRegistry.get_lifecycle(character_guid) == EntityRegistry.LifeCycle.DESTROYED:
    return true
  return false


func activate() -> void:
  if check():
    quest_condition_satisfied.emit()
    return
  Signals.safe_connect(WorldEvents.game_object_died, _on_died)


func deactivate() -> void:
  Signals.safe_disconnect(WorldEvents.game_object_died, _on_died)


func _on_died(entity: GameObject) -> void:
  if entity.guid == character_guid:
    quest_condition_satisfied.emit()
