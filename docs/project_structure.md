# Project Structure Draft

This document proposes a target folder structure for this repository.

The main design goal is not "feature-first at all costs". For this project, the more important rule is:

Attachable components should stay visibly attached to the kind of actor they require.

That matters because many of the current scripts are not generic systems. They only work when attached to a `GameObject` or `Character`, and the folder structure should make that dependency obvious.

## The Core Problem

The current repository mixes several organizational styles at once:

- `scripts/` contains runtime systems and actor code
- `scenes/` contains level scenes and actor-specific logic
- `gui/` contains UI scenes and scripts
- `assets/components/` contains attachable gameplay code
- `assets/actions/` and `assets/items/` contain gameplay data and logic
- `assets/` also contains real art assets

That creates two different kinds of confusion:

1. Domain ownership is unclear.
   For example, combat logic is split across `scripts/`, `assets/components/`, and character scene folders.
2. Host ownership is unclear.
   A script like `turn_agent.gd` or `ability_caster.gd` is not just "combat code". It is a component with a required host shape.

The first draft over-corrected toward domain folders. That works well for pure systems, but it obscures the second problem, which is important in this codebase.

## Recommendation

Use a hybrid structure:

- organize pure runtime systems by domain
- organize attachable scripts by host type
- keep actor-specific code with the actor
- keep UI separate from gameplay
- keep art separate from code

This gives you both of the relationships you care about:

- what gameplay area a file belongs to
- what kind of node it can be attached to

## Top-Level Structure

```text
res://
  autoload/
  game/
  ui/
  art/
  debug/
  tests/
  docs/
```

## Detailed Target Structure

```text
res://
  autoload/
    globals/
      globals.gd
      signals.gd
    services/
      navigation_manager.gd
      save_manager.gd

  game/
    actors/
      base/
        game_object.gd
        character.gd

      components/
        game_object/
          combat/
            turn_agent.gd
          navigation/
            navigator.gd
          stats/
            health.gd

        character/
          combat/
            ability_caster.gd
            ability_entry.gd
            behavior.gd
          inventory/
            inventory.gd
            equipment_manager.gd
          animation/
            animator.gd
            character_rig.gd

      player/
        player_character.tscn

      guard/
        guard.tscn
        guard.gd
        guard_behavior.gd
        vision_area.gd

    combat/
      systems/
        turn_manager.gd
      abilities/
        ability.gd
        effects/
          action_effect.gd
          damage_effect.gd
        projectiles/
          projectile.gd
          projectile.tscn
          projectile_data.gd
        data/
          attack.tres
          bullet.tres

    inventory/
      items/
        item.gd
        item_data.gd
        equipable_data.gd
        resource_with_uuid.gd
      weapons/
        rifle.tscn
        rifle_data.tres

    navigation/
      sampling/
        mesh_sampler.gd

    world/
      levels/
        world.tscn
        world.gd
      player_controller/
        player_controller.gd
      camera/
        camera_controller.gd

    shared/
      async/
        awaiter.gd

  ui/
    combat/
      combat_gui.tscn
      combat_gui.gd
      action_bar.gd
      enemy_gui.gd
      turn_gui.gd
    inventory/
      inventory_card/
      drag_and_drop/
    common/
      action_button/
      close_button/
      draggable/
      drag_slot/
      progress_bar/

  art/
    icons/
    materials/
      guides/
    models/
      characters/
    shaders/
    textures/

  debug/
    debug_point/
    curve_renderer/

  tests/
    unit/
    integration/

  docs/
    project_structure.md
```

## Why This Fits This Project Better

### 1. Host-specific components stay explicit

This is the main correction to the previous draft.

Files like these are components, not just domain files:

- `turn_agent.gd`
- `navigator.gd`
- `health.gd`
- `ability_caster.gd`
- `behavior.gd`
- `inventory.gd`
- `equipment_manager.gd`
- `animator.gd`

They should not be scattered into domain folders if that hides what they attach to.

Instead, group them under:

- `game/actors/components/game_object/`
- `game/actors/components/character/`

That immediately answers:

- Can this be attached to any node?
- Does it expect a `GameObject`-style owner?
- Does it rely on `Character`-level fields and sibling components?

This matches your current code much better than a pure feature-first layout.

### 2. Pure systems still live by domain

Some files are not actor components. They are domain systems.

Examples:

