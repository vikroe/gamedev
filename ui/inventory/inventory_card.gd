class_name InventoryCard extends Draggable

var character: GameObject = null:
  set = set_character

@onready var close_button: Button = $Background/Margins/OuterContainer/NavBar/CloseButton
@onready var _inventory_canvas = $Background/Margins/OuterContainer/Content/InventoryCanvas
@onready var _equipment_canvas = $Background/Margins/OuterContainer/Content/EquipmentCanvas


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


func _notification(notification_type: int):
  match notification_type:
    NOTIFICATION_DRAG_BEGIN:
      print("Drag started")
    NOTIFICATION_DRAG_END:
      print("Drag ended")
