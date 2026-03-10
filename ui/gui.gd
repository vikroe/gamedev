class_name GUI extends Control

var registry: Dictionary[String, Node] = {}

@onready var inventory_scene := preload("res://ui/inventory/inventory_card.tscn")
@onready var player: PlayerController = get_node("../Player")
@onready var outline_overlay = $OutlineOverlay


func _unhandled_input(event: InputEvent) -> void:
  if event.is_action_pressed("inventory"):
    if not _close_menu("inventory"):
      if not player or not player.current_character:
        return
      var inventory := inventory_scene.instantiate() as InventoryCard
      add_child(inventory)
      inventory.close_button.button_up.connect(_close_menu.bind("inventory"))
      inventory.character = player.current_character
      Signals.safe_connect(player.character_changed, inventory.set_character)
      registry.set("inventory", inventory)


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


func _close_menu(identifier: String):
  if registry.has(identifier):
    var menu = registry[identifier]
    if menu is InventoryCard and is_instance_valid(menu) and player:
      Signals.safe_disconnect(player.character_changed, menu.set_character)
    if is_instance_valid(menu):
      menu.queue_free()
    registry.erase(identifier)
    return true
  return false
