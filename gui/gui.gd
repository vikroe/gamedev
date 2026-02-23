class_name GUI extends Control

var registry: Dictionary[String, Node] = {}

@onready var inventory_scene := preload("res://gui/inventory_card/inventory_card.tscn")
@onready var player: PlayerController = get_node("../Player")


func _unhandled_input(event: InputEvent) -> void:
  if event.is_action_pressed("inventory"):
    if not _close_menu("inventory"):
      var inventory := inventory_scene.instantiate() as InventoryCard
      add_child(inventory)
      inventory.close_button.button_up.connect(_close_menu.bind("inventory"))
      inventory.character = player.current_character
      player.changed_character.connect(inventory.set_character)
      registry.set("inventory", inventory)


func _close_menu(identifier: String):
  if registry.has(identifier):
    if is_instance_valid(registry[identifier]):
      registry[identifier].queue_free()
    registry.erase(identifier)
    return true
  return false
