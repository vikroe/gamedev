class_name ContainerInventoryCard extends Draggable

var bin: Bin

@onready var close_button: Button = $Background/Margins/OuterContainer/Header/CloseButton
@onready var _inventory_canvas = $Background/Margins/OuterContainer/Content/InventoryCanvas


func setup(new_bin: Bin, preview_layer: DragPreviewLayer) -> void:
  bin = new_bin
  _inventory_canvas.drag_preview_layer = preview_layer
  if not bin:
    _inventory_canvas.inventory = null
    hide()
    return
  show()

  _inventory_canvas.inventory = bin.inventory
