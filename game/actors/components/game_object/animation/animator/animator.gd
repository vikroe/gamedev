class_name Animator extends Node3D

signal marker_reached(animation_id: StringName)

@export var animation_library: StringName

var _context: GameObjectContext
var _one_shot_awaiter: Awaiter
var _blend_angular := 0.0

@onready var animation_tree: AnimationTree = $AnimationTree
@onready
var action_clip := animation_tree.tree_root.get_node(&"ActionAnimation") as AnimationNodeAnimation


func setup(context: GameObjectContext, _data: GameObjectData):
  _context = context


func _physics_process(_delta: float) -> void:
  if not _context:
    return

  var speed := _context.navigator.get_relative_speed()
  var angular := _context.navigator.get_relative_angular_speed()

  animation_tree["parameters/movement/conditions/idle"] = speed == 0 and abs(angular) < 0.1
  animation_tree["parameters/movement/conditions/run"] = speed > 0 and abs(angular) < 0.1
  animation_tree["parameters/movement/conditions/strafe_right"] = angular > 0.1
  animation_tree["parameters/movement/conditions/strafe_left"] = angular < -0.1


func one_shot(animation_name: StringName):
  action_clip.animation = animation_library + "/" + animation_name
  print(animation_library + "/" + animation_name)
  animation_tree["parameters/ActionOneShot/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE

  var await_filter := {"animation_finished": animation_name, "marker_reached": animation_name}
  _one_shot_awaiter = Awaiter.new(
    [animation_tree.animation_finished, marker_reached], 1, 2.0, await_filter
  )


func one_shot_await(animation_name: StringName) -> void:
  one_shot(animation_name)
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
