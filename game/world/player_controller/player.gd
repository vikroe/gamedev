class_name PlayerController extends CharacterBody3D

signal speech_started(target: GameObject, character: GameObject)

@export var move_speed = 10

var current_character: GameObject:
  set = _set_current_character
var selected_action: AbilityEntry:
  set = set_hotbar_action
var hovered_object: Node3D
var cached_ray_cast: RayCastHit = RayCastHit.new()

var _current_interaction: InteractionResult
var _cached_nav_point: Vector3 = Vector3.INF
var _cached_char_origin: Vector3 = Vector3.INF
var _nav_query_id: int = 0
var _open_bin: Bin

var _ray_query := PhysicsRayQueryParameters3D.new()

@onready var camera := $CameraController/Path3D/PathFollow3D/Camera3D
@onready var action_curve: CurveRenderer = $ActionCurve


func _enter_tree():
  SaveManager.player = self


func _ready() -> void:
  Signals.safe_connect(GuiEvents.dialog_open_requested, _on_dialog_open_requested)
  Signals.safe_connect(GuiEvents.dialog_close_requested, _on_dialog_close_requested)


func setup(dialogue_runner: YarnDialogueRunner):
  _register_yarn_functions(dialogue_runner)


func _set_current_character(new_character: GameObject):
  if current_character and is_instance_valid(current_character):
    Signals.safe_disconnect(current_character.tree_exited, _unset_current_character)
    Signals.safe_disconnect(
      current_character.speach_started, speech_started.emit.bind(current_character)
    )
  current_character = new_character
  if new_character and is_instance_valid(new_character):
    Signals.safe_connect(new_character.tree_exited, _unset_current_character)
    Signals.safe_connect(new_character.speach_started, speech_started.emit.bind(new_character))
  else:
    set_hotbar_action(null)
    _clear_interaction()
  WorldEvents.selected_character_changed.emit(new_character)


func _unset_current_character():
  current_character = null


func set_hotbar_action(entry: AbilityEntry) -> void:
  if entry == null:
    selected_action = entry
    return
  if not current_character:
    return
  var turn_agent = current_character.turn_agent
  if not current_character.ability_caster.cached_abilities.has(entry.id):
    return
  if entry.action.target_type == Globals.AbilityTargetType.SELF:
    var interaction := current_character.resolve_interaction(
      current_character, current_character.origin, entry
    )
    _trigger_interaction(interaction)
    return
  if turn_agent.acting or not turn_agent.encounter:
    if (
      turn_agent.encounter
      and not turn_agent.can_spend_action_points(entry.action.action_point_cost)
    ):
      return
    if selected_action != entry:
      selected_action = entry


func _unhandled_input(event: InputEvent) -> void:
  if event is InputEventMouseMotion:
    if Input.is_action_pressed("MMB"):
      rotate_y(-event.relative.x * 0.005)
  elif Input.is_action_just_pressed("LMB"):
    var ray_hit := _get_ray_hit()
    cached_ray_cast.update(ray_hit)
    if ray_hit[0] == Vector3.INF or not current_character:
      return
    var interaction := current_character.resolve_interaction(
      cached_ray_cast.collider, cached_ray_cast.position, selected_action
    )
    _trigger_interaction(interaction)
    if selected_action:
      set_hotbar_action(null)
  elif Input.is_action_just_pressed("ui_cancel"):
    if selected_action:
      get_viewport().set_input_as_handled()
    selected_action = null


func _trigger_interaction(interaction: InteractionResult) -> void:
  _close_open_bin_if_needed(interaction)
  current_character.execute_interaction(interaction)


func _on_dialog_open_requested(source: Node3D, flag: Globals.DialogContextType) -> void:
  if flag == Globals.DialogContextType.INVENTORY and source is Bin:
    _open_bin = source as Bin


func _on_dialog_close_requested(source: Node3D, flag: Globals.DialogContextType) -> void:
  if flag == Globals.DialogContextType.INVENTORY and source == _open_bin:
    _open_bin = null


func _close_open_bin_if_needed(interaction: InteractionResult) -> void:
  if not _open_bin or not is_instance_valid(_open_bin):
    _open_bin = null
    return
  if not _open_bin.opened:
    _open_bin = null
    return
  if interaction.type == InteractionResult.Type.BIN_OPEN and interaction.collider == _open_bin:
    return
  _open_bin.close()


func reset_guides():
  $PathGuide.hide()
  $InaccessiblePath.hide()
  action_curve.hide()


func handle_guides():
  reset_guides()
  if not current_character or not _current_interaction:
    return
  match _current_interaction.type:
    InteractionResult.Type.ABILITY:
      var can_cast = (
        current_character
        . can_cast_ability(
          _current_interaction.ability_id,
          _current_interaction.ability_target,
          _current_interaction.target_position,
          true,
        )
      )
      if can_cast:
        var material = action_curve.material as ShaderMaterial
        material.set_shader_parameter("tint_color", Color.BLUE)
        action_curve.curve = (
          current_character
          . get_ability_guide(
            current_character.origin,
            _current_interaction.target_position,
            _current_interaction.ability_id,
          )
        )
        action_curve.show()
    _:
      var turn_agent = current_character.turn_agent
      if turn_agent.acting or not turn_agent.encounter:
        _update_navigation_guide(_cached_nav_point)


