class_name QuestTracker
extends Resource

const QUEST_STEP_REGISTRY: Registry = preload("res://game/quests/quest_step_registry.tres")

var quest: Quest
var steps: Dictionary[QuestStep, bool] = {}
var completed_steps: Array[QuestStep] = []
var state := Globals.QuestState.ACTIVE


func _init(new_quest: Quest):
  quest = new_quest
  for step in quest.steps:
    steps.set(step, false)


## Wires up step listeners. Skips steps already marked completed and finished quests,
## so calling this after `load_save_data` does not re-fire completion signals.
func activate() -> void:
  if state == Globals.QuestState.FINISHED:
    return
  for step in steps.keys():
    if steps[step]:
      continue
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


func _build_completed_steps_save_data() -> Array[String]:
  var data: Array[String] = []
  for step in completed_steps:
    data.push_back(QUEST_STEP_REGISTRY.get_string_id(ResourceUID.path_to_uid(step.resource_path)))
  return data


func _build_quest_steps_save_data() -> Dictionary[String, bool]:
  var data: Dictionary[String, bool] = {}
  for step in steps.keys():
    var step_id := QUEST_STEP_REGISTRY.get_string_id(ResourceUID.path_to_uid(step.resource_path))
    data.set(step_id, steps[step])
  return data


func get_save_data() -> Dictionary:
  return {
    "state": state,
    "steps": _build_quest_steps_save_data(),
    "completed_steps": _build_completed_steps_save_data(),
  }


func load_save_data(data: Dictionary) -> void:
  state = data.get("state", state)

  var saved_steps: Dictionary = data.get("steps", {})
  for step_id in saved_steps.keys():
    var step: QuestStep = QUEST_STEP_REGISTRY.load_entry(step_id)
    if not step:
      printerr("[QUEST_TRACKER]: Could not load step %s from registry." % step_id)
      continue
    steps[step] = saved_steps[step_id]

  completed_steps.clear()
  var saved_completed: Array = data.get("completed_steps", [])
  for step_id in saved_completed:
    var step: QuestStep = QUEST_STEP_REGISTRY.load_entry(step_id)
    if not step:
      continue
    completed_steps.push_back(step)
