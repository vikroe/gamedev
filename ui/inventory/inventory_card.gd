class_name InventoryCard extends Draggable

var character: GameObject = null:
  set = set_character

@onready var close_button: Button = $Background/Margins/OuterContainer/Header/CloseButton
@onready var _inventory_canvas = $Background/Margins/OuterContainer/Content/InventoryCanvas
@onready var _equipment_canvas = $Background/Margins/OuterContainer/Content/EquipmentCanvas


func setup(new_character: GameObject, preview_layer: DragPreviewLayer) -> void:
  _inventory_canvas.drag_preview_layer = preview_layer
  _equipment_canvas.drag_preview_layer = preview_layer
  set_character(new_character)


func set_character(new_character: GameObject):
  character = new_character
  if not character:
    _inventory_canvas.inventory = null
    _equipment_canvas.equipment_manager = null
    hide()
    return
  show()

  _inventory_canvas.inventory = character.inventory
  _equipment_canvas.equipment_manager = character.equipment_manager
