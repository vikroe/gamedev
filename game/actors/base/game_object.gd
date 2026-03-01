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

@export var attack_ability: Ability = load("res://game/combat/abilities/data/attack.tres")
@export var faction: Globals.Faction

@export var guid: StringName = &""
@export var origin_offset: Vector3 = Vector3.UP * 0.5

var origin: Vector3:
  get = _get_global_position
var angular_speed: float = 0.0
var _context: GameObjectContext


func _enter_tree():
  add_to_group("game_objects")
  if not len(guid):
    guid = name + "_" + str(get_instance_id())
  SaveManager.register_object(self)


func _get_global_position():
  return global_position + origin_offset


func _ready():
  tree_exiting.connect(_deinitialize)
  _context = _build_context()

  if navigator and is_instance_valid(navigator):
    navigator.reset()
    navigator.navigation_agent = navigation_agent
    if turn_agent and is_instance_valid(turn_agent):
      navigator.character_moved.connect(turn_agent._parent_moved)

  if turn_agent and is_instance_valid(turn_agent):
    turn_agent.obstacle = obstacle
    turn_agent.behavior = behavior

    if navigator and is_instance_valid(navigator):
      turn_agent.action_finished.connect(navigator.reset)
      navigator.register_interrupt(turn_agent.max_distance_reached)

  if behavior and is_instance_valid(behavior):
    behavior.setup(_context)

  if health:
    health.setup(_context)

  if ability_caster:
    ability_caster.turn_agent = turn_agent
    if equipment_manager:
      ability_caster.register_equipment_manager(equipment_manager)
    else:
      var unarmed_action = func unarmed_action():
        var entry = AbilityEntry.new()
        entry.id = attack_ability.id + "_unarmed"
        entry.source = self
        entry.action = attack_ability
        entry.source_type = Globals.AbilitySourceType.CHARACTER
        return entry

      ability_caster.sources = [unarmed_action]
    ability_caster.update_cache()


func _build_context() -> GameObjectContext:
  var context := GameObjectContext.new()
  _populate_context(context)
  return context


func _populate_context(context: GameObjectContext):
  context.host = self
  context.navigation_agent = navigation_agent
  context.turn_agent = turn_agent
  context.navigator = navigator
  context.obstacle = obstacle
  context.collider = collider
  context.health = health
  context.animator = animator
  context.faction = faction
  context.inventory = inventory
  context.equipment_manager = equipment_manager
  context.ability_caster = ability_caster
  context.attack_ability = attack_ability


func check_in(world: World):
  if not world or not is_instance_valid(world):
    return
  if behavior and is_instance_valid(behavior):
    behavior.bind_turn_manager(world.turn_manager)


func _deinitialize():
  if turn_agent:
    turn_agent.deinitialize()


func _on_player_world_click(pos: Vector3, col: Node3D, action: AbilityEntry) -> void:
  if action and ability_caster.cached_abilities.has(action.id):
    var target = col if col is GameObject else null
    if ability_caster.can_cast(action.id, target, pos):
      ability_caster.cast_ability(action.id, target, pos)
    return
  if col is Item and equipment_manager:
    inventory.insert_item_node(col)
  if turn_agent.encounter:
    var distance_offset = turn_agent.get_distance()
    if distance_offset <= 0.10 or not turn_agent.acting:
      return
    navigator.move_to_point(pos)
  else:
    navigator.move_to_point(pos)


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
