extends GutTest

const TurnManagerScript = preload("res://game/combat/managers/turn_manager.gd")
const TurnAgentScript = preload(
  "res://game/actors/components/game_object/combat/turn_agents/turn_agent.gd"
)


class TestTurnAgent:
  extends TurnAgentScript

  var initiative := 0
  var nav_obstacle: NavigationObstacle3D = null
  var joined := false
  var acted_count := 0

  func calculate_initiative(offset: int):
    return initiative + offset

  func join_encounter(turn_manager: TurnManager) -> bool:
    joined = true
    encounter = turn_manager
    return true

  func leave_encounter():
    joined = false
    encounter = null

  func act():
    acted_count += 1

  func get_navigation_obstacle() -> NavigationObstacle3D:
    if nav_obstacle and is_instance_valid(nav_obstacle):
      return nav_obstacle
    return null


class TestTurnManager:
  extends TurnManagerScript

  var trigger_count := 0
  var last_triggered: TurnAgent = null

  func trigger_current_actor():
    trigger_count += 1
    last_triggered = actors[current_index]
    last_triggered.act()


var _manager: TestTurnManager
var _spawned_agents: Array[TestTurnAgent] = []


func before_each() -> void:
  _manager = TestTurnManager.new()
  _manager.name = "TurnManagerUnderTest"
  add_child(_manager)
  _spawned_agents = []


func after_each() -> void:
  for agent in _spawned_agents:
    if is_instance_valid(agent):
      agent.free()
  _spawned_agents.clear()
  if is_instance_valid(_manager):
    _manager.free()


func _spawn_agent(agent_name: String, initiative: int, with_obstacle: bool) -> TestTurnAgent:
  var agent := TestTurnAgent.new()
  agent.name = agent_name
  agent.initiative = initiative
  if with_obstacle:
    agent.nav_obstacle = NavigationObstacle3D.new()
    agent.add_child(agent.nav_obstacle)
  add_child(agent)
  _spawned_agents.append(agent)
  return agent


func test_start_encounter_adds_turn_takers_and_triggers_first_actor() -> void:
  var slow := _spawn_agent("slow", 5, false)
  var fast := _spawn_agent("fast", 20, true)
  var mid := _spawn_agent("mid", 10, true)

  await wait_process_frames(1)
  _manager.start_encounter(slow, false)

  assert_eq(_manager.actors.size(), 3)
  assert_true(slow.joined)
  assert_true(mid.joined)
  assert_true(fast.joined)
  assert_eq(_manager.trigger_count, 1)
  assert_eq(_manager.current_index, 0)
  assert_eq(_manager.last_triggered, fast)
  assert_eq(fast.acted_count, 1)


func test_collect_navigation_obstacles_excludes_actor_and_skips_missing_obstacles() -> void:
  var high := _spawn_agent("high", 20, true)
  var mid := _spawn_agent("mid", 10, false)
  var low := _spawn_agent("low", 5, true)

  _manager.add_actor(high)
  _manager.add_actor(mid)
  _manager.add_actor(low)

  var obstacles := _manager._collect_navigation_obstacles(high)

  assert_eq(obstacles.size(), 1)
  assert_eq(obstacles[0], low.nav_obstacle)
