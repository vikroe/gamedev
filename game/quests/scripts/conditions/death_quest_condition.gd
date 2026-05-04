class_name DeathQuestCondition extends QuestCondition

@export var character_name: StringName = &""


func check() -> bool:
  return true


func _on_died(name: StringName) -> void:
  if name == character_name:
    satisfied.emit()
