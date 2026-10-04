@tool
class_name DialogueManager extends YarnDialogueRunner

var _player_controller: PlayerController


func setup(player_controller: PlayerController):
  _player_controller = player_controller
  Signals.safe_connect(_player_controller.speech_started, _on_speech_started)
  dialogue_completed.connect(_on_dialogue_completed)
  dialogue_cancelled.connect(_on_dialogue_completed)

  add_command("start_quest", QuestLog.start_quest)

  _register_yarn_functions()


func _register_yarn_functions():
  add_function("has_equipped_item", has_equipped_item, 1)
  add_function("has_item_in_inventory", has_item_in_inventory, 1)


func has_equipped_item(item_name: StringName) -> bool:
  var character := _player_controller.current_character
  if not Utils.node_exists(character) or not Utils.node_exists(character.equipment_manager):
    return false
  return character.equipment_manager.has_equipped_item(item_name)


func has_item_in_inventory(item_name: StringName) -> bool:
  var character := _player_controller.current_character
  if not Utils.node_exists(character) or not Utils.node_exists(character.inventory):
    return false
  return character.inventory.has_item_in_inventory(item_name)


func _on_speech_started(_target: GameObject, _source: GameObject) -> void:
  start_dialogue("Start")
  _player_controller.set_process_unhandled_input(false)


func _on_dialogue_completed() -> void:
  _player_controller.set_process_unhandled_input(true)