func _update_navigation_guide(nav_point: Vector3):
  if nav_point == Vector3.INF:
    return
  var char_origin = current_character.position
  var distance = current_character.turn_agent.get_distance()
  var target = NavigationManager.find_point_on_map(nav_point)
  var path = NavigationManager.map_get_path(char_origin, target)
  if distance < 0.1:
    distance = 0
  var processed_path = Math.split_path_by_distance(path, distance)
  $PathGuide.points = processed_path[0]
  $PathGuide.show()
  $InaccessiblePath.points = processed_path[1]
  $InaccessiblePath.show()


func update_outline(ray_collider: Node3D) -> void:
  var object = ray_collider
  if not object is GameObject and not object is Item and not object is Bin:
    object = null
  if hovered_object != object:
    WorldEvents.new_hover.emit(object)
    hovered_object = object


func _physics_process(_delta: float) -> void:
  var ray_hit := _get_ray_hit()
  cached_ray_cast.update(ray_hit)

  update_outline(cached_ray_cast.collider)

  if current_character and cached_ray_cast.position != Vector3.INF:
    var new_interaction := current_character.resolve_interaction(
      cached_ray_cast.collider, cached_ray_cast.position, selected_action
    )
    _update_interaction(new_interaction)
    handle_guides()
  else:
    _clear_interaction()
  var input_x = Input.get_axis("Left", "Right")
  var input_z = Input.get_axis("Up", "Down")
  var direction = Vector3(input_x, 0, input_z).rotated(Vector3.UP, rotation.y)
  velocity = direction * move_speed
  move_and_slide()


func _update_interaction(new_interaction: InteractionResult) -> void:
  var changed := (
    not _current_interaction
    or _current_interaction.collider != new_interaction.collider
    or _current_interaction.type != new_interaction.type
    or new_interaction.type == InteractionResult.Type.ABILITY
    or new_interaction.type == InteractionResult.Type.MOVE
    or current_character.origin.distance_to(_cached_char_origin) > 0.1
  )
  if not changed:
    return
  _current_interaction = new_interaction
  _cached_char_origin = current_character.origin
  _request_nav_point(new_interaction)


func _clear_interaction() -> void:
  _current_interaction = null
  _cached_nav_point = Vector3.INF
  _cached_char_origin = Vector3.INF
  reset_guides()


func _request_nav_point(interaction: InteractionResult) -> void:
  if interaction.type == InteractionResult.Type.ABILITY:
    _cached_nav_point = Vector3.INF
    return
  if not interaction.needs_nav_query:
    _cached_nav_point = interaction.nav_target
    return
  _nav_query_id += 1
  var query_id := _nav_query_id
  var result = await current_character.resolve_nav_target(interaction)
  if query_id != _nav_query_id or not is_instance_valid(current_character):
    return
  _cached_nav_point = result


func _get_ray_hit() -> Array:
  var mouse_position = camera.get_viewport().get_mouse_position()
  var from = camera.project_ray_origin(mouse_position)
  var to = from + camera.project_ray_normal(mouse_position) * 1000

  _ray_query.from = from
  _ray_query.to = to
  var result := get_world_3d().direct_space_state.intersect_ray(_ray_query)
  if result and result.has("position"):
    return [result.position, result.collider]
  else:
    return [Vector3.INF, null]


#region yarn_utils
func _register_yarn_functions(dialogue_runner: YarnDialogueRunner):
  dialogue_runner.add_function("has_equipped_item", has_equipped_item, 1)
  dialogue_runner.add_function("has_item_in_inventory", has_item_in_inventory, 1)


func has_equipped_item(item_name: StringName) -> bool:
  if not current_character or not is_instance_valid(current_character):
    return false
  if (
    not current_character.equipment_manager
    or not is_instance_valid(current_character.equipment_manager)
  ):
    return false
  return current_character.equipment_manager.has_equipped_item(item_name)


func has_item_in_inventory(item_name: StringName) -> bool:
  if not current_character or not is_instance_valid(current_character):
    return false
  if not current_character.inventory or not is_instance_valid(current_character.inventory):
    return false
  return current_character.inventory.has_item_in_inventory(item_name)


#endregion


#region save_utils
func get_save_data() -> Dictionary:
  var character_guid = ""
  if current_character:
    character_guid = current_character.guid
  return {"transform": transform, "current_character": character_guid}


func load_save_data(data: Dictionary):
  transform = data.get("transform", transform)
  var character_guid = data.get("current_character", "")
  if EntityRegistry.has(character_guid):
    current_character = EntityRegistry.get_node_by_guid(character_guid)
  else:
    current_character = null
#endregion
