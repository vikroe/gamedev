class_name QuestTracker extends Resource

var quest: Quest
var steps: Dictionary[QuestStep, bool] = {}
var completed_steps: Array[QuestStep] = []
var state := Globals.QuestState.ACTIVE


func _init(new_quest: Quest):
  quest = new_quest
  var new_steps: Array[QuestStep] = quest.steps
  for step in new_steps:
    steps.set(step, false)
    Signals.safe_connect(step.quest_step_completed, _on_step_completed.bind(step))
    step.activate()


# TODO: Check if quest completed
func _on_step_completed(step: QuestStep):
  steps.set(step, true)
  if step not in completed_steps:
    completed_steps.push_back(step)
    if step.final:
      state = Globals.QuestState.FINISHED


func gather_journal_entry() -> Array[String]:
  var entry: Array[String] = []

  entry.push_back(quest.description)
  for step in completed_steps:
    entry.push_back(step.description)

  return entry
