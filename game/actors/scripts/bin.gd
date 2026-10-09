class_name Bin extends StaticBody3D

const GAME_OBJECTS: Registry = preload("res://game/actors/data/game_object_registry.tres")

@export var inventory: Inventory
@export var health: Health
@export var collider: CollisionShape3D
@export var obstacle: NavigationObstacle3D
@export var animation_tree: AnimationTree
@export var guid: StringName = &""
@export var resource_id: StringName = &""

var opened := false

var _context: GameObjectContext


func _enter_tree():
  add_to_group("bins")
  if not len(guid):
    printerr("[GAME OBJECT]: New object entered without GUID, generating a new one.")
    guid = name + "_" + str(get_instance_id())
  EntityRegistry.register(self)


func _ready():
  _populate_context()
  var data := _get_resource_data()
  if health and is_instance_valid(health):
    _context.health.setup(_context, data)
  if inventory and is_instance_valid(inventory):
    _context.inventory.setup(_context, data)
  if obstacle and is_instance_valid(obstacle):
    NavigationManager.register_permanent_obstacle(obstacle)
    tree_exiting.connect(NavigationManager.unregister_permanent_obstacle.bind(obstacle))


func _get_resource_data() -> GameObjectData:
  if resource_id == &"":
    return null
  return GAME_OBJECTS.load_entry(resource_id)


func _populate_context():
  _context = GameObjectContext.new()
  _context.health = health
  _context.inventory = inventory
  _context.collider = collider
  _context.obstacle = obstacle


func interact():
  match opened:
    true:
      close()
    false:
      open()


func open():
  print("[BIN]: Bin opened!")
  opened = true
  GuiEvents.dialog_open_requested.emit(self, Globals.DialogContextType.INVENTORY)
  if animation_tree:
    var state_machine = animation_tree["parameters/playback"] as AnimationNodeStateMachinePlayback
    state_machine.travel("open")


func close():
  print("[BIN]: Bin closed!")
  opened = false
  GuiEvents.dialog_close_requested.emit(self, Globals.DialogContextType.INVENTORY)
  if animation_tree:
    var state_machine = animation_tree["parameters/playback"] as AnimationNodeStateMachinePlayback
    state_machine.travel("close")


func on_dialog_closed(id: String, signal_source: Signal):
  if DialogLayer.bin_inventory_id(self) == id:
    close()
    Signals.safe_disconnect(signal_source, on_dialog_closed.bind(id))


#region save_utils
func get_save_data():
  var save_data = {
    "resource_id": resource_id,
    "transform": self.transform,
  }

  if health:
    save_data.set("health", health.get_save_data())
  if inventory:
    save_data.set("inventory", inventory.get_save_data())
  return save_data


func load_save_data(data: Dictionary):
  transform = data.get("transform", transform)
  if health and data.has("health"):
    health.load_save_data(data["health"])
  if inventory and data.has("inventory"):
    inventory.load_save_data(data["inventory"])
#endregion
