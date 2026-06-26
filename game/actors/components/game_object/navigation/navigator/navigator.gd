class_name Navigator extends Node3D

signal character_moved(from: Vector3, to: Vector3)
signal target_reached(args: Dictionary[String, Variant])

const Y_OFFSET := Vector3(0, 0.5, 0)
const GRAVITY := 10.0

const FACE_SMOOTHING := 12.0
const FACE_DEADZONE_ENTER := 0.02
const FACE_DEADZONE_EXIT := 0.005

var angular_speed := 8.0
var speed := 2.0

var _context: GameObjectContext
var _navigation_target: Vector3
var _next_target: Vector3
var _moving := false

var _rotation_offset := 0.0
var _rotating := false
var _facing := false

var _interrupted = false
var _safe_velocity := Vector3.ZERO


func register_interrupt(sig: Signal, flag = 0):
  Signals.safe_connect(sig, interrupt, flag)


func unregister_interrupt(sig: Signal):
  Signals.safe_disconnect(sig, interrupt)


func interrupt(..._a):
  if _rotating or _moving:
    target_reached.emit({"interrupted": true, "reason": "external"})
  reset()
  _interrupted = true


func setup(context: GameObjectContext, data: GameObjectData):
  if _context and _context.turn_agent:
    Signals.safe_disconnect(_context.turn_agent.turn_finished, reset)
  if _context and _context.navigation_agent:
    Signals.safe_disconnect(_context.navigation_agent.velocity_computed, _on_velocity_computed)

  _context = context
  assert(_context)
  assert(_context.turn_agent)
  assert(_context.navigation_agent)

  reset()
  Signals.safe_connect(_context.turn_agent.turn_finished, reset)
  Signals.safe_connect(_context.navigation_agent.velocity_computed, _on_velocity_computed)

  if data:
    angular_speed = data.angular_speed
    speed = data.speed


func reset():
  if not _context or not _context.host:
    return
  var host := _context.host as GameObject
  _navigation_target = host.position
  _next_target = host.position
  _moving = false
  host.velocity = Vector3.ZERO
  host.angular_speed = 0.0
  _rotation_offset = 0.0
  _rotating = false
  _facing = false
  _interrupted = false


func move_to_point(target: Vector3, max_distance: float = INF, check_traversable := true):
  await NavigationManager.wait_for_map_sync()
  if not _context:
    target_reached.emit({"interrupted": true, "reason": "missing_context"})
    return
  if not _context.host or not is_instance_valid(_context.host):
    target_reached.emit({"interrupted": true, "reason": "missing_host"})
    return
  var nav_agent := _context.navigation_agent
  if not nav_agent or not is_instance_valid(nav_agent):
    target_reached.emit({"interrupted": true, "reason": "missing_navigation_agent"})
    return
  if not nav_agent.get_parent() or not nav_agent.is_inside_tree():
    target_reached.emit({"interrupted": true, "reason": "detached_navigation_agent"})
    return

  if check_traversable and not await NavigationManager.is_traversable_point(target):
    target_reached.emit({"interrupted": true, "reason": "not_traversable"})
    return

  if _moving:
    _moving = false
    target_reached.emit({"interrupted": true, "reason": "new_move_scheduled"})

  _interrupted = false
  nav_agent.avoidance_enabled = not _context.turn_agent.encounter
  target = NavigationManager.find_point_on_map(target)

  nav_agent.target_position = target
  _next_target = nav_agent.get_next_path_position()

  var path = nav_agent.get_current_navigation_path()
  var trimmed_path = Math.trim_path(path, max_distance)
  if trimmed_path.is_empty():
    target_reached.emit({"interrupted": true, "reason": "no_path"})
    return
  nav_agent.target_position = trimmed_path[-1]
  _next_target = nav_agent.get_next_path_position()

  _navigation_target = trimmed_path[-1]
  var host := _context.host as GameObject

  if Math.horizontal_distance(host.position, _navigation_target) < nav_agent.path_desired_distance:
    _next_target = _navigation_target
  _moving = true


func move_to_distance(
  target_pos: Vector3, min_distance: float, search_radius: float, dry_run := false
) -> Vector3:
  var move_pos = await NavigationManager.find_closest_adjacent_point(
    _context.host.position, target_pos, min_distance, search_radius
  )
  if dry_run or move_pos == Vector3.INF:
    return move_pos
  var max_distance := _context.turn_agent.get_max_distance()
  move_to_point(move_pos, max_distance, false)
  return move_pos


