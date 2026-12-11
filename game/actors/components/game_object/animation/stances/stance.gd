class_name Stance extends Resource

const KEYS: Array[StringName] = ["idle", "run", "arms_pose", "hands_pose", "enter", "exit"]
const BLEND_KEYS: Array[StringName] = ["arms_blend", "hands_blend"]

@export var idle: Animation
@export var run: Animation
@export var arms_pose: Animation
@export var arms_blend: float = 0
@export var hands_pose: Animation
@export var hands_blend: float = 0
@export var parent_stance: Stance = null

@export var enter: Animation
@export var exit: Animation

var _library: AnimationLibrary


func get_animation(key: StringName) -> Animation:
  var animation: Animation = get(key)
  if not animation and parent_stance:
    return parent_stance.get_animation(key)
  return animation


func get_animation_library() -> AnimationLibrary:
  if _library == null:
    _library = AnimationLibrary.new()
    for key in KEYS:
      var animation = get_animation(key)
      if animation:
        _library.add_animation(key, animation)
  return _library


func key_override(key: StringName) -> StringName:
  match key:
    "arms_pose": 
      return "run"
    "hands_pose":
      return "run"
    _:
      return key
  