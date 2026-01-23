class_name InventoryCard extends Draggable

@onready var close_button: Button = \
  $Background/Margins/OuterContainer/NavBar/CloseButton
@onready var _inventory_canvas = \
  $Background/Margins/OuterContainer/Content/InventoryCanvas
@onready var _equipment_canvas = \
  $Background/Margins/OuterContainer/Content/EquipmentCanvas

var character: Character = null: set = set_character


func set_character(new_character: Character):
  character = new_character

  _inventory_canvas.inventory = character.inventory
  _equipment_canvas.equipment_manager = character.equipment_manager


func _notification(notification_type: int):
  match notification_type:
    NOTIFICATION_DRAG_BEGIN:
      print("Drag started")
    NOTIFICATION_DRAG_END:
      print("Drag ended")
