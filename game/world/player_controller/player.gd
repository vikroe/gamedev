class_name PlayerController extends CharacterBody3D

signal speech_started(target: GameObject, character: GameObject)

var _selected_character: GameObject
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
@onready var controller: CameraController = $CameraController
@onready var guide_handler := $GuideHandler


func _enter_tree():
  SaveManager.player = self


func _ready() -> void:
  controller.move_parent = self
  Signals.safe_connect(GuiEvents.dialog_open_requested, _on_dialog_open_requested)
  Signals.safe_connect(GuiEvents.dialog_close_requested, _on_dialog_close_requested)


func select_character(new_character: GameObject):
  if _selected_character and is_instance_valid(_selected_character):
    Signals.safe_disconnect(_selected_character.tree_exited, select_character.bind(null))
    Signals.safe_disconnect(
      _selected_character.speach_started, speech_started.emit.bind(_selected_character)
    )
  _selected_character = new_character
  if new_character and is_instance_valid(new_character):
    Signals.safe_connect(new_character.tree_exited, select_character.bind(null))
    Signals.safe_connect(new_character.speach_started, speech_started.emit.bind(new_character))
    controller.set_tracking_target(new_character)
  else:
    set_hotbar_action(null)
    _clear_interaction()
  WorldEvents.selected_character_changed.emit(new_character)


func get_selected_character() -> GameObject:
  if not Utils.node_exists(_selected_character):
    return null
  return _selected_character


func set_hotbar_action(entry: AbilityEntry) -> void:
  if entry == null:
    selected_action = entry
    return
  if not _selected_character:
    return
  var turn_agent = _selected_character.turn_agent
  if not _selected_character.ability_caster.cached_abilities.has(entry.id):
    return
  if entry.action.target_type == Globals.AbilityTargetType.SELF:
    var interaction := _selected_character.resolve_interaction(
      _selected_character, _selected_character.origin, entry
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


func _unhandled_input(_event: InputEvent) -> void:
  if Input.is_action_just_pressed("LMB"):
    var ray_hit := _get_ray_hit()
    cached_ray_cast.update(ray_hit)
    if ray_hit[0] == Vector3.INF or not _selected_character:
      return
    var interaction := _selected_character.resolve_interaction(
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
  _selected_character.execute_interaction(interaction)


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


func update_outline(ray_collider: Node3D) -> void:
  var object = ray_collider
  if not object is GameObject and not object is Item and not object is Bin:
    object = null
  if hovered_object != object:
    WorldEvents.new_hover.emit(object)
    hovered_object = object


func _physics_process(delta: float) -> void:
  var ray_hit := _get_ray_hit()
  cached_ray_cast.update(ray_hit)

  update_outline(cached_ray_cast.collider)

  if _selected_character and cached_ray_cast.position != Vector3.INF:
    var new_interaction := _selected_character.resolve_interaction(
      cached_ray_cast.collider, cached_ray_cast.position, selected_action
    )
    _update_interaction(new_interaction)
    guide_handler.handle_guides(_selected_character, new_interaction, _cached_nav_point)

    if (
      new_interaction.type == InteractionResult.Type.ABILITY
      and new_interaction.ability_target != _selected_character
    ):
      _selected_character.track(new_interaction.target_position, delta)

  else:
    _clear_interaction()


func _update_interaction(new_interaction: InteractionResult) -> void:
  var changed := (
    not _current_interaction
    or _current_interaction.collider != new_interaction.collider
    or _current_interaction.type != new_interaction.type
    or new_interaction.type == InteractionResult.Type.ABILITY
    or new_interaction.type == InteractionResult.Type.MOVE
    or _selected_character.origin.distance_to(_cached_char_origin) > 0.1
  )
  if not changed:
    return
  _current_interaction = new_interaction
  _cached_char_origin = _selected_character.origin
  _request_nav_point(new_interaction)


func _clear_interaction() -> void:
  _current_interaction = null
  _cached_nav_point = Vector3.INF
  _cached_char_origin = Vector3.INF
  guide_handler.reset_guides()


func _request_nav_point(interaction: InteractionResult) -> void:
  if interaction.type == InteractionResult.Type.ABILITY:
    _cached_nav_point = Vector3.INF
    return
  if not interaction.needs_nav_query:
    _cached_nav_point = interaction.nav_target
    return
  _nav_query_id += 1
  var query_id := _nav_query_id
  var result = await _selected_character.resolve_nav_target(interaction)
  if query_id != _nav_query_id or not is_instance_valid(_selected_character):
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


#region save_utils
func get_save_data() -> Dictionary:
  var character_guid = ""
  if _selected_character:
    character_guid = _selected_character.guid
  return {"transform": transform, "_selected_character": character_guid}


func load_save_data(data: Dictionary):
  transform = data.get("transform", transform)
  var character_guid = data.get("_selected_character", "")
  if EntityRegistry.has(character_guid):
    _selected_character = EntityRegistry.get_node_by_guid(character_guid)
  else:
    _selected_character = null
#endregion
