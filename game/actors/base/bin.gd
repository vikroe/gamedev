class_name Bin extends StaticBody3D

signal bin_opened
signal bin_closed

@export var inventory: Inventory
@export var health: Health
@export var collider: CollisionShape3D
@export var obstacle: NavigationObstacle3D

var opened := false

var _context: GameObjectContext


func _enter_tree():
  add_to_group("bins")


func _ready():
  _populate_context()
  if health and is_instance_valid(health):
    _context.health.setup(_context)
  if inventory and is_instance_valid(inventory):
    _context.inventory.setup(_context)
  if obstacle and is_instance_valid(obstacle):
    NavigationManager.register_permanent_obstacle(obstacle)
    tree_exiting.connect(NavigationManager.unregister_permanent_obstacle.bind(obstacle))


func check_in(world: World):
  if not world or not is_instance_valid(world):
    return
  if world.gui and is_instance_valid(world.gui):
    world.gui.register_dialog_opener(
      bin_opened, bin_closed, self, DialogLayer.ContextType.INVENTORY
    )


func _populate_context():
  _context = GameObjectContext.new()
  _context.health = health
  _context.inventory = inventory
  _context.collider = collider
  _context.obstacle = obstacle


func interact():
  match opened:
    true:
      close()
    false:
      open()


func open():
  print("[BIN]: Bin opened!")
  opened = true
  bin_opened.emit()


func close():
  print("[BIN]: Bin closed!")
  opened = false
  bin_closed.emit()