- `turn_manager.gd`
- ability resource types
- effect resources
- projectile runtime and projectile data
- navigation sampling helpers

These belong in domain folders because their primary relationship is to the system they support, not to a host actor.

That is why `turn_manager.gd` belongs under `game/combat/systems/`, not under actor components.

### 3. Actor-specific logic stays with the actor

If a script only exists for a specific actor, keep it with that actor.

For example, the guard slice should stay local:

- `guard.tscn`
- `guard.gd`
- `guard_behavior.gd`
- `vision_area.gd`

Even though `guard_behavior.gd` is behavior-related, it is not a generic reusable character behavior yet. It is specific to the guard.

That means it is better placed under `game/actors/guard/` than under a generic global behavior folder.

### 4. UI remains separate

UI should not be grouped with gameplay components.

Keep it under `ui/`, with subfolders by UI domain:

- `ui/combat/`
- `ui/inventory/`
- `ui/common/`

This keeps presentation separate from simulation and prevents the codebase from growing a hidden controller layer inside scene setup code.

### 5. Art becomes truly non-code

The current `assets/` folder mixes art with gameplay logic.

That makes it harder to know whether a directory is:

- safe to reorganize as content
- part of gameplay structure
- owned by systems code

Under this proposal:

- `art/` is for visual and imported content
- gameplay code does not live in `art/`

That gives much cleaner ownership.

## The Structural Rule Set

Use these rules when deciding where a file goes.

### Rule 1: If it must be attached to a host actor, organize by host type

Examples:

- `GameObject` components go under `game/actors/components/game_object/`
- `Character` components go under `game/actors/components/character/`

This is the most important rule for your current architecture.

### Rule 2: If it is a pure runtime system, organize by domain

Examples:

- combat systems
- ability data types
- projectile logic
- navigation sampling helpers

### Rule 3: If it is specific to one actor type, keep it with that actor

Examples:

- guard scene and guard-only scripts
- future civilian or enemy-specific logic

### Rule 4: Keep UI in `ui/`, not in gameplay folders

Even if a widget is combat-related, it still belongs to UI.

### Rule 5: Keep visual content in `art/`, not in gameplay folders

This includes:

- icons
- materials
- shaders
- imported models
- textures

### Rule 6: Avoid broad catch-all folders

Avoid reintroducing:

- `scripts/`
- `assets/` for gameplay code
- `helpers/`
- `misc/`
- `shared/` without clear rules
- `components/` without a host distinction

## Host Categories For This Repo

Based on the current code, these are the host categories that matter.

### `game/actors/base/`

This contains the actor inheritance roots:

- `game_object.gd`
- `character.gd`

These define the contracts that many components depend on.

### `game/actors/components/game_object/`

Put components here if they assume a `GameObject`-level owner or equivalent actor body behavior.

Current likely fits:

- `turn_agent.gd`
- `navigator.gd`
- `health.gd`

These are close to actor movement, turn participation, and physical actor state.

### `game/actors/components/character/`

Put components here if they assume a richer character contract:

- faction
- attack ability
- inventory/equipment
- animation/casting hooks
- combat behavior

Current likely fits:

- `ability_caster.gd`
- `ability_entry.gd`
- `behavior.gd`
- `inventory.gd`
- `equipment_manager.gd`
- `animator.gd`
- `character_rig.gd`

This folder makes the hidden requirement explicit:

these components do not belong on arbitrary nodes.

## Mapping From The Current Repository

This is the migration map for the current structure.

### Current `scripts/`

Move by actual role:

- `scripts/world.gd` -> `game/world/levels/world.gd`
- `scripts/turn_manager.gd` -> `game/combat/systems/turn_manager.gd`
- `scripts/player.gd` -> `game/world/player_controller/player_controller.gd`
- `scripts/character.gd` -> `game/actors/base/character.gd`
- `scripts/mesh_sampler.gd` -> `game/navigation/sampling/mesh_sampler.gd`
- `scripts/awaiter.gd` -> `game/shared/async/awaiter.gd`
- `scripts/autoloads/*` -> `autoload/globals/` or `autoload/services/`

### Current `assets/components/`

Move by host type, not by generic "component" status:

