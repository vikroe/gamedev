class_name GameObject extends CharacterBody3D

signal speach_started(target: GameObject)

const GAME_OBJECTS: Registry = preload("res://game/actors/data/game_object_registry.tres")

@export var resource_id: StringName = &""
@export var guid: StringName = &""
@export var origin_offset: Vector3 = Vector3.UP * 0.5
@export var attack_string_id: StringName = &"attack"
@export var faction: Globals.Faction

var pickup_distance := 2.0
var origin: Vector3:
  get:
    return global_position + origin_offset
var navigation_agent: NavigationAgent3D:
  get:
    return _context.navigation_agent
var turn_agent: TurnAgent:
  get:
    return _context.turn_agent
var navigator: Navigator:
  get:
    return _context.navigator
var obstacle: NavigationObstacle3D:
  get:
    return _context.obstacle
var collider: CollisionShape3D:
  get:
    return _context.collider
var health: Health:
  get:
    return _context.health
var animator: Animator:
  get:
    return _context.animator
var character_rig: CharacterRig:
  get:
    return _context.rig
var equipment_manager: EquipmentManager:
  get:
    return _context.equipment_manager
var inventory: Inventory:
  get:
    return _context.inventory
var ability_caster: AbilityCaster:
  get:
    return _context.ability_caster
var behavior: Behavior:
  get:
    return _context.behavior

var _context := GameObjectContext.new()


func _enter_tree():
  add_to_group("game_objects")
  if not len(guid):
    printerr("[GAME OBJECT]: New object entered without GUID, generating a new one.")
    guid = name + "_" + str(get_instance_id())
  EntityRegistry.register(self)


func _ready():
  tree_exiting.connect(_deinitialize)
  var data := _get_resource_data()
  if data:
    faction = data.faction
    attack_string_id = data.attack_string_id

  _context.host = self
  _context.attack_string_id = attack_string_id
  _context.faction = faction

  var components := _context.collect(self)
  for c in components:
    c.setup(_context, data)
  for c in components:
    if c.has_method("start"):
      c.start()


func _deinitialize():
  if turn_agent:
    turn_agent.deinitialize()


func _get_resource_data() -> GameObjectData:
  if resource_id == &"":
    return null
  return GAME_OBJECTS.load_entry(resource_id)


func check_in(world: World):
  if Utils.node_exists(world) and Utils.node_exists(behavior):
    behavior.bind_turn_manager(world.turn_manager)


func resolve_nav_target(interaction: InteractionResult) -> Vector3:
  if not interaction.needs_nav_query:
    return interaction.nav_target
  return await navigator.move_to_distance(
    interaction.target_position, interaction.min_distance, interaction.max_distance, true
  )


func execute_interaction(interaction: InteractionResult) -> void:
  if ability_caster and ability_caster.casting:
    return

  # if animator:
  # await animator.wait_for_one_shot()

  if interaction.max_distance != 0.0:
    if origin.distance_to(interaction.target_position) > interaction.max_distance:
      navigator.move_to_distance(
        interaction.target_position, interaction.min_distance, interaction.max_distance
      )
      await navigator.target_reached
    if origin.distance_to(interaction.target_position) <= interaction.max_distance:
      if navigator.look_at_point(interaction.target_position):
        await navigator.target_reached
    if origin.distance_to(interaction.target_position) > interaction.max_distance:
      return

  match interaction.type:
    InteractionResult.Type.ITEM_PICKUP, InteractionResult.Type.BIN_OPEN:
      print("Picking up")
      _perform_interaction(interaction)

    InteractionResult.Type.SPEAK:
      speach_started.emit(interaction.collider)

    InteractionResult.Type.ABILITY:
      if can_cast_ability(
        interaction.ability_id, interaction.ability_target, interaction.target_position, true
      ):
        ability_caster.cast_ability(
          interaction.ability_id, interaction.ability_target, interaction.target_position
        )

    InteractionResult.Type.MOVE:
      if turn_agent.encounter:
        var distance_offset = turn_agent.get_distance()
        if distance_offset <= 0.10 or not turn_agent.acting:
          return
      navigator.move_to_point(interaction.nav_target)


func track(target: Vector3, delta: float):
  navigator.face_toward(target, delta)


func can_cast_ability(
  id: String, target: GameObject, target_position: Vector3, use_arc: bool = false
) -> bool:
  if not ability_caster:
    return false
  return ability_caster.can_cast(id, target, target_position, use_arc)


func get_ability_guide(start: Vector3, end: Vector3, ability_id: String = "") -> Curve3D:
  var arc_height_ratio := 0.0
  var ability := AbilityUtils.find_ability_by_id(ability_id)
  if ability and ability.projectile:
    arc_height_ratio = ability.projectile.arc_height_ratio
  return AbilityUtils.get_projectile_curve(start, end, arc_height_ratio)


func _perform_interaction(interaction: InteractionResult) -> void:
  if not Utils.node_exists(interaction.collider):
    return
  match interaction.type:
    InteractionResult.Type.ITEM_PICKUP:
      if inventory:
        inventory.insert_item_node(interaction.collider)
    InteractionResult.Type.BIN_OPEN:
      interaction.collider.interact()


#region save_utils
func get_save_data():
  var save_data = {
    "resource_id": resource_id,
    "transform": self.transform,
  }
  if turn_agent:
    save_data.set("turn_agent", turn_agent.get_save_data())
  if health:
    save_data.set("health", health.get_save_data())
  if inventory:
    save_data.set("inventory", inventory.get_save_data())
  if equipment_manager:
    save_data.set("equipment_manager", equipment_manager.get_save_data())
  if behavior:
    save_data.set("behavior", behavior.get_save_data())
  return save_data


func load_save_data(data: Dictionary):
  transform = data.get("transform", transform)
  if turn_agent and data.has("turn_agent"):
    turn_agent.load_save_data(data["turn_agent"])
  if health and data.has("health"):
    health.load_save_data(data["health"])
  if inventory and data.has("inventory"):
    inventory.load_save_data(data["inventory"])
  if equipment_manager and data.has("equipment_manager"):
    equipment_manager.load_save_data(data["equipment_manager"])
  if behavior and data.has("behavior"):
    behavior.load_save_data(data["behavior"])
#endregion
