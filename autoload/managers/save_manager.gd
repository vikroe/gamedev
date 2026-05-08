extends Node

var player: PlayerController = null
var turn_manager: TurnManager = null


func save_world():
  var save_file = FileAccess.open("user://autosave.save", FileAccess.WRITE)

  var player_data = player.get_save_data()
  var object_data = EntityRegistry.gather_object_data()
  var turn_manager_data = turn_manager.get_save_data()

  var save_data = {
    "player": player_data,
    "game_objects": object_data,
    "turn_manager": turn_manager_data,
  }

  save_file.store_var(save_data)
  save_file.close()


func load_world():
  var save_file = FileAccess.open("user://autosave.save", FileAccess.READ)
  var save_data = save_file.get_var() as Dictionary

  var objects = save_data.get("game_objects", {})
  EntityRegistry.apply_load_data(objects)

  player.load_save_data(save_data.get("player", {}))
  turn_manager.load_save_data(save_data.get("turn_manager", {}))
