class_name QuestTracker extends Resource

var quest: Quest
var current_stage: QuestStage
var state := Globals.QuestState.ACTIVE


# TODO: Guards
func _init(new_quest: Quest):
  quest = new_quest
  if len(new_quest.stages):
    current_stage = new_quest.stages[0]


func try_progress():
  if state != Globals.QuestState.ACTIVE:
    return

  if not current_stage.next:
    state = Globals.QuestState.FINISHED

  var can_progress = current_stage.check_conditions()
  if can_progress:
    current_stage = current_stage.next
