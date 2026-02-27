class_name GameObject extends CharacterBody3D

@export var navigation_agent: NavigationAgent3D
@export var turn_agent: TurnAgent
@export var navigator: Navigator
@export var obstacle: NavigationObstacle3D
@export var collider: CollisionShape3D
@export var health: Health
@export var animator: Animator
@export var equipment_manager: EquipmentManager
@export var inventory: Inventory
@export var ability_caster: AbilityCaster
@export var behavior: Behavior

@export var guid: StringName = &""
@export var origin_offset: Vector3 = Vector3.UP * 0.5

var origin: Vector3:
  get = _get_global_position
var angular_speed: float = 0.0


func _enter_tree():
  add_to_group("game_objects")
  if not len(guid):
    guid = name + "_" + str(get_instance_id())
  SaveManager.register_object(self)


func _get_global_position():
  return global_position + origin_offset


func _ready():
  tree_exiting.connect(_deinitialize)
  
  if navigator and is_instance_valid(navigator):
    navigator.reset()
    navigator.navigation_agent = navigation_agent
    navigator.character_moved.connect(turn_agent._parent_moved)

  if turn_agent and is_instance_valid(turn_agent):
    turn_agent.obstacle = obstacle
    turn_agent.action_finished.connect(navigator.reset)
    
    if navigator and is_instance_valid(navigator):
      navigator.register_interrupt(turn_agent.max_distance_reached)



func check_in(world: World):
  if not world or not is_instance_valid(world):
    return
  if behavior and is_instance_valid(behavior):
    behavior.check_in(world)
  print("checked in!")


func _deinitialize():
  if turn_agent:
    turn_agent.deinitialize()


#region save utils
func get_save_data():
  var save_data = {
    "lifecycle": SaveManager.LifeCycle.PRESENT,
    "transform": self.transform,
  }
  if turn_agent:
    save_data.set("turn_agent", turn_agent.get_save_data())
  if health:
    save_data.set("health", health.get_save_data())
  return save_data


func load_save_data(data: Dictionary):
  transform = data.get("transform", transform)
  if turn_agent and data.has("turn_agent"):
    turn_agent.load_save_data(data["turn_agent"])
  if health and data.has("health"):
    health.load_save_data(data["health"])
#endregion
