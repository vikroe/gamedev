extends Node

const QUEST_REGISTRY: Registry = preload("res://game/quests/quest_registry.tres")

var quests: Dictionary[StringName, QuestTracker] = {}


func start_quest(quest_id: StringName) -> void:
  if quests.has(quest_id):
    print("[QUEST]: Quest {0} is already started".format([quest_id]))
    return

  var quest: Quest = QUEST_REGISTRY.load_entry(quest_id)
  if not quest:
    print("[QUEST]: Quest {0} does not exist.".format([quest_id]))
    return

  var tracker := QuestTracker.new(quest)
  quests[quest_id] = tracker
  tracker.activate()


func get_save_data() -> Dictionary[String, Dictionary]:
  var save_data: Dictionary[String, Dictionary] = {}
  for id in quests.keys():
    save_data.set(id, quests[id].get_save_data())
  return save_data


func load_save_data(data: Dictionary) -> void:
  quests.clear()
  for id in data.keys():
    _load_quest(id, data[id])


func _load_quest(quest_id: StringName, quest_data: Dictionary) -> void:
  var quest: Quest = QUEST_REGISTRY.load_entry(quest_id)
  if not quest:
    printerr("[QUEST_LOG]: Could not load quest %s from registry." % quest_id)
    return

  var tracker := QuestTracker.new(quest)
  tracker.load_save_data(quest_data)
  quests[quest_id] = tracker
  tracker.activate()
