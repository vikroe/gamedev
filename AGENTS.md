This file provides guidance to Claude Code (claude.ai/code) and other agents when working with code in this repository.

## Commands

### Godot CLI
- `godot` — default Godot installation
- `godot_console` — console executable (preferred, shows output)

Run the project headlessly:
```
godot_console --headless --path . --quit-after 300
```

Validate scripts after edits (forces a project-wide parse; surfaces errors the running editor would only catch on focus):
```
godot_console --headless --path . --quit-after 1
```
Use this when the IDE's GDScript diagnostics look stale after a `.gd` edit — running editor only reloads scripts when its window regains focus, so headless is the reliable way to confirm a change parses cleanly.

Run tests (GUT framework):
```
godot_console -d -s addons/gut/gut_cmdln.gd -gconfig='./test/gutconf.json' -gexit
```

### Code Quality
Run before submitting any code:
```
gdlint .
gdformat .
```

## General Notes
- Never hallucinate. Use Godot stable documentation to verify API usage.
- If asked to look at files from `addons/`, ask for confirmation first.
- When working on a task, create a checklist of tasks and follow it.

## Architecture

### Main Scene & Entry Point
Main scene: `game/world/levels/world.tscn`. The world script (`world.gd`) handles navigation init, character spawning, encounter lifecycle, and binds components together. Tracks game objects via the `"GameObjects"` group and calls `check_in()` on new objects.

### Autoloads (Singletons)

