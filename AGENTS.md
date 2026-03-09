This file provides guidance to Claude Code (claude.ai/code) and other agents when working with code in this repository.

## Commands

### Godot CLI
- `godot` — default Godot installation
- `godot_console` — console executable (preferred, shows output)

Run the project headlessly:
```
godot_console --headless --path . --quit-after 300
```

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
Main scene: `game/world/levels/world.tscn`. The world script handles navigation init, character spawning, and encounter lifecycle.

### Autoloads (Singletons)
- **`Globals`** (`autoload/globals/globals.gd`) — Central enum definitions: `Faction`, `ItemType`, `AbilityTarget`, `AbilityRole`, `ModifierTargetType`, `ModifiedStat`
- **`Signals`** (`autoload/globals/signals.gd`) — `safe_connect()`, `safe_disconnect()`, `was_interrupted()`, `get_timer()`
- **`Math`** (`autoload/globals/math.gd`) — Path utils, distance calculation, `die_roll()`
- **`NavigationManager`** (`autoload/managers/navigation_manager.gd`) — Pathfinding queries, nav mesh rebaking, obstacle management
- **`SaveManager`** — State persistence via guid-keyed db
- **`Highlighter`** — Visual feedback

### Actor System
All entities inherit from **`GameObject`** (`game/actors/base/game_object.gd`, extends `CharacterBody3D`).

**Component injection pattern:** Each component is an `@export` field on `GameObject`. In `_ready()`, a `GameObjectContext` is built and passed to each component via `setup(context)`. This gives components access to sibling components without tight coupling.

Key components (all in `game/actors/components/game_object/`):
- **`TurnAgent`** — turn participation, initiative, movement distance tracking
- **`AbilityCaster`** — executes abilities; maintains cache from equipment/inventory
- **`Navigator`** — wraps `NavigationAgent3D`; `move_to_point()`, `look_at_point()`, `interrupt()`
- **`Health`** — damage/healing, death events, save/load
- **`Inventory`** — stores items; `get_consumable_abilities()`
- **`EquipmentManager`** — equipment slots (HELMET, WEAPON, GLOVES, ARMOR, BOOTS); provides abilities
- **`Behavior`** — AI decision-making during NPC turns
- **`Animator`** — async animation support: `one_shot_await("AnimName")`

### Turn-Based Combat
**`TurnManager`** (`game/combat/managers/turn_manager.gd`) orchestrates combat:
1. `start_encounter()` — collects nodes in `"turn_taker"` group, sorts by initiative, rebakes nav
2. `trigger_current_actor()` — calls current actor's `act()`
3. `current_actor_did_action()` — advances turn, rebakes nav (without current actor's obstacle)
4. Encounter ends when only one faction remains

Encounter ends naturally; player input is routed through `PlayerController` → character's ability/movement methods.

### Ability System
- **`Ability`** resource — defines projectile, effects, modifiers
- **Registry pattern:** `ability_registry.tres` maps string IDs → Ability resources; accessed via `ABILITIES.get_uid(id)` / `ABILITIES.load_entry(id)`
- **`ActionEffect`** base class → `DamageEffect`, healing effects, etc.
- **Modifier system** — modifies effect stats (`DIE`, `ROLL`, `ADDEND`, `MULTIPLIER`)
- **`Projectile`** — runtime instance traveling caster → target; `projectile_registry.tres` lists types

### Inventory & Items
- `ItemData` resource — base item definition
- `EquipableData extends ItemData` — specifies slot, provides abilities when equipped
- Consumables (e.g., health kit) — one-time use, provide consumable abilities

### Input Flow
1. Player clicks world position (with optional ability selected)
2. `PlayerController` routes to current character's `_on_player_world_click()`
3. If ability selected → cast if valid; else → move or pick up item

### Save/Load Pattern
Objects implement `get_save_data() → Dictionary` and `load_save_data(data: Dictionary)`. `SaveManager` identifies objects by `guid` (StringName on `GameObject`).

### Tests
- Framework: GUT (config: `test/gutconf.json`)
- Test files: `test/unit/test_*.gd`, `test/integration/test_*.gd`
- Pattern: `test_*.gd`

### Code Organization
The project uses a hybrid structure:
- `game/actors/components/game_object/` — components that require a `GameObject` host (grouped by domain: `combat/`, `navigation/`, `inventory/`, `animation/`, `character_sheet/`)
- `game/combat/abilities/` — ability domain (not host-specific)
- `game/actors/player/` and `game/actors/guard/` — actor-type-specific scenes/scripts
- `game/world/` — level scenes, camera, world controllers
- `ui/combat/` — combat UI (action bar, CombatGUI)
