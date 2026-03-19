class_name Bin extends StaticBody3D

@export var inventory: Inventory
@export var health: Health
@export var collider: CollisionShape3D
@export var obstacle: NavigationObstacle3D

var _context: GameObjectContext


func _ready():
  _populate_context()
  if health and is_instance_valid(health):
    _context.health.setup(_context)
  if inventory and is_instance_valid(inventory):
    _context.inventory.setup(_context)
  if obstacle and is_instance_valid(obstacle):
    NavigationManager.register_permanent_obstacle(obstacle)
    tree_exiting.connect(NavigationManager.unregister_permanent_obstacle.bind(obstacle))


func _populate_context():
  _context = GameObjectContext.new()
  _context.health = health
  _context.inventory = inventory
  _context.collider = collider
  _context.obstacle = obstacle


func open():
  print("[BIN]: Bin opened!")
