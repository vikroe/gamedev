extends Node

enum LifeCycle {PRESENT, DESTROYED, CORPSE}

var saveable_db: Dictionary[String, GameObject] = {}
var player: PlayerController = null
var turn_manager: TurnManager = null


func register_object(game_object: GameObject):
	saveable_db.set(game_object.guid, game_object)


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


func save_world():
	var player_data = player.get_save_data()
	var object_data = gather_object_data()
	var turn_manager_data = turn_manager.get_save_data()
	
	var save_data = {
		'player': player_data,
		'game_objects': object_data,
		'turn_manager': turn_manager_data,
	}
	
	print(save_data)


func load_world(_path: String):
	pass
