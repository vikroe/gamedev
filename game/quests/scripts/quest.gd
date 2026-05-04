class_name Quest extends Resource

@export var name: StringName = &""
@export var description: String = ""
@export var stages: Array[QuestStage] = []
@export var start_conditions: Array[QuestCondition] = []
@export var fail_conditions: Array[QuestCondition] = []
