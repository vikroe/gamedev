class_name PlayerController extends CharacterBody3D

signal world_click(position: Vector3, collider: Node3D, action: AbilityEntry)
signal new_hover(object: GameObject)
signal character_changed(character: GameObject)

@export var move_speed = 10

var current_character: GameObject:
  set = _set_current_character
var selected_action: AbilityEntry:
  set = set_hotbar_action
var hovered_object: GameObject
var cached_ray_cast: Variant = [null, null]

@onready var camera := $CameraController/Path3D/PathFollow3D/Camera3D
@onready var action_curve: CurveRenderer = $ActionCurve


func _enter_tree():
  SaveManager.player = self


func _ready():
  $CameraController.camera_zoomed.connect(_on_camera_zoom)
  world_click.connect(_on_world_click)


func _set_current_character(new_character: GameObject):
  if current_character:
    if current_character.navigator:
      Signals.safe_disconnect(
        current_character.navigator.character_moved, _on_current_character_moved
      )
    Signals.safe_disconnect(current_character.tree_exited, _unset_current_character)

  current_character = new_character
  if new_character != null:
    Signals.safe_connect(new_character.tree_exited, _unset_current_character)
    if new_character.navigator:
      Signals.safe_connect(new_character.navigator.character_moved, _on_current_character_moved)
  else:
    set_hotbar_action(null)
    handle_guides(null, null)
  character_changed.emit(new_character)


func _on_world_click(pos: Vector3, col: Node3D, action: AbilityEntry) -> void:
  if not current_character:
    return
  current_character._on_player_world_click(pos, col, action)


func _on_current_character_moved(_from, _to):
  handle_guides()


func _unset_current_character():
  current_character = null


func set_hotbar_action(entry: AbilityEntry) -> void:
  if entry == null:
    selected_action = entry
    return
  if not current_character:
    return
  var turn_agent = current_character.turn_agent
  if not current_character.ability_caster.cached_abilities.has(entry.id):
    return

  if entry.action.target_type == Globals.AbilityTargetType.SELF:
    current_character.ability_caster.cast_ability(
      entry.id,
      current_character,
      current_character.origin
    )
    return

  if turn_agent.acting or not turn_agent.encounter:
    if selected_action != entry:
      selected_action = entry


func _unhandled_input(event: InputEvent) -> void:
  var ray_hit = _get_ray_hit()
  if event is InputEventMouseMotion:
    if ray_hit[0]:
      handle_guides(ray_hit[0], ray_hit[1])
      update_outline(ray_hit[1])
    if Input.is_action_pressed("MMB"):
      rotate_y(-event.relative.x * 0.005)
  elif Input.is_action_just_pressed("LMB"):
    if ray_hit[0]:
      world_click.emit(ray_hit[0], ray_hit[1], selected_action)
      set_hotbar_action(null)
  elif Input.is_action_just_pressed("ui_cancel"):
    if selected_action:
      get_viewport().set_input_as_handled()
    selected_action = null
    if ray_hit[0]:
      handle_guides(ray_hit[0], ray_hit[1])


## Geological jokes? Limestone gets harder on contact with fire, weaker on water


func reset_guides():
  $PathGuide.hide()
  $InaccessiblePath.hide()
  action_curve.hide()


func handle_guides(
  ray_position = cached_ray_cast[0],
  ray_collider = cached_ray_cast[1],
):
  reset_guides()
  if not current_character or not ray_position:
    return
  var turn_agent = current_character.turn_agent
  var ability_caster := current_character.ability_caster
  if selected_action and ability_caster.cached_abilities.has(selected_action.id):
    var target: GameObject = null if ray_collider is not GameObject else ray_collider
    var can_cast = ability_caster.can_cast(selected_action.id, target, ray_position)
    var material = action_curve.material as ShaderMaterial
    if can_cast:
      material.set_shader_parameter("tint_color", Color.BLUE)
      action_curve.curve = (
        ability_caster
        . get_guide(
          current_character.origin,
          ray_position,
        )
      )
      action_curve.show()
    return
  if turn_agent.acting or not turn_agent.encounter:
    _update_navigation_guide(ray_position)


func _update_navigation_guide(ray_position):
  var origin = current_character.position
  var distance = current_character.turn_agent.get_distance()
  if ray_position and await NavigationManager.is_traversable_point(ray_position):
    var target = NavigationManager.find_point_on_map(ray_position)
    var path = NavigationManager.map_get_path(origin, target)
    if distance < 0.1:
      distance = 0
    var processed_path = Math.split_path_by_distance(path, distance)
    $PathGuide.points = processed_path[0]
    $PathGuide.show()
    $InaccessiblePath.points = processed_path[1]
    $InaccessiblePath.show()


func update_outline(ray_collider: Node3D) -> void:
  var object = ray_collider if ray_collider is GameObject else null
  if hovered_object != object:
    new_hover.emit(object)
    hovered_object = object


func _on_camera_zoom():
  var ray_hit = _get_ray_hit()
  if ray_hit[0]:
    handle_guides(ray_hit[0], ray_hit[1])


# TODO: FIX ME!
# new_hover.connect(Highlighter._set_outlined_object)


func _physics_process(_delta: float) -> void:
  var input_x = Input.get_axis("Left", "Right")
  var input_z = Input.get_axis("Up", "Down")
  var direction = Vector3(input_x, 0, input_z).rotated(Vector3.UP, rotation.y)
  if direction != Vector3.ZERO:
    var ray_hit = _get_ray_hit()
    if ray_hit[0]:
      handle_guides(ray_hit[0], ray_hit[1])
  velocity = direction * move_speed
  move_and_slide()


func _get_ray_hit() -> Array:
  var mouse_position = camera.get_viewport().get_mouse_position()
  var from = camera.project_ray_origin(mouse_position)
  var to = from + camera.project_ray_normal(mouse_position) * 1000

  var ray_query = PhysicsRayQueryParameters3D.create(from, to)
  var result = get_world_3d().direct_space_state.intersect_ray(ray_query)
  if result and result.has("position"):
    cached_ray_cast = [result.position, result.collider]
  else:
    cached_ray_cast = [null, null]
  return cached_ray_cast


#region save_utils
func get_save_data() -> Dictionary:
  var character_guid = ""
  if current_character:
    character_guid = current_character.guid
  return {"transform": transform, "current_character": character_guid}


func load_save_data(data: Dictionary):
  transform = data.get("transform", transform)
  var character_guid = data.get("current_character", "")
  if SaveManager.saveable_db.has(character_guid):
    current_character = SaveManager.saveable_db[character_guid]
  else:
    current_character = null
#endregion
