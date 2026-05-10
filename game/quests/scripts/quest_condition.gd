@abstract
class_name QuestCondition extends Resource

signal quest_condition_satisfied

## Used to check if condition is triggered on activation
@abstract func check() -> bool
@abstract func activate() -> void
@abstract func deactivate() -> void
