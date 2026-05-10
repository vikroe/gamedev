class_name JournalLog extends VBoxContainer


func write_journal_entry(selected_quest: QuestTracker):
  _clear_journal_entry()

  if not selected_quest:
    return

  var entry = selected_quest.gather_journal_entry()

  for line in entry:
    add_child(_create_journal_line(line))


func _create_journal_line(text: String) -> Label:
  var line = Label.new()
  line.autowrap_mode = TextServer.AUTOWRAP_WORD
  line.text = text
  return line


func _clear_journal_entry() -> void:
  var children = get_children()
  for child in children:
    child.queue_free()
