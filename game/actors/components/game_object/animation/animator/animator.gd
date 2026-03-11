class_name Animator extends Node3D

signal reached_marker(animation_id: String)
signal one_shot_ended

# keys: animation names ; values: one_shot_nodes
@export var one_shot_library: Dictionary[String, String] = {}

var _context: GameObjectContext
var _animator_awaiter: Awaiter

@onready var animation_tree: AnimationTree = $AnimationTree
@onready
var action_clip := animation_tree.tree_root.get_node(&"ActionAnimation") as AnimationNodeAnimation


func setup(context: GameObjectContext):
  _context = context


func _physics_process(_delta: float) -> void:
  if not _context:
    return

  var speed = Math.horizontal(_context.host.velocity).length()
  var angular_speed = _context.host.angular_speed
  if not speed and not angular_speed:
    animation_tree["parameters/movement_state/transition_request"] = "idle"
  else:
    animation_tree["parameters/movement_state/transition_request"] = "run"


func one_shot(animation_name: StringName):
  action_clip.animation = animation_name
  animation_tree["parameters/ActionOneShot/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE


func one_shot_await(animation_name: StringName):
  one_shot(animation_name)
  animation_tree["parameters/ActionOneShot/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE

  _animator_awaiter = Awaiter.new([])
  while animation_tree["parameters/ActionOneShot/active"]:
    await get_tree().process_frame

  # if not one_shot_library.has(node_name):
  #   return
  # while true:
  #   var signal_return = await reached_marker
  #   if signal_return == one_shot_library[node_name]:
  #     return


func animation_callback(animation_id: String):
  reached_marker.emit(animation_id)


func health_animation_handler(_new_health, change: int):
  if change < 0:
    one_shot("Hit_A")
