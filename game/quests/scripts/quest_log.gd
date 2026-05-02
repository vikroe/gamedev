class_name QuestLog extends Node

const QUESTS: Registry = preload("res://game/quests/quest_registry.tres")

var quests: Dictionary[StringName, QuestTracker] = {}

func start_quest(quest_id: StringName):
  if quests.has(quest_id):
    print("[QUESTS]: Quest {0} is already started".format([quest_id]))
    return
  
  var quest := QUESTS.load_entry(quest_id)
  if not quest:
    print("[QUESTS]: Quest {0} does not exist.".format([quest_id]))

  var quest_tracker := QuestTracker.new(quest)
  quests[quest_id] = quest_tracker