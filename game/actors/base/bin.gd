class_name Bin extends StaticBody3D

signal bin_opened

@export var inventory: Inventory
@export var health: Health
@export var collider: CollisionShape3D
@export var obstacle: NavigationObstacle3D
@export var logging_enabled: bool = true

var _context: GameObjectContext
var _logger: GameLogger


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
    world.gui.register_dialog_opener(bin_opened, self, DialogLayer.ContextType.INVENTORY)


func _populate_context():
  _logger = GameLogger.new(name)
  _logger.enabled = logging_enabled
  _context = GameObjectContext.new()
  _context.logger = _logger
  _context.health = health
  _context.inventory = inventory
  _context.collider = collider
  _context.obstacle = obstacle


func open():
  _logger.info("Bin opened!")
  bin_opened.emit()
