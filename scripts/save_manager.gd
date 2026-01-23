extends Node

enum LifeCycle {PRESENT, DESTROYED, CORPSE}

var saveable_db: Dictionary[String, GameObject] = {}
var player: PlayerController = null
var turn_manager: TurnManager = null


func register_object(game_object: GameObject):
  saveable_db.set(game_object.guid, game_object)


func save_world():
  var save_file = FileAccess.open('user://autosave.save', FileAccess.WRITE)
  
  var player_data = player.get_save_data()
  var object_data = gather_object_data()
  var turn_manager_data = turn_manager.get_save_data()
  
  var save_data = {
    'player': player_data,
    'game_objects': object_data,
    'turn_manager': turn_manager_data,
  }
  
  save_file.store_var(save_data)
  save_file.close()


func gather_object_data():
  var guids = saveable_db.keys()
  var object_database: Dictionary[String, Dictionary] = {}
  for guid in guids:
    var save_object = {}
    if not is_instance_valid(saveable_db[guid]):
      save_object = { 'lifecycle': LifeCycle.DESTROYED }
    else:
      save_object = saveable_db[guid].get_save_data()
    object_database.set(guid, save_object)
  return object_database


func load_world():
  var save_file = FileAccess.open('user://autosave.save', FileAccess.READ)
  var save_data = save_file.get_var() as Dictionary
  
  var objects = save_data.get('game_objects', {})
  load_objects(objects)
  
  player.load_save_data(save_data.get('player', {}))
  turn_manager.load_save_data(save_data.get('turn_manager', {}))


func load_objects(object_data: Dictionary):
  var guids = object_data.keys()
  for guid in guids:
    if guid not in saveable_db.keys():
      # TODO: For objects spawned during play, ensure they spawn.
      continue
    var object = object_data[guid] as Dictionary
    match object.get('lifecycle', LifeCycle.PRESENT):
      LifeCycle.DESTROYED:
        saveable_db[guid].queue_free()
      _:
        saveable_db[guid].load_save_data(object)
