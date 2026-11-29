class_name Animator extends Node3D

signal marker_reached(animation_id: StringName)

const STANCE_REGISTRY: Registry = preload("res://game/actors/components/game_object/animation/stances/stance_registry.tres")

@export var animation_library_prefix: StringName

var _context: GameObjectContext
var _one_shot_awaiter: Awaiter
var _default_stance: StringName
var _tree_clips: Dictionary = {}
var _tree_blends: Dictionary = {}

@onready var animation_tree: AnimationTree = $AnimationTree
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready
var action_clip := animation_tree.tree_root.get_node(&"action") as AnimationNodeAnimation


func _ready() -> void:
  animation_tree.tree_root = animation_tree.tree_root.duplicate(true)
  _collect_nodes(animation_tree.tree_root, "parameters")


func _physics_process(_delta: float) -> void:
  if not _context:
    return

  var speed := _context.navigator.get_relative_speed()
  # var angular := _context.navigator.get_relative_angular_speed()

  animation_tree["parameters/movement/conditions/idle"] = speed == 0 # and abs(angular) < 0.1
  animation_tree["parameters/movement/conditions/run"] = speed > 0 # and abs(angular) < 0.1
  # animation_tree["parameters/movement/conditions/strafe_right"] = angular > 0.1
  # animation_tree["parameters/movement/conditions/strafe_left"] = angular < -0.1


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

  _default_stance = _data.default_stance
  _switch_stance(_default_stance)


func assume_combat_stance(weapon_type: Globals.WeaponType) -> StringName:
  var stance_id = "unarmed"
  if Globals.WEAPON_TYPE_STANCE.has(weapon_type):
    stance_id = Globals.WEAPON_TYPE_STANCE[weapon_type]
  
  _switch_stance(stance_id)
  return stance_id


func return_to_default_stance():
  _switch_stance(_default_stance)


func _prepare_stance(stance_id: StringName) -> Stance:
  var stance: Stance = STANCE_REGISTRY.load_entry(stance_id)

  if stance and not animation_player.has_animation_library(stance_id):
    animation_player.add_animation_library(stance_id, stance.get_animation_library())
  return stance


func _switch_stance(stance_id: StringName):
  var stance = _prepare_stance(stance_id)
  if stance == null: return

  for slot in Stance.KEYS:
    for clip: AnimationNodeAnimation in _tree_clips.get(slot, []):
      if stance.get_animation(slot):
        clip.animation = "%s/%s" % [stance_id, slot]
      else:
        var override = stance.key_override(slot)
        if stance.get_animation(override):
          clip.animation = "%s/%s" % [stance_id, override]
  
  for blend in Stance.BLEND_KEYS:
    for path: String in _tree_blends.get(blend, []):
      if stance.get(blend) != null:
        animation_tree[path] = stance.get(blend) 


func one_shot(animation_name: StringName) -> bool:
  var animation := animation_library_prefix + "/" + animation_name

  if not animation_player.has_animation(animation):
    return false

  action_clip.animation = animation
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
