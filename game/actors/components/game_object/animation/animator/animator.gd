class_name Animator extends Node3D

signal marker_reached(animation_id: StringName)

const FRIENDLY_LIBRARY: AnimationLibrary = preload("res://assets/animations/humanoid/friendly/friendly.tres")
const UNARMED_LIBRARY: AnimationLibrary = preload("res://assets/animations/humanoid/unarmed/unarmed.tres")
const SWORD_AND_SHIELD_LIBRARY: AnimationLibrary = preload("res://assets/animations/humanoid/sword_and_shield/sword_and_shield.tres")

@export var animation_library_prefix: StringName

var _context: GameObjectContext
var _one_shot_awaiter: Awaiter

@onready var animation_tree: AnimationTree = $AnimationTree
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready
var action_clip := animation_tree.tree_root.get_node(&"action") as AnimationNodeAnimation


func _ready() -> void:
  _switch_stance(FRIENDLY_LIBRARY)


func _physics_process(_delta: float) -> void:
  if not _context:
    return

  var speed := _context.navigator.get_relative_speed()
  # var angular := _context.navigator.get_relative_angular_speed()

  animation_tree["parameters/movement/conditions/idle"] = speed == 0 # and abs(angular) < 0.1
  animation_tree["parameters/movement/conditions/run"] = speed > 0 # and abs(angular) < 0.1
  # animation_tree["parameters/movement/conditions/strafe_right"] = angular > 0.1
  # animation_tree["parameters/movement/conditions/strafe_left"] = angular < -0.1


func setup(context: GameObjectContext, _data: GameObjectData):
  _context = context


func assume_combat_stance(weapon_type: Globals.WeaponType):
  var stance: AnimationLibrary
  match weapon_type:
    Globals.WeaponType.UNARMED:
      stance = UNARMED_LIBRARY
    _: 
      stance = SWORD_AND_SHIELD_LIBRARY
  _switch_stance(stance)


func leave_combat_stance():
  _switch_stance(FRIENDLY_LIBRARY)


func _update_library(animation_library: AnimationLibrary, library_name: StringName):
  if animation_player.has_animation_library(library_name):
    animation_player.remove_animation_library(library_name)
  animation_player.add_animation_library(library_name, animation_library)


func _switch_stance(animation_library: AnimationLibrary):
  if animation_player.get_animation_library("stance") == animation_library:
    return

  _update_library(animation_library, "next")

  var state_machine: AnimationNodeStateMachinePlayback = animation_tree.get("parameters/playback")
  state_machine.travel("transition")
  var switch_awaiter = Awaiter.new(
    [state_machine.state_finished], 1, 2.0, {"state_finished": "transition"}
  )
  await switch_awaiter.done

  animation_player.remove_animation_library("next")
  _update_library(animation_library, "stance")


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
