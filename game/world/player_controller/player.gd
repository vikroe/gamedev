class_name PlayerController extends CharacterBody3D

signal speech_started(target: GameObject, character: GameObject)
signal interaction_triggered(interaction: InteractionResult)

var _selected_character: GameObject
var selected_action: AbilityEntry:
  set = set_hotbar_action


@onready var controller: CameraController = $CameraController
@onready var camera: Camera3D = $CameraController/Path3D/PathFollow3D/Camera3D

@onready var _guide_handler := $GuideHandler
@onready var _mouse_handler: MouseHandler = $MouseHandler
@onready var _interactions: InteractionResolver = $InteractionResolver


func _enter_tree():
  SaveManager.player = self


func _ready() -> void:
  controller.move_parent = self
  Signals.safe_connect(_interactions.interaction_triggered, print.bind("triggered"))
  Signals.safe_connect(_interactions.interaction_triggered, interaction_triggered.emit)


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

    _interactions._selected_character = _selected_character
  else:
    set_hotbar_action(null)
    _interactions.clear()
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
    _interactions.update(
      _selected_character, _selected_character.origin, entry
    )
    _interactions.trigger()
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
    var hit := _mouse_handler.request_ray_hit()
    if not hit or not _selected_character: return
    _interactions.update(
      _mouse_handler.last_collider,
      _mouse_handler.last_position,
      selected_action
    )
    _interactions.trigger()
    if selected_action:
      set_hotbar_action(null)
  elif Input.is_action_just_pressed("ui_cancel"):
    if selected_action:
      get_viewport().set_input_as_handled()
    selected_action = null


func _physics_process(delta: float) -> void:
  if _selected_character and _mouse_handler.last_position != Vector3.INF:
    var interaction_updated = _interactions.update(
      _mouse_handler.last_collider,
      _mouse_handler.last_position,
      selected_action)
    
    if interaction_updated:
      var interaction := _interactions.current_interaction
      _guide_handler.handle_guides(_selected_character, interaction, _interactions.cached_nav_point)

      if (
        interaction.type == InteractionResult.Type.ABILITY
        and interaction.ability_target != _selected_character
      ):
        _selected_character.track(interaction.target_position, delta)

  else:
    _interactions.clear()
    _guide_handler.reset_guides()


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
