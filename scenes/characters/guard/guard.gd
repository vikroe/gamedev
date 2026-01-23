class_name Guard extends Character

@onready var debug_point: DebugPoint = $DebugPoint

# This will be implemented for when the guard is out of combat
@export var patrol_path: Path3D = null
@export var max_fire_distance := 10.0

func _ready():
  super._ready()

  if behavior and behavior is GuardBehavior:
    turn_agent.turn_started.connect(behavior.combat_behaviour)
    behavior.ability_caster = ability_caster
    behavior.turn_agent = turn_agent
    behavior.navigator = navigator
    behavior.navigation_agent = navigation_agent