class_name QuestStep extends Resource

signal quest_step_completed

@export var description: String = ""
@export var conditions: Array[QuestCondition] = []
@export var final: bool = false


func activate() -> void:
  for cond in conditions:
    Signals.safe_connect(cond.quest_condition_satisfied, _on_condition_satisfied)
    cond.activate()


func deactivate() -> void:
  for cond in conditions:
    Signals.safe_disconnect(cond.quest_condition_satisfied, _on_condition_satisfied)
    cond.deactivate()


func check_conditions() -> bool:
  for cond in conditions:
    if not cond.check():
      return false
  return true


func _on_condition_satisfied() -> void:
  if check_conditions():
    quest_step_completed.emit()
