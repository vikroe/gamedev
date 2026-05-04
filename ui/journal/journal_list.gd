class_name JournalList extends VBoxContainer

signal quest_selected(quest: QuestTracker)


func list():
  var children = get_children()
  for child in children:
    child.queue_free()

  var quests = QuestLog.quests.values() as Array[QuestTracker]
  for quest in quests:
    var button = Button.new()
    button.button_up.connect(quest_selected.emit.bind(quest))
    button.text = quest.quest.name
    add_child(button)
