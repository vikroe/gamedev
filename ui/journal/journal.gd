class_name Journal extends MarginContainer

@onready var close_button: Button = $Background/Margins/OuterContainer/Header/CloseButton
@onready var list: JournalList = $Background/Margins/OuterContainer/Content/List


func _ready():
  list.list()
