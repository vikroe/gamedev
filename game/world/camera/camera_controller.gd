class_name CameraController extends Node3D

@export var change_speed := 1.0
@export var change_amount := 0.08
@export var move_speed = 10

var move_parent: PlayerController = null
var target_progress := 0.20
var tracking: GameObject = null

@onready var camera = $Path3D/PathFollow3D/Camera3D
@onready var progress = $Path3D/PathFollow3D
@onready var focus = $FocalPoint

func _unhandled_input(event: InputEvent) -> void:
  if event is InputEventMouseMotion:
    if Input.is_action_pressed("MMB"):
      move_parent.rotate_y(-event.relative.x * 0.005)
  if event.is_action_pressed("zoom_in"):
    if target_progress != 0.0:
      target_progress = max(target_progress - change_amount, 0.0)
  if event.is_action_pressed("zoom_out"):
    if target_progress != 1.0:
      target_progress = min(target_progress + change_amount, 1.0)


func _physics_process(delta: float) -> void:
  var current_progress = progress.progress_ratio
  if abs(target_progress - current_progress) > 0.001:
    var diff = target_progress - current_progress
    current_progress += (roundf(sign(diff) * change_speed * delta * 100) / 100)
    var new_diff = target_progress - current_progress
    if abs(new_diff) > abs(diff) or sign(diff) != sign(new_diff):
      current_progress = target_progress
    progress.progress_ratio = current_progress
    camera.look_at(focus.global_position)

  if move_parent != null:
    var input_x = Input.get_axis("Left", "Right")
    var input_z = Input.get_axis("Up", "Down")
    var direction = Vector3(input_x, 0, input_z).rotated(Vector3.UP, move_parent.rotation.y)
    move_parent.velocity = direction * move_speed
    if move_parent.velocity != Vector3.ZERO:
      tracking = null
    move_parent.move_and_slide()

  if tracking != null:
    move_parent.position = tracking.global_position + tracking.origin_offset


func set_tracking_target(new_target: GameObject) -> void:
  if not Utils.node_exists(new_target):
    printerr("[CAMERA]: Cannot track target as it does not exist in tree.")
    tracking = null
    return

  print("[CAMERA]: Now tracking ", new_target.name)
  if move_parent.velocity.length() > 0:
    move_parent.velocity = Vector3.ZERO
  move_parent.position = new_target.global_position + new_target.origin_offset
  tracking = new_target


func track_current_character() -> void:
  if not Utils.node_exists(move_parent.current_character):
    printerr("[CAMERA]: Cannot track character because parent is not connected.")
  set_tracking_target(move_parent.current_character)