func face_toward(target: Vector3, delta: float) -> void:
  if not _context or not _context.host or delta <= 0.0:
    return
  var host := _context.host as GameObject
  var pos = host.position
  var rot = host.rotation

  var target_pos = Vector3(target.x, pos.y, target.z)
  var to_target = -(target_pos - pos).normalized()
  var target_angle = atan2(to_target.x, to_target.z)
  var angle_diff = wrapf(target_angle - rot.y, -PI, PI)

  if _facing:
    if abs(angle_diff) < FACE_DEADZONE_EXIT:
      _facing = false
  elif abs(angle_diff) >= FACE_DEADZONE_ENTER:
    _facing = true

  if not _facing:
    host.angular_speed = 0.0
    return

  var smoothing = 1.0 - exp(-FACE_SMOOTHING * delta)
  var step = clamp(angle_diff * smoothing, -angular_speed * delta, angular_speed * delta)
  host.angular_speed = step
  host.rotation.y = wrapf(rot.y + step, -PI, PI)


func look_at_point(target: Vector3) -> bool:
  if not _context or not _context.host:
    return false
  _interrupted = false
  var host := _context.host as GameObject
  var pos = host.position
  var rot = host.rotation

  var target_pos = Vector3(target.x, pos.y, target.z)
  var to_target = -(target_pos - pos).normalized()
  var target_angle = atan2(to_target.x, to_target.z)
  var angle_diff = wrapf(target_angle - rot.y, -PI, PI)

  if abs(angle_diff) > 0.01:
    _rotation_offset = angle_diff
    _rotating = true
    return true
  return false


func rotate_to(delta: float):
  if not _context or not _context.host:
    return
  var host := _context.host as GameObject
  if abs(_rotation_offset) < 0.1:
    _rotating = false
    _rotation_offset = 0.0
    host.angular_speed = 0.0
    _interrupted = false
    target_reached.emit({"interrupted": false})
    return
  host.angular_speed = clamp(
    _rotation_offset,
    -angular_speed * delta,
    angular_speed * delta,
  )
  _rotation_offset -= host.angular_speed
  host.rotation.y += host.angular_speed


func move(delta: float):
  if not _context or not _context.host:
    return
  var host := _context.host as GameObject
  var pos = host.position
  var rot = host.rotation

  # Check if we reached final target and finalize
  if Math.horizontal_distance(pos, _navigation_target) < 0.05:
    # Reset owner properties
    host.velocity = Vector3.ZERO
    host.angular_speed = 0

    _moving = false
    _interrupted = false
    target_reached.emit({"interrupted": false})
    return

  # Check if we reached waypoint and advance if so
  if Math.horizontal_distance(pos, _next_target) < _context.navigation_agent.path_desired_distance:
    if (
      Math.horizontal_distance(_next_target, _navigation_target)
      > _context.navigation_agent.path_desired_distance
    ):
      _next_target = _context.navigation_agent.get_next_path_position()
    else:
      _next_target = _navigation_target

  # Calculate angle to target position
  var target_pos = Vector3(_next_target.x, pos.y, _next_target.z)
  var to_target = -(target_pos - pos).normalized()
  var target_angle = atan2(to_target.x, to_target.z)
  var angle_diff = wrapf(target_angle - rot.y, -PI, PI)

  # Update rotation if it is needed
  if abs(angle_diff) > 0.01:
    host.angular_speed = clamp(
      angle_diff,
      -angular_speed * delta,
      angular_speed * delta,
    )
    rot.y += host.angular_speed

  # Update horizontal velocity
  var velocity = Vector3.ZERO
  if abs(angle_diff) < 0.5:
    var direction := Vector3.FORWARD.rotated(Vector3.UP, rot.y)
    velocity = direction * speed

  # Update vertical velocity (GRAVITY)
  if not host.is_on_floor():
    velocity.y -= 10.0 * delta

  # Move parent
  host.rotation = rot
  # Bypass avoidance for the final approach: when within path_desired_distance
  # the NavigationAgent considers navigation finished and returns zero safe
  # velocity regardless of input, so the actor would never move.
  var near_target = (
    Math.horizontal_distance(pos, _navigation_target)
    < _context.navigation_agent.path_desired_distance
  )
  if _context.navigation_agent.avoidance_enabled and not near_target:
    _context.navigation_agent.velocity = velocity
    host.velocity = _safe_velocity
    _safe_velocity = velocity
  else:
    host.velocity = velocity
  host.move_and_slide()
  if host.position != pos:
    character_moved.emit(pos, host.position)


func _on_velocity_computed(safe_velocity: Vector3) -> void:
  _safe_velocity = safe_velocity


func _ready():
  target_reached.connect(Signals.log_emission.bind(owner, "target_reached"))


func _physics_process(delta: float) -> void:
  if _interrupted:
    if _rotating or _moving:
      target_reached.emit({"interrupted": true, "reason": "external"})
    reset()
    return
  if _rotating:
    rotate_to(delta)
    return
  if _moving:
    move(delta)
  elif _context and _context.navigation_agent and _context.navigation_agent.avoidance_enabled:
    _context.navigation_agent.velocity = Vector3.ZERO