- `assets/components/game_object/game_object.gd` -> `game/actors/base/game_object.gd`
- `assets/components/turn_agents/turn_agent.gd` -> `game/actors/components/game_object/combat/turn_agent.gd`
- `assets/components/navigator/navigator.gd` -> `game/actors/components/game_object/navigation/navigator.gd`
- `assets/components/health/health.gd` -> `game/actors/components/game_object/stats/health.gd`
- `assets/components/ability_caster/*` -> `game/actors/components/character/combat/`
- `assets/components/behavior/behavior.gd` -> `game/actors/components/character/combat/behavior.gd`
- `assets/components/inventory/inventory.gd` -> `game/actors/components/character/inventory/inventory.gd`
- `assets/components/equipment_manager/equipment_manager.gd` -> `game/actors/components/character/inventory/equipment_manager.gd`
- `assets/components/animator/animator.gd` -> `game/actors/components/character/animation/animator.gd`
- `assets/components/character_rig/character_rig.gd` -> `game/actors/components/character/animation/character_rig.gd`

### Current `assets/actions/`

These are combat-domain files, not actor components:

- `assets/actions/ability.gd` -> `game/combat/abilities/ability.gd`
- `assets/actions/effects/` -> `game/combat/abilities/effects/`
- `assets/actions/projectiles/` -> `game/combat/abilities/projectiles/`
- combat `.tres` files -> `game/combat/abilities/data/`

### Current `assets/items/`

These are inventory-domain files:

- `assets/items/item.gd` -> `game/inventory/items/item.gd`
- `assets/items/item_data.gd` -> `game/inventory/items/item_data.gd`
- `assets/items/equipable_data.gd` -> `game/inventory/items/equipable_data.gd`
- `assets/items/resource_with_uuid.gd` -> `game/inventory/items/resource_with_uuid.gd`
- `assets/items/weapons/` -> `game/inventory/weapons/`

### Current `scenes/characters/`

Move into actor folders:

- `scenes/characters/player/` -> `game/actors/player/`
- `scenes/characters/guard/` -> `game/actors/guard/`

### Current `scenes/world.tscn`

Move to:

- `game/world/levels/world.tscn`

### Current `gui/`

Move directly to `ui/`:

- `gui/combat/` -> `ui/combat/`
- `gui/inventory_card/` -> `ui/inventory/inventory_card/`
- `gui/draggable/`, `gui/drag_slot/`, `gui/action_button/`, `gui/close_button/`, `gui/extended_progess_bar/` -> `ui/common/`

While moving, rename typos:

- `extended_progess_bar` -> `progress_bar`

### Current visual content in `assets/`

Move visual content into `art/`:

- `assets/icons/` -> `art/icons/`
- `assets/materials/` -> `art/materials/`
- imported models and textures from character folders -> `art/models/characters/` and `art/textures/`

### Current debug helpers

Move debug-only tools to `debug/`:

- `assets/debug_point/` -> `debug/debug_point/`
- `assets/curve_renderer/` -> `debug/curve_renderer/`

If one of these becomes a real gameplay dependency later, move it back into `game/` with a clear owner.

## Migration Order

Do not migrate everything in one pass.

Use this order:

1. Create the new top-level folders.
2. Move documentation and tests.
3. Move autoloads into `autoload/`.
4. Move `gui/` into `ui/`.
5. Move base actor files into `game/actors/base/`.
6. Move actor components into host-specific component folders.
7. Move combat systems and combat data into `game/combat/`.
8. Move inventory data into `game/inventory/`.
9. Move actor-specific scenes into `game/actors/<actor_name>/`.
10. Move art-only content into `art/`.
11. Move debug-only helpers into `debug/`.
12. Delete old catch-all folders only after references are stable.

This order preserves the most important semantic distinction early:

base actor types, actor components, and pure systems stop being mixed together.

## Naming Notes

Keep naming consistent while migrating:

- use `tests/` instead of `test/`
- keep actor names singular: `guard`, `player`
- keep domain names singular where practical: `combat`, `inventory`, `navigation`
- keep host folders explicit: `game_object`, `character`

If a component later becomes truly reusable across host types, promote it intentionally. Do not assume that up front.

## Final Recommendation

The structure should expose both of these facts at the same time:

1. what gameplay domain a file belongs to
2. what kind of actor it can be attached to

For this codebase, that means a hybrid structure is the right choice.

Pure feature-first is too aggressive because it hides host contracts.
Pure component-first is too flat because it hides domain ownership.

The hybrid layout keeps both visible.
