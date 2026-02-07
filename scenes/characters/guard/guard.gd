class_name Guard extends Character

@onready var debug_point: DebugPoint = $DebugPoint
@onready var vision_area: VisionArea = $VisionArea

# This will be implemented for when the guard is out of combat
@export var patrol_waypoints: Node3D
@export var max_fire_distance := 10.0

func _ready():
  super._ready()

  if behavior and behavior is GuardBehavior:
    turn_agent.turn_started.connect(behavior.combat_behavior)
    behavior.waypoints = patrol_waypoints
    behavior.ability_caster = ability_caster
    behavior.turn_agent = turn_agent
    behavior.navigator = navigator
    behavior.navigation_agent = navigation_agent
    behavior.vision_area = vision_area
