class_name JournalList extends VBoxContainer


func list():
  var children = get_children()
  for child in children:
    child.queue_free()

  var quests = QuestLog.quests.values() as Array[QuestTracker]
  for quest in quests:
    var label = Label.new()
    label.text = quest.quest.name
    add_child(label)
