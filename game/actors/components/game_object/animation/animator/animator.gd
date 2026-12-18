class_name Animator extends Node3D

signal marker_reached(animation_id: StringName)
signal weapon_sheathed
signal weapon_unsheathed

const STANCE_REGISTRY: Registry = preload(
  "res://game/actors/components/game_object/animation/stances/stance_registry.tres"
)

@export var animation_library_prefix: StringName

var _context: GameObjectContext
var _one_shot_awaiter: Awaiter
var _default_stance: StringName

var _current_stance: Stance
var _current_stance_id: StringName

var _dirty_transition: bool = false

var _pending_stance_id: StringName

var _tree_clips: Dictionary[String, Array] = {}
var _tree_blends: Dictionary[String, Array] = {}

var _action_clip: AnimationNodeAnimation

@onready var animation_tree: AnimationTree = $AnimationTree
@onready var animation_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
  animation_tree.tree_root = animation_tree.tree_root.duplicate(true)
  _collect_nodes(animation_tree.tree_root, "parameters")
  _action_clip = animation_tree.tree_root.get_node(&"action")

  var playback := animation_tree["parameters/playback"] as AnimationNodeStateMachinePlayback
  Signals.safe_connect(playback.state_finished, _on_animation_state_finished)


func _physics_process(_delta: float) -> void:
  if not _context:
    return

  var speed := _context.navigator.get_relative_speed()
  animation_tree["parameters/movement/conditions/idle"] = speed == 0
  animation_tree["parameters/movement/conditions/run"] = speed > 0


func _transition_busy(playback: AnimationNodeStateMachinePlayback) -> bool:
  return playback.get_current_node() == &"transition" or playback.get_fading_from_node() != &""


func _collect_nodes(graph: AnimationNode, path: String) -> void:
  for child_name: StringName in graph.get_node_list():
    var child: AnimationNode = graph.get_node(child_name)
    var child_path := "%s/%s" % [path, child_name]
    if child is AnimationNodeAnimation:
      _tree_clips.get_or_add(child_name, []).append(child)
    if child is AnimationNodeBlend2:
      _tree_blends.get_or_add(child_name, []).append(child_path + "/blend_amount")
    elif child is AnimationNodeStateMachine or child is AnimationNodeBlendTree:
      _collect_nodes(child, child_path)


func setup(context: GameObjectContext, _data: GameObjectData):
  _context = context
  if context.turn_agent:
    Signals.safe_connect(context.turn_agent.encounter_joined, assume_combat_stance)
    Signals.safe_connect(context.turn_agent.encounter_left, exit_combat_stance)
  if context.equipment_manager:
    Signals.safe_connect(context.equipment_manager.equipment_updated, assume_combat_stance)
  if context.rig:
    Signals.safe_connect(weapon_sheathed, context.rig.unequip_weapon)
    Signals.safe_connect(weapon_unsheathed, context.rig.equip_weapon)

  _default_stance = _data.default_stance
  _enter_stance(_default_stance)


func assume_combat_stance() -> void:
  if not (Utils.node_exists(_context.turn_agent) and _context.turn_agent.encounter):
    return
  var weapon_type := Globals.WeaponType.UNARMED
  if Utils.node_exists(_context.equipment_manager):
    weapon_type = _context.equipment_manager.get_weapon_type()

  var stance_id = "unarmed"
  if Globals.WEAPON_TYPE_STANCE.has(weapon_type):
    stance_id = Globals.WEAPON_TYPE_STANCE[weapon_type]

  _enter_stance(stance_id)


func exit_combat_stance():
  if _default_stance == _current_stance_id:
    return

  var playback := animation_tree["parameters/playback"] as AnimationNodeStateMachinePlayback
  playback.travel("exit")

  _current_stance = _prepare_stance(_default_stance)
  _current_stance_id = _default_stance
  # animations are reset after exit state is finished


func _set_enter_transition(new_stance: Stance, new_stance_id: StringName) -> bool:
  if new_stance_id == _current_stance_id:
    if _current_stance.get_animation("enter") != null:
      return true
    return false

  if new_stance.get_animation("enter") != null:
    _set_clips(&"enter", "%s/enter" % new_stance_id)
    return true

  return false


func _prepare_stance(stance_id: StringName) -> Stance:
  var stance: Stance = STANCE_REGISTRY.load_entry(stance_id)

  if stance and not animation_player.has_animation_library(stance_id):
    animation_player.add_animation_library(stance_id, stance.get_animation_library())
  return stance


func _apply_movement_clips():
  for slot in Stance.KEYS:
    if slot == &"enter":
      continue
    var key := slot if _current_stance.get_animation(slot) else _current_stance.key_override(slot)
    if _current_stance.get_animation(key):
      _set_clips(slot, "%s/%s" % [_current_stance_id, key])

  for blend in Stance.BLEND_KEYS:
    for path: String in _tree_blends.get(blend, []):
      if _current_stance.get(blend) != null:
        animation_tree[path] = _current_stance.get(blend)


func _enter_stance(stance_id: StringName):
  var stance := _prepare_stance(stance_id)
  if stance == null:
    return

  var playback := animation_tree["parameters/playback"] as AnimationNodeStateMachinePlayback
  if _transition_busy(playback):
    _pending_stance_id = stance_id
    return

  var transitioning = _current_stance and _set_enter_transition(stance, stance_id)
  if transitioning:
    playback.travel("enter")

  _current_stance = stance
  _current_stance_id = stance_id
  if transitioning:
    _dirty_transition = true
  else:
    _apply_movement_clips()


func _set_clips(slot: StringName, animation: StringName):
  for clip: AnimationNodeAnimation in _tree_clips.get(slot, []):
    clip.animation = animation


func one_shot(animation_name: StringName) -> bool:
  var animation := animation_library_prefix + "/" + animation_name

  if not animation_player.has_animation(animation):
    return false

  _action_clip.animation = animation
  animation_tree["parameters/ActionOneShot/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE

  var await_filter := {"animation_finished": animation_name, "marker_reached": animation_name}
  _one_shot_awaiter = Awaiter.new(
    [animation_tree.animation_finished, marker_reached], 1, 2.0, await_filter
  )
  return true


func one_shot_await(animation_name: StringName) -> void:
  if one_shot(animation_name):
    await _one_shot_awaiter.done


func one_shot_playing() -> bool:
  if _one_shot_awaiter and not _one_shot_awaiter._finished:
    return true
  return false


func wait_for_one_shot() -> void:
  if one_shot_playing():
    await _one_shot_awaiter.done
    animation_tree["parameters/ActionOneShot/request"] = (
      AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT
    )


func animation_callback(animation_id: StringName) -> void:
  marker_reached.emit(animation_id)


func health_animation_handler(_new_health, change: int):
  if change < 0:
    one_shot("combat_hit")


func _on_animation_state_finished(state: StringName) -> void:
  if state == &"movement" and _dirty_transition:
    _dirty_transition = false
    _apply_movement_clips()
  if state == &"exit":
    _pending_stance_id = &""
    _apply_movement_clips()
  if _pending_stance_id:
    var next := _pending_stance_id
    _pending_stance_id = &""
    _enter_stance(next)


func _on_weapon_sheathed() -> void:
  weapon_sheathed.emit()


func _on_weapon_unsheathed() -> void:
  weapon_unsheathed.emit()
