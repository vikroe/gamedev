class_name GuideHandler extends Node3D

@onready var action_curve = $ActionCurve
@onready var inaccessible_path = $InaccessiblePath
@onready var reachable_path = $PathGuide


func reset_guides():
  reachable_path.hide()
  inaccessible_path.hide()
  action_curve.hide()


func handle_guides(
  character: GameObject, interaction: InteractionResult, nav_point: Vector3
) -> void:
  reset_guides()
  if not character or not interaction:
    return
  match interaction.type:
    InteractionResult.Type.ABILITY:
      var can_cast = (
        character
        . can_cast_ability(
          interaction.ability_id,
          interaction.ability_target,
          interaction.target_position,
          true,
        )
      )
      if can_cast:
        var material = action_curve.material as ShaderMaterial
        material.set_shader_parameter("tint_color", Color.BLUE)
        action_curve.curve = (
          character
          . get_ability_guide(
            character.origin,
            interaction.target_position,
            interaction.ability_id,
          )
        )
        action_curve.show()
    _:
      var turn_agent = character.turn_agent
      if turn_agent.acting or not turn_agent.encounter:
        _update_navigation_guide(character, nav_point)


func _update_navigation_guide(character: GameObject, nav_point: Vector3):
  if nav_point == Vector3.INF:
    return
  var char_origin = character.position
  var distance = character.turn_agent.get_distance()
  var target = NavigationManager.find_point_on_map(nav_point)
  var path = NavigationManager.map_get_path(char_origin, target)
  if distance < 0.1:
    distance = 0
  var processed_path = Math.split_path_by_distance(path, distance)
  reachable_path.points = processed_path[0]
  reachable_path.show()
  inaccessible_path.points = processed_path[1]
  inaccessible_path.show()
