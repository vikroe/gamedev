class_name JournalLog extends VBoxContainer


func write_log(selected_quest: QuestTracker):
  if not selected_quest:
    return

  var quest_description = Label.new()
  quest_description.autowrap_mode = TextServer.AUTOWRAP_WORD
  quest_description.text = selected_quest.quest.description
  add_child(quest_description)

  for stage in selected_quest.quest.stages:
    var stage_description = Label.new()
    stage_description.autowrap_mode = TextServer.AUTOWRAP_WORD
    stage_description.text = stage.description
    add_child(stage_description)
