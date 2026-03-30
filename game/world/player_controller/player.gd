class_name PlayerController extends CharacterBody3D

signal world_click(ray: RayCastHit, action: AbilityEntry)
signal new_hover(object: Node3D)
signal character_changed(character: GameObject)

@export var move_speed = 10

var current_character: GameObject:
  set = _set_current_character
var selected_action: AbilityEntry:
  set = set_hotbar_action
var hovered_object: Node3D
var cached_ray_cast: RayCastHit = RayCastHit.new()

var _current_interaction: InteractionResult
var _cached_nav_point: Vector3 = Vector3.INF
var _nav_query_id: int = 0

@onready var camera := $CameraController/Path3D/PathFollow3D/Camera3D
@onready var action_curve: CurveRenderer = $ActionCurve


func _enter_tree():
  SaveManager.player = self


func _ready():
  Signals.safe_connect(new_hover, Highlighter._set_outlined_object)


func _set_current_character(new_character: GameObject):
  if current_character and is_instance_valid(current_character):
    Signals.safe_disconnect(world_click, current_character.on_ability_click)
    Signals.safe_disconnect(current_character.tree_exited, _unset_current_character)
  current_character = new_character
  if new_character and is_instance_valid(new_character):
    Signals.safe_connect(new_character.tree_exited, _unset_current_character)
    Signals.safe_connect(world_click, current_character.on_ability_click)
  else:
    set_hotbar_action(null)
    _current_interaction = null
    _cached_nav_point = Vector3.INF
    reset_guides()
  character_changed.emit(new_character)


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
      entry.id, current_character, current_character.origin
    )
    return
  if turn_agent.acting or not turn_agent.encounter:
    if (
      turn_agent.encounter
      and not turn_agent.can_spend_action_points(entry.action.action_point_cost)
    ):
      return
    if selected_action != entry:
      selected_action = entry


func _unhandled_input(event: InputEvent) -> void:
  if event is InputEventMouseMotion:
    if Input.is_action_pressed("MMB"):
      rotate_y(-event.relative.x * 0.005)
  elif Input.is_action_just_pressed("LMB"):
    var ray_hit := _get_ray_hit()
    cached_ray_cast.update(ray_hit)
    if ray_hit[0] == Vector3.INF or not current_character:
      return
    if selected_action:
      world_click.emit(cached_ray_cast, selected_action)
      set_hotbar_action(null)
    else:
      var interaction := current_character.resolve_interaction(
        cached_ray_cast.collider, cached_ray_cast.position
      )
      current_character.execute_interaction(interaction)
  elif Input.is_action_just_pressed("ui_cancel"):
    if selected_action:
      get_viewport().set_input_as_handled()
    selected_action = null


func reset_guides():
  $PathGuide.hide()
  $InaccessiblePath.hide()
  action_curve.hide()


func handle_guides():
  reset_guides()
  if not current_character or not _current_interaction:
    return
  var turn_agent = current_character.turn_agent
  var ability_caster := current_character.ability_caster
  if selected_action and ability_caster.cached_abilities.has(selected_action.id):
    var target: GameObject = (
      null if _current_interaction.collider is not GameObject else _current_interaction.collider
    )
    var can_cast = ability_caster.can_cast(
      selected_action.id, target, _current_interaction.target_position
    )
    var material = action_curve.material as ShaderMaterial
    if can_cast:
      material.set_shader_parameter("tint_color", Color.BLUE)
      action_curve.curve = ability_caster.get_guide(
        current_character.origin, _current_interaction.target_position
      )
      action_curve.show()
    return
  if turn_agent.acting or not turn_agent.encounter:
    _update_navigation_guide(_cached_nav_point)


func _update_navigation_guide(nav_point: Vector3):
  if nav_point == Vector3.INF:
    return
  var char_origin = current_character.position
  var distance = current_character.turn_agent.get_distance()
  var target = NavigationManager.find_point_on_map(nav_point)
  var path = NavigationManager.map_get_path(char_origin, target)
  if distance < 0.1:
    distance = 0
  var processed_path = Math.split_path_by_distance(path, distance)
  $PathGuide.points = processed_path[0]
  $PathGuide.show()
  $InaccessiblePath.points = processed_path[1]
  $InaccessiblePath.show()


func update_outline(ray_collider: Node3D) -> void:
  var object = ray_collider
  if not object is GameObject and not object is Item and not object is Bin:
    object = null
  if hovered_object != object:
    new_hover.emit(object)
    hovered_object = object


func _physics_process(_delta: float) -> void:
  var ray_hit := _get_ray_hit()
  cached_ray_cast.update(ray_hit)

  update_outline(cached_ray_cast.collider)

  if current_character and cached_ray_cast.position != Vector3.INF:
    var new_interaction := current_character.resolve_interaction(
      cached_ray_cast.collider, cached_ray_cast.position
    )
    if _collider_changed(new_interaction):
      _current_interaction = new_interaction
      _request_nav_point(new_interaction)
    handle_guides()
  else:
    _current_interaction = null
    _cached_nav_point = Vector3.INF
    reset_guides()
  var input_x = Input.get_axis("Left", "Right")
  var input_z = Input.get_axis("Up", "Down")
  var direction = Vector3(input_x, 0, input_z).rotated(Vector3.UP, rotation.y)
  velocity = direction * move_speed
  move_and_slide()


func _collider_changed(new_interaction: InteractionResult) -> bool:
  if not _current_interaction:
    return true
  return _current_interaction.collider != new_interaction.collider


func _request_nav_point(interaction: InteractionResult) -> void:
  if not interaction.needs_nav_query:
    _cached_nav_point = interaction.nav_target
    return
  _nav_query_id += 1
  var query_id := _nav_query_id
  var result = await current_character.resolve_nav_target(interaction)
  if query_id != _nav_query_id:
    return
  _cached_nav_point = result


func _get_ray_hit() -> Array:
  var mouse_position = camera.get_viewport().get_mouse_position()
  var from = camera.project_ray_origin(mouse_position)
  var to = from + camera.project_ray_normal(mouse_position) * 1000

  var ray_query = PhysicsRayQueryParameters3D.create(from, to)
  var result = get_world_3d().direct_space_state.intersect_ray(ray_query)
  if result and result.has("position"):
    return [result.position, result.collider]
  else:
    return [Vector3.INF, null]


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
