class_name Guard extends GameObject

# This will be implemented for when the guard is out of combat
@export var patrol_waypoints: Node3D
@export var max_fire_distance := 10.0

@onready var debug_point: DebugPoint = $DebugPoint
@onready var vision_area: VisionArea = $VisionArea


func _ready():
  super._ready()

  var guard_behavior := behavior as GuardBehavior
  if guard_behavior:
    guard_behavior.setup_guard(vision_area, patrol_waypoints)

    if turn_agent and not turn_agent.turn_started.is_connected(guard_behavior.combat_behavior):
      turn_agent.turn_started.connect(guard_behavior.combat_behavior)


func check_in(world: World):
  super.check_in(world)
  var guard_behavior := behavior as GuardBehavior
  if guard_behavior and turn_agent and not turn_agent.encounter:
    guard_behavior.start_idle()
