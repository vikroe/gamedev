class_name QuestStage extends Resource

@export var journal_text: String = ""
@export var next: QuestStage = null
@export var conditions: Array[QuestCondition] = []


func check_conditions() -> bool:
  for cond in conditions:
    if not cond.check():
      return false
  return true
