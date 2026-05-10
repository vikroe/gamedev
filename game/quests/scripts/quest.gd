class_name Quest extends Resource

@export var name: StringName = &""
@export var description: String = ""
@export var steps: Array[QuestStep] = []
@export var start_conditions: Array[QuestCondition] = []
@export var fail_conditions: Array[QuestCondition] = []
