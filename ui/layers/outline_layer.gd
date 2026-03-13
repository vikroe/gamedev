class_name OutlineLayer extends CanvasLayer

@onready var outline_overlay = $OutlineOverlay


func set_outline_mask_texture(mask_texture: Texture2D) -> void:
  if not outline_overlay:
    return
  var shader_material = outline_overlay.material as ShaderMaterial
  if shader_material:
    shader_material.set_shader_parameter("mask_texture", mask_texture)


func on_highlighter_color_change(color: Color) -> void:
  if not outline_overlay:
    return
  var shader_material = outline_overlay.material as ShaderMaterial
  if shader_material:
    shader_material.set_shader_parameter("outline_color", color)
