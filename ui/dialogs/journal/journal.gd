class_name Journal extends Draggable

@onready var close_button: Button = $Background/Margins/OuterContainer/Header/CloseButton
@onready var list: JournalList = $Background/Margins/OuterContainer/Content/List
@onready var journal_log: JournalLog = $Background/Margins/OuterContainer/Content/JournalLog


func _ready():
  list.list()
  Signals.safe_connect(list.quest_selected, journal_log.write_journal_entry)
  if len(QuestLog.quests):
    journal_log.write_journal_entry(QuestLog.quests.values()[0])