**autoload/globals/**
- **`Globals`** (`globals.gd`) — Central enum definitions: `Faction` (PLAYERS, GUARDS), `ItemType`, `EquipmentSlotType` (HELMET, WEAPON, GLOVES, ARMOR, BOOTS), `AbilityTargetType` (SELF, SINGLE, ENTITY, AREA), `AbilitySourceType` (EQUIPABLE, CHARACTER, CONSUMABLE), `AbilityRole` (WEAPON_ATTACK, KIT), `ModifierTargetType` (ALL, TAG, ID), `ModifiedStat` (DIE, ROLL, ADDEND, MULTIPLIER). Also defines color constants (ENEMY_OUTLINE, FRIEND_OUTLINE, ITEM_OUTLINE).
- **`Signals`** (`signals.gd`) — `safe_connect()`, `safe_disconnect()`, `was_interrupted()`, `get_timer()`
- **`Math`** (`math.gd`) — `horizontal()`, `horizontal_distance()`, `die_roll()`, `trim_path()`, `split_path_by_distance()`

**autoload/managers/**
- **`NavigationManager`** (`navigation_manager.gd`) — Maintains two navigation maps: `current_map` (with obstacles) and `clean_map` (without). Key methods: `setup_navigation_manager(regions)`, `rebake_with_obstacles(obstacles)`, `wait_for_map_sync()`, `is_traversable_point()`, `find_point_on_map()`
- **`SaveManager`** (`save_manager.gd`) — State persistence via guid-keyed `saveable_db`. Lifecycle enum: PRESENT, DESTROYED, CORPSE. Methods: `register_object()`, `save_world()`, `load_world()`. Saves to `user://autosave.save`.
- **`Highlighter`** (`highlighter.gd`) — Outline rendering via layer mask 20. Tracks `outlined_object`, selects color by type (item/friend/enemy). Signal: `color_changed`.

### Actor System
All entities inherit from **`GameObject`** (`game/actors/base/game_object.gd`, extends `CharacterBody3D`).

**Component injection pattern:** Each component is an `@export` field on `GameObject`. In `_ready()`, a `GameObjectContext` (`game/actors/context/game_object_context.gd`) is built and passed to each component via `setup(context)`. Components access siblings through the context without tight coupling.

**Exported fields on GameObject:**
- Components: `navigation_agent`, `turn_agent`, `navigator`, `obstacle`, `collider`, `health`, `animator`, `character_rig`, `equipment_manager`, `inventory`, `ability_caster`, `behavior`
- Data: `attack_string_id` (default attack ability ID), `faction`, `guid` (save system key), `origin_offset` (Y offset for targeting)

Key components (all in `game/actors/components/game_object/`):

**Combat (`combat/`)**
- **`TurnAgent`** (`turn_agents/`) — Turn participation, initiative (`calculate_initiative()`: 1d20 + base + offset), movement distance tracking (`max_distance`, `current_distance`). Signals: `turn_started`, `action_finished`, `distance_travelled`, `max_distance_reached`
- **`AbilityCaster`** (`ability_caster/`) — Executes abilities; maintains `cached_abilities` (Dictionary[String, AbilityEntry]) from registered sources (equipment, consumables, unarmed). `cast_ability(id, target, target_pos)` interrupts movement, looks at target, collects modifiers, plays animation, spawns projectile or applies effects. Signals: `cache_updated`, `ability_cast`
- **`Behavior`** (`behavior/`) — Abstract base for AI decision-making. Subclasses implement `idle_behavior()`, `combat_behavior()`, `_on_health_change()`. Provides `_get_enemies()`. Signal: `combat_initiated` connects to `turn_manager.start_encounter()`

**Navigation (`navigation/`)**
- **`Navigator`** (`navigator/`) — Wraps `NavigationAgent3D`. `move_to_point(target, max_distance, check_traversable)` for async movement with path validation/trimming. `look_at_point(target)` for async rotation. `interrupt()` to stop. Signals: `character_moved`, `target_reached`

**Character Sheet (`character_sheet/`)**
- **`Health`** (`health/`) — `max_health`, `current_health`, `update_health(change)`. Death at 0 via `_die()`. Signals: `dies`, `health_changed`. Save/load support.

**Inventory (`inventory/`)**
- **`EquipmentManager`** (`equipment_manager/`) — Manages `equipment_data` (Dictionary[EquipmentSlotType, EquipableData]) and `equipment_nodes` (visual instances). `equip()`, `get_attack_ability()`, `get_equipment_abilities()`. Signal: `equipment_updated`
- **`Inventory`** (`inventory/`) — Manages `items` (Dictionary[int, ItemData]) and `item_stacks`. `insert_item_node()` for pickup, `get_consumable_abilities()`. Handles stacking and `carry_capacity`. Signal: `inventory_updated`

**Animation (`animation/`)**
- **`Animator`** (`animator/`) — Async animation via `AnimationTree`. `one_shot_await(animation_name)`, `one_shot_playing()`, `wait_for_one_shot()`. Uses `Awaiter` for multi-signal coordination. Signal: `marker_reached`
- **`CharacterRig`** (`character_rig/`) — Equipment attachment points via `equipment_slots` (Dictionary[EquipmentSlotType, BoneAttachment3D])

**Visual (`visual/`)**
- **`CurveRenderer`** — Visualizes ability trajectories
- **`DebugPoint`** — Debug visualization for navigation

### Actor Types
- **Player** (`game/actors/player/`) — `player_character.tscn`. Player-controlled, no custom behavior script.
- **Guard** (`game/actors/guard/`) — `guard.gd` extends GameObject with `patrol_waypoints`, `vision_area` (VisionArea3D for detection), `debug_point`. `guard_behavior.gd` extends Behavior: patrols waypoints when idle, chases and attacks enemies in combat. `vision_area.gd` triggers combat on player detection.

### Turn-Based Combat
**`TurnManager`** (`game/combat/managers/turn_manager.gd`) orchestrates combat:
1. `start_encounter()` — collects nodes in `"TurnTaker"` group, sorts by initiative, rebakes nav
2. `trigger_current_actor()` — calls current actor's `act()`
3. `current_actor_did_action()` — advances turn, rebakes nav (without current actor's obstacle)
4. `_check_end_conditions()` — encounter ends when only one faction remains
5. `end_encounter()` — clears actors, restores full nav mesh

Signal: `queue_updated` (emitted when actor list changes)

### Ability System
- **`Ability`** resource (`game/combat/abilities/ability.gd`) — `role`, `target_type`, `icon`, `name`, `max_distance`, `projectile` (ProjectileData), `effects` (Array[ActionEffect]), `animation` (StringName)
- **Registry pattern:** `ability_registry.tres` maps string IDs to Ability resources; accessed via `ABILITIES.get_uid(id)` / `ABILITIES.load_entry(id)`. Same pattern for projectiles and items.
- **Effects** (`game/combat/abilities/effects/`):
  - **`ActionEffect`** — abstract base with die roll mechanics (`die`, `rolls`, `offset`), `modified_die_roll(modifiers)`. Subclasses implement `_get_id()` and `apply(origin, target, target_pos, modifiers)`.
  - **`DamageEffect`** (`damage/`) — applies damage
  - **`HealEffect`** (`heal/`) — applies healing
- **Modifier system** (`game/combat/abilities/modifiers/`): `AbilityModifier` modifies effect stats by `type` (DIE, ROLL, ADDEND, MULTIPLIER) and `value`
- **Projectiles** (`game/combat/abilities/projectiles/`): `ProjectileData` resource, `Projectile` runtime node traveling along `Curve3D` from caster to target. `projectile_registry.tres` lists types.

### Inventory & Items
Located in `game/inventory/`:
- **`ItemData`** (`item_data.gd`) — Base resource: `type`, `name`, `icon`, `scene`, `base_value`, `weight`, `max_stack_size`, `consume_ability`, `ability_string_ids`, `modifiers`
- **`EquipableData`** (`equipable_data.gd`) — Extends ItemData: `attack_ability_string_id`, `accepted_slots`
- **`Item`** (`item.gd`) — Runtime node (extends RigidBody3D): droppable/pickupable world objects, loads data from `_data_path`
- **`item_registry.tres`** — Maps item IDs to ItemData resources

### Input Flow
1. Player clicks world position (LMB) — `PlayerController` (`game/world/player_controller/player.gd`) fires `_get_ray_hit()` and emits `world_click(pos, collider, action)`
2. `PlayerController` tracks `current_character`, `selected_action` (from hotbar), `hovered_object`
3. Routes to `current_character._on_player_world_click(pos, col, action)`
4. If ability selected -> cast if valid; else -> move or pick up item
5. Signals: `world_click`, `new_hover`, `character_changed`

### UI System
Root: **`GUI`** (`ui/gui.gd`) — Manages layers: HUDLayer, DialogLayer, WorldTextLayer, OutlineLayer. Initialized via `setup(player_controller, turn_manager, mask_texture)`.

**HUD Layer** (`ui/layers/hud_layer.gd`) — Contains: TurnGUI, ActionBar, EnemyGUI, TurnQueue

**Combat UI (`ui/combat/`)**
- **`ActionBar`** (`action_bar.gd`) — Hotbar synced to character's cached abilities. Emits `action_selected(AbilityEntry)` on button click.
- **`TurnGUI`** (`turn_gui.gd`) — Character health bar and name display
- **`EnemyGUI`** (`enemy_gui.gd`) — Enemy targeting reticle on hover
- **`TurnQueue`** (`turn_queue/`) — Initiative queue display showing current and upcoming actors

**Inventory UI (`ui/inventory/`)**
- **`EquipmentCanvas`** (`equipment_canvas/`) — Equipment slot display with drag-drop
- **`InventoryCanvas`** (`inventory_canvas/`) — Item grid with drag-drop
- **`InventoryCard`** — Item details tooltip

**Common UI (`ui/common/`)**
- **`ActionButton`** — Hotbar button with icon/cooldown
- **`ExtendedProgressBar`** — Health/resource bar

**Drag & Drop (`ui/drag_and_drop/`)**
- **`Draggable`** — Makes UI draggable; `snap_to_origin` for return behavior. Signal: `dropped(mouse_position)`
- **`DragSlot`** — Accepts dropped items
- **`DragData`** — Drag operation payload

**Other Layers**
- **WorldTextLayer** (`ui/layers/world_text_layer.gd`) — Floating damage/healing numbers, hover tooltips
- **OutlineLayer** (`ui/layers/outline_layer.gd`) — Renders object outlines via mask texture

### Camera
**`CameraController`** (`game/world/camera/camera_controller.gd`) — Includes `OutlineMaskCamera` rendering mask layer 20 for outline post-processing.

### Save/Load Pattern
Objects implement `get_save_data() -> Dictionary` and `load_save_data(data: Dictionary)`. `SaveManager` identifies objects by `guid` (StringName on `GameObject`). TurnManager, Health, and GameObjects persist state.

### Shared Utilities
- **`Awaiter`** (`game/shared/awaiter.gd`) — Coordinates multiple signals with configurable threshold, timeout, and filters (callable, dictionary key-value, direct equality). Used for animation and navigation completion awaiting. Signal: `done` with result dictionary.

### Global Groups
Configured in `project.godot`:
- `"TurnTaker"` — Entities participating in turn-based combat
- `"Obstacle"` — Navigation obstacles
- `"Navigator"` — Entities with navigation
- `"GameObjects"` — All main entities

### Tests
- Framework: GUT (config: `test/gutconf.json`)
- Test files: `test/unit/test_*.gd`, `test/integration/test_*.gd`
- Pattern: `test_*.gd`

### Code Organization
```
game/
  actors/
    base/              # GameObject base class
    context/           # GameObjectContext
    components/game_object/
      combat/          # TurnAgent, AbilityCaster, Behavior
      navigation/      # Navigator
      character_sheet/  # Health
      inventory/       # EquipmentManager, Inventory
      animation/       # Animator, CharacterRig
      visual/          # CurveRenderer, DebugPoint
    player/            # Player character scene/scripts
    guard/             # Guard actor, behavior, vision
  combat/
    abilities/         # Ability resource, effects, modifiers, projectiles, registry
    managers/          # TurnManager
  inventory/           # ItemData, EquipableData, Item, item registry
  world/
    levels/            # World scene
    camera/            # Camera controller
    player_controller/ # PlayerController input handling
  shared/              # Awaiter and other utilities
ui/
  layers/              # HUD, Dialog, WorldText, Outline layers
  combat/              # ActionBar, TurnGUI, EnemyGUI, TurnQueue
  inventory/           # EquipmentCanvas, InventoryCanvas, InventoryCard
  common/              # ActionButton, ExtendedProgressBar
  drag_and_drop/       # Draggable, DragSlot, DragData
autoload/
  globals/             # Globals, Signals, Math
  managers/            # NavigationManager, SaveManager, Highlighter
test/
  unit/                # Unit tests
  integration/         # Integration tests
addons/
  gut/                 # GUT testing framework
  yard/                # Yard addon
```
