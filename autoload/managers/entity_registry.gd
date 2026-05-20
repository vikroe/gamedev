extends Node

enum LifeCycle { PRESENT, DESTROYED, CORPSE, MISSING }

# GUID: {lifecycle, node}
var entries: Dictionary[String, Dictionary] = {}
# GUID: Item node
var items: Dictionary[StringName, Item] = {}


func _ready():
  WorldEvents.game_object_died.connect(_on_entity_destroyed)
  WorldEvents.bin_destroyed.connect(_on_entity_destroyed)


#region entities
func register(entity: Node3D) -> void:
  if not entity is GameObject and not entity is Bin:
    return
  var guid = entity.guid
  if entries.has(guid):
    if get_node_by_guid(guid) != entity:
      printerr(
        "[ENTITY REGISTRY]: Could not register guid as a different entity is registered under it"
      )
    return

  entity.tree_exiting.connect(clear_node.bind(guid))
  entries.set(guid, {"lifecycle": LifeCycle.PRESENT, "node": entity})


func clear_node(guid):
  if entries.has(guid):
    entries[guid].set("node", null)


func get_node_by_guid(guid: String) -> Node3D:
  var entry = entries.get(guid)
  if entry and entry.lifecycle == LifeCycle.PRESENT and entry.node:
    return entry.node
  return


func get_lifecycle(guid: String) -> LifeCycle:
  var entry = entries.get(guid)
  if entry:
    return entry.lifecycle
  return LifeCycle.MISSING


func has(guid: String) -> bool:
  return entries.has(guid)


func _on_entity_destroyed(entity: Node3D):
  if not entity is GameObject and not entity is Bin:
    return
  var guid = entity.guid
  if not entries.has(guid):
    return

  entries[guid].lifecycle = LifeCycle.DESTROYED
  entries[guid].node = null


func gather_object_data() -> Dictionary[String, Dictionary]:
  var guids = entries.keys()
  var object_database: Dictionary[String, Dictionary] = {}

  for guid in guids:
    var save_object: Dictionary = {}
    var node := get_node_by_guid(guid)
    if node and is_instance_valid(node):
      save_object = node.get_save_data()
    save_object.set("lifecycle", get_lifecycle(guid))
    object_database.set(guid, save_object)

  return object_database


func apply_load_data(load_data: Dictionary):
  var guids = load_data.keys()
  var registered_guids = entries.keys()
  for guid in guids:
    if guid not in registered_guids:
      # TODO: For objects spawned during play, ensure they spawn.
      continue
    var object = load_data[guid] as Dictionary
    var registered_node = get_node_by_guid(guid)
    match object.get("lifecycle", LifeCycle.PRESENT):
      LifeCycle.DESTROYED:
        registered_node.queue_free()
        entries[guid].lifecycle = LifeCycle.DESTROYED
        entries[guid].node = null
      _:
        registered_node.load_save_data(object)
        entries[guid].lifecycle = registered_node.lifecycle


#endregion


#region items
func register_item(item: Item):
  var guid = item.guid
  if items.has(guid) and items[guid] != item:
    printerr("[ENTITY REGISTRY]: Duplicate item guid %s" % guid)
    return

  items[guid] = item
  Signals.safe_connect(item.tree_exiting, deregister_item.bind(guid))


func deregister_item(guid: StringName):
  items.erase(guid)


func gather_item_data() -> Dictionary[StringName, Dictionary]:
  var out: Dictionary[StringName, Dictionary] = {}
  for guid in items.keys():
    var item := items[guid]
    if item and is_instance_valid(item):
      out[guid] = item.get_save_data()
  return out


func apply_item_load_data(data: Dictionary[StringName, Dictionary]) -> void:
  for guid in items.keys():
    if not data.has(guid):
      var node := items[guid]
      if node and is_instance_valid(node):
        node.queue_free()
      items.erase(guid)

  for guid in data.keys():
    var entry: Dictionary = data[guid]
    var node: Item = items.get(guid)
    if node and is_instance_valid(node):
      node.load_save_data(entry)
    else:
      # TODO: Ensure item spawns properly
      continue

#endregion
