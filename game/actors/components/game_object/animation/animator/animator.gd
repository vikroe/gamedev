class_name Animator extends Node3D

signal reached_marker(animation_id: String)

# keys: animation names ; values: one_shot_nodes
@export var one_shot_library: Dictionary[String, String] = {}

var _context: GameObjectContext

@onready var animation_tree: AnimationTree = $AnimationTree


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


func one_shot(node_name: String):
  var node_path = "parameters/" + node_name + "/"
  animation_tree[node_path + "request"] = (AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func one_shot_await(node_name: String):
  var node_path = "parameters/" + node_name + "/"
  animation_tree[node_path + "request"] = (AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

  if not one_shot_library.has(node_name):
    return
  while true:
    var signal_return = await reached_marker
    if signal_return == one_shot_library[node_name]:
      return


func animation_callback(animation_id: String):
  reached_marker.emit(animation_id)


func health_animation_handler(_new_health, change: int):
  if change < 0:
    one_shot("HitOneShot")
