# Groundblaster Idle --- Technical Design Document

**Version:** 0.2 (Tunnel Map, biomes and depth scaling added)\
**Date:** 4 December 2026\
**Engine target:** Godot 4.x\
**Language:** GDScript\
**Status:** Proposed architecture --- inspect existing project before
implementation

------------------------------------------------------------------------

## 1. Purpose

This document describes a maintainable technical foundation for
Groundblaster Idle, a 2D side-view idle mining RPG.

It is written for Claude-assisted development. Claude must follow the
inspection and approval workflow below. It must not assume that the
existing 3D project can be converted safely without reviewing its actual
files.

## 2. Project strategy: preserve 3D, build 2D separately

The existing Groundblaster 3D project is a valuable source of reusable
gameplay logic and design data. It must remain intact.

### Recommended layout

``` text
Projects/
├── Groundblaster-3D/
│   └── project.godot
└── Groundblaster-2D/
    └── project.godot
```

Prefer separate Git repositories for the two Godot projects. A monorepo
is possible, but only if both projects have clearly isolated project
files, imports, assets and build instructions.

### Do not

-   Convert the existing 3D scenes in place.
-   Delete or rename existing 3D files as part of 2D work.
-   Bulk-copy the entire old project into the new one.
-   Assume every old script is reusable because it is written in
    GDScript.
-   Change the old project architecture without explicit approval.

### Reuse candidates

Potentially reusable after inspection: - Stat definitions and modifier
calculations. - Item data and item generation. - Rarity and affix
rolls. - Loot table logic. - XP curves and level progression. - Talent
and passive data. - Save schema concepts and profile data. - Balance
resources.

Likely to be rewritten: - Player controller and movement. - Enemy scenes
and AI presentation. - Combat flow and attack presentation. - Camera and
world generation. - 3D physics and hitboxes. - UI scenes and
navigation. - Particle and lighting effects. - Hub navigation and 3D
interaction.

------------------------------------------------------------------------

## 3. Mandatory Claude workflow

### Phase A --- inspect before coding

Before making changes, Claude must: 1. Confirm the actual Godot version
from the project. 2. Read the existing project structure. 3. Identify
autoloads, main scenes and important scene dependencies. 4. Locate item,
stat, modifier, loot, talent, passive, XP and save systems. 5. Identify
code coupled to `Node3D`, `CharacterBody3D`, `PhysicsServer3D`, 3D
resources, camera nodes or 3D-only APIs. 6. Identify existing tests,
debug tools and project conventions. 7. Report reusable, adaptable and
rewrite-required components.

Deliver an inventory table:

  ------------------------------------------------------------------------------------
  System            Existing files Reuse status          Required       Risk
                                                         changes        
  ----------------- -------------- --------------------- -------------- --------------
  Stats/modifiers   To inspect     Reuse/adapt/rewrite   Explain        Low/Med/High

  Items             To inspect     Reuse/adapt/rewrite   Explain        Low/Med/High

  Loot              To inspect     Reuse/adapt/rewrite   Explain        Low/Med/High

  Talents           To inspect     Reuse/adapt/rewrite   Explain        Low/Med/High

  Saving            To inspect     Reuse/adapt/rewrite   Explain        Low/Med/High

  Combat            To inspect     Reuse/adapt/rewrite   Explain        Low/Med/High

  UI                To inspect     Reuse/adapt/rewrite   Explain        Low/Med/High
  ------------------------------------------------------------------------------------

### Phase B --- propose a migration plan

Claude must propose: - Which files can be copied unchanged. - Which need
refactoring. - Which must be rewritten. - Any data format changes. - Any
risks to the old project. - A test plan for migrated systems.

Wait for user approval before major architectural changes or bulk
migration.

### Phase C --- implement in small vertical slices

Each milestone should produce a playable build. Keep changes focused,
run the project and report: - Files created/changed. - What works. -
What remains incomplete. - Tests performed. - Known issues.

Do not implement every system in one large step.

------------------------------------------------------------------------

## 4. Proposed 2D project structure

This is a target structure, not a requirement to create every folder
immediately.

``` text
Groundblaster-2D/
├── project.godot
├── README.md
├── GAME_DESIGN.md
├── TECHNICAL_DESIGN.md
├── ASSET_GUIDE.md
│
├── scenes/
│   ├── main/
│   │   └── Main.tscn
│   ├── world/
│   │   ├── Shaft.tscn
│   │   ├── Block.tscn
│   │   └── LayerBackground.tscn
│   ├── miner/
│   │   └── Miner.tscn
│   ├── enemies/
│   │   ├── Enemy.tscn
│   │   └── Boss.tscn
│   └── ui/
│       ├── HUD.tscn
│       ├── panels/
│       └── components/
│
├── scripts/
│   ├── mining/
│   ├── combat/
│   ├── progression/
│   ├── items/
│   ├── inventory/
│   ├── economy/
│   ├── offline/
│   ├── save/
│   └── ui/
│
├── resources/
│   ├── blocks/
│   ├── layers/
│   ├── enemies/
│   ├── bosses/
│   ├── items/
│   ├── affixes/
│   ├── loot_tables/
│   ├── upgrades/
│   ├── talents/
│   └── balance/
│
├── autoload/
│   ├── GameState.gd
│   ├── SaveManager.gd
│   └── EventBus.gd
│
├── assets/
│   ├── sprites/
│   ├── tilesets/
│   ├── backgrounds/
│   ├── ui/
│   ├── particles/
│   └── audio/
│
└── tests/
    ├── mining/
    ├── combat/
    ├── loot/
    ├── progression/
    └── offline/
```

Avoid creating empty abstractions before they are needed. Keep the
structure understandable for a solo developer.

------------------------------------------------------------------------

## 5. Architecture principles

### 5.1 Separate simulation from presentation

The most important rule in this project:

**Game logic must work without scenes, animations, physics or
rendering.**

Examples: - `MiningSimulator` decides that a block has been broken. -
The shaft scene plays the block-break animation. - `CombatSimulator`
decides that an enemy has taken damage or died. - The enemy scene plays
the hit/death animation. - `OfflineSimulator` advances the same
mining/combat rules without instantiating visual scenes.

Do not make an animation signal the only way to award resources or
advance depth.

### 5.2 Data-driven design

Use custom `Resource` classes and `.tres` files for definitions that
designers may tune.

Good Resource candidates: - `BlockData` - `LayerData` - `EnemyData` -
`BossData` - `ItemData` - `AffixData` - `LootTableData` -
`UpgradeData` - `TalentNodeData`

Use stable string IDs for saved references. Do not rely on a Resource's
display name as its identity.

### 5.3 Derived stats

Keep base stats, additive modifiers, multiplicative modifiers and final
values clearly separated.

Suggested order: 1. Base stat. 2. Flat additions. 3. Additive percentage
bonuses. 4. Multiplicative bonuses. 5. Final clamps or caps, only where
required.

Document the order and use the same calculation in active and offline
simulation.

### 5.4 Signals and EventBus

Use direct signals for local scene communication. Use a small autoload
EventBus only for genuinely global events, such as: - Resource
changed. - Depth changed. - Level gained. - Item acquired. - Boss
unlocked. - Save completed.

Avoid turning EventBus into a hidden dependency for every function call.
Important state changes should have clear owners.

### 5.5 Dependency direction

-   UI reads state and requests actions through clear interfaces.
-   UI does not own mining/combat formulas.
-   Scenes present simulation results.
-   Data Resources define content, not runtime state.
-   SaveManager serialises state; it should not decide gameplay rules.

------------------------------------------------------------------------

## 6. Core runtime systems

### 6.1 GameState

Owns or coordinates current run state: - Current depth. - Current layer
ID. - Player level and XP. - Resource balances. - Equipped items and
inventory references. - Upgrade levels. - Talent allocations. - Boss
unlock/defeat state.

Avoid making GameState a giant class that implements every system. It
should coordinate state, not contain all business logic.

### 6.2 Mining

Suggested responsibilities: - `MiningService` or equivalent: applies
mining damage and resolves block completion. - `BlockData`: static block
definition. - `ShaftController`: controls the visible shaft and asks for
the next block. - `MiningPresenter`: plays animations and effects, if a
separate presenter is useful.

Runtime state for a block may include current health and generated drop
seed. Do not mutate shared `.tres` definitions for runtime health.

### 6.3 Combat

Suggested responsibilities: - `CombatService`: attack timing and damage
resolution. - `EnemyData`: static enemy stats and loot references. -
`CombatEncounter`: current enemy health, timers and encounter state. -
Enemy scene: visual representation only.

Use a clear state machine, for example: - MINING - ENCOUNTER_START -
COMBAT - REWARD - JUNCTION - BOSS_GATE - PAUSED

JUNCTION: a mode in the run's state machine (from Milestone 3 the
`RunSimulation` mode enum). The block queue fills only up to the next
Junction; the run waits for a route choice (player, planned route, or
the Route Preference after the timeout) and then continues, pausing
mining the same way combat does. Mining does not stop while the choice
bar is shown; the choice is needed only when the queue runs out.
Encounter frequency comes from data (from Milestone 3
`LayerData.encounter_interval_blocks`), so Traits such as Monster Den
can scale it at runtime.

Do not let UI animation state become the source of truth for game state.

### 6.4 Progression

Responsibilities: - XP awards. - XP threshold calculation. -
Level-ups. - Talent points. - Talent effect aggregation. - Upgrade
purchases and validation.

XP curve and costs must be data-driven or centralised in balance
resources.

### 6.5 Items and loot

Separate: - Item base definition. - Generated item instance. - Affix
definitions. - Loot table definition. - Loot roll service.

An item instance should store stable IDs and rolled values. It should
not depend on a scene node remaining alive.

### 6.6 Economy

All purchases should pass through a service that validates: -
Item/upgrade unlock requirements. - Available currencies. - Cost. -
Maximum upgrade level. - Transaction result.

Do not allow UI buttons to subtract resources directly.

------------------------------------------------------------------------

## 7. Resource/data model proposal

Illustrative GDScript only; adapt to the actual project conventions and
Godot version.

### BlockData

``` gdscript
class_name BlockData
extends Resource

@export var id: StringName
@export var display_name: String
@export var max_health: float = 10.0
@export var depth_value: float = 1.0
@export var loot_table_id: StringName
@export var sprite: Texture2D
```

### LayerData

``` gdscript
class_name LayerData
extends Resource

@export var id: StringName
@export var display_name: String
@export var start_depth: int
@export var end_depth: int
@export var block_pool: Array[BlockData]
@export var enemy_pool: Array[Resource]
@export var boss_id: StringName
@export var background: Texture2D
```

### ItemData

``` gdscript
class_name ItemData
extends Resource

@export var id: StringName
@export var display_name: String
@export_enum("pickaxe", "helmet", "chest", "boots", "ring") var slot: String
@export var base_stats: Dictionary
@export var allowed_affix_tags: Array[StringName]
@export var icon: Texture2D
```

These are starting examples, not final schemas. Prefer typed Resources
over loosely structured Dictionaries when the data model stabilises. Use
dictionaries for flexible stat maps only when validation is clear.

### Tunnel Map, biomes and depth scaling (GAME_DESIGN §5, §6)

New content Resources:

  ------------------------------------------------------------------------
  Resource             Main fields
  -------------------- ---------------------------------------------------
  `RouteTraitData`     `id`, `display_name`, `icon`, `block_weight_mult`
                       (per block tag), `block_health_mult`,
                       `encounter_rate_mult`, `reward_mult`,
                       `side_tunnel_chance`, `min_layer_index`

  `SideTunnelData`     `id`, `length_blocks`, `content_kind` (ore_nest,
                       chest, lone_enemy), `loot_table_id`, `enemy_id`

  `DepthScalingData`   per-metre health factor, per-metre reward factor,
                       target seconds per metre (tuning reference)

  `LayerData`          is the biome (one biome per layer). Adds
  (extended)           `lane_count` = 3, `segment_length_m` = 25,
                       `allowed_traits` + `trait_weights`,
                       `exclusive_resource_ids`, `rule_id`; ground block
                       weights may shift with depth inside the layer
  ------------------------------------------------------------------------

Built in Milestone 4a (tempo):

-   `DepthScalingData` (`resources/balance/depth_scaling.tres`):
    `health_growth_per_m`, `reward_growth_per_m`, `scaled_resource_ids`
    (gold only), `target_seconds_per_m`. `BlockSelector` holds it;
    `BlockState` stores its own depth-scaled `max_health`; `MiningRun`
    scales drops (seeded rounding) before they reach the wallet.
-   `LayerData.block_weights_bottom`: the mix shifts linearly from
    `block_weights` (top) to these weights (last metre).
-   `BlockData.tags` (`ground`, `ore`) for Traits such as Rich Vein.
-   `UpgradeData.effect_compounds` (each level x(1 + effect)),
    `milestone_every` + `milestone_multiplier` (x2 every 10 levels),
    `modifiers_for_level(level) -> Array[StatModifier]`.
-   `UpgradeCostData.end_level`: a cost line can stop at a level, so
    early levels cost Surface resources and later ones Stone.
-   `ToolLookData` (`resources/balance/pickaxe_look.tres`,
    `weapon_look.tres`): look per tier of the pickaxe (digging) and the
    weapon (fighting); tier = upgrade level / `levels_per_tier` until
    gear exists (M5). Weapon Forging (+15% Damage per level; Roots,
    Iron, then Silver) is the first combat upgrade; the miner swaps to
    the blade during fights.
-   `PaceMeter`: metres per minute over a sliding window (HUD, soak).
    The soak test prints seconds per metre per 10 m band and fails when
    a band inside the authored layers is under 1 or over 15 s/m.

Runtime classes (not Resources, no scene dependencies):

-   `LayerMap`: the grid of one layer; per cell a biome id, Trait id and
    optional Side Tunnel id.
-   `LayerMapGenerator`: `generate(layer, seed) -> LayerMap`. Rules:
    neighbouring cells never identical, at least one Calm Passage per
    row. Same seed, same map.
-   `RouteState`: map seed per layer, current lane and row, route taken.
    Lives in `MineState`.
-   `RoutePolicy` and `RouteChooser`: the Route Preference and a pure
    choice function `(map, position, policy, lantern_range) -> lane`.
    No randomness, no clock; ties keep the current lane.
-   `SegmentBlockSelector`: replaces the per-layer pick in
    `BlockSelector` with a per-section pick (layer mix x Trait
    multipliers x depth scaling).

Built in Milestone 4b: `RouteTraitData` (`resources/traits/`),
`LayerData` map fields (`lane_count`, `segment_length_m`,
`allowed_traits`, `trait_weights`), `scripts/route/` (`LayerMap`,
`LayerMapGenerator`, `RoutePolicy`, `RouteChooser`, `RouteState`,
`TunnelNavigator`). `TunnelNavigator` replaces the planned
`SegmentBlockSelector`: `BlockSelector.pick_block` takes the section's
Trait. `MiningRun` fills its queue only up to the next Junction; when it
runs out there, `RunSimulation` enters JUNCTION, takes the planned lane
or the Route Preference's lane, and resumes. Save version 3 adds
`route` (v2 saves migrate to an empty route: a fresh pass and world seed).

Built in Milestone 4c: `MiningRun.seconds_to_junction()` (hits left in
the queue at current stats) drives `RunSimulation.choice_open()` (10 s
window); `choose_lane()` plans the lane. A lane change queues
`LayerData.lane_change_blocks` (2) sideways blocks that give no depth.
`JunctionBar` (HUD, arrow keys or buttons) and `ShaftView._draw_route`
(chamber, openings, Trait-coloured route signs, section-tinted shaft
edges) only read the simulation.

Built in Milestone 4d: stat `lantern_range` (rows lit ahead, base 1)
from the Lantern upgrade (`resources/upgrades/lantern.tres`, Roots then
Silver, max 3) sets `TunnelNavigator.lookahead_rows`. `MapPanel` (key M,
nav button) draws the grid, lit rows, route taken and the next choice;
clicking the next row plans the lane; it also edits the Route Preference
(cycle the first Trait, Avoid Unstable Tunnels).

Built in Milestone 4e (biomes as levels): `RunSimulation.pass_cap()`
sets `MiningRun.depth_cap` to the biome's bottom when its gate is
closed, "Stay in this biome" (`RoutePolicy.stay_in_biome`, saved in the
route policy) is on, or no deeper biome exists; otherwise INF and the
miner digs on into the next biome. At the cap `MiningRun` stops
(`at_bottom()`), and `RunSimulation` starts a new pass from the biome's
top (`TunnelNavigator.start_pass`, a fresh seeded map). `pass_started`
carries a `PassReason` (ENTERED, GATE_CLOSED, STAYED, TRAVELLED,
LAST_BIOME). `unlocked_layers()`, `travel_to(layer)` (Map panel biome
buttons). The boss can be challenged anywhere in its biome once its gate
has been reached (`max_depth`). Saves past the deepest unlocked biome
land at its bottom and start a new pass. Stone Depths has its boss, the
Stone Warden (gate at 200 m). The soak test measures pace on new ground
only (repeat passes are meant to be fast).


engine versions. Save the unlocked
biomes, the current biome and pass number, and the route taken; never
the whole map. Travelling to another biome sets the depth to that
layer's start and starts a new pass.

### Generated item instance

Store: - Unique instance ID. - Base item ID. - Rolled rarity. - Rolled
affix IDs and values. - Item level / drop tier. - Seed if reproducible
generation is useful.

Do not store redundant derived stats if they can be recalculated
reliably from base item and affixes.

------------------------------------------------------------------------

## 8. Mining formulas and timing

### Active mining

A simple model:

`damage_per_hit = final_dig_power * critical_multiplier_if_critical`

`time_between_hits = 1.0 / final_dig_hits_per_second`

Resolve mining through a timer or simulation tick. Keep visual animation
timing loosely coupled.

### Offline mining

Use the same underlying formula. For large time spans, use mathematical
batching where possible rather than simulating every frame.

Potential approach: 1. Determine expected block break time. 2. Determine
how many blocks can be completed in elapsed time. 3. Process block types
and drops in batches. 4. Stop at encounter or boss gates. 5. Apply
bounded random rolls or seeded batch rolls. 6. Return a structured
summary.

Do not make offline simulation a separate, more generous game mode.

------------------------------------------------------------------------

## 9. Offline simulation design

### Inputs

-   Elapsed seconds after applying cap.
-   Current player snapshot.
-   Current layer and depth.
-   Equipment and derived stats.
-   Upgrade and talent effects.
-   Encounter progression state.
-   Random seed / deterministic random source.
-   Tunnel Map seeds, current route position and the Route Preference.

### Outputs

-   New player snapshot.
-   Depth gained.
-   Resources gained.
-   XP gained.
-   Items generated.
-   Enemies defeated.
-   Stop reason.
-   Simulation duration.

### Safety and performance

-   Clamp negative elapsed time to zero.
-   Apply a maximum offline duration.
-   Protect against invalid or missing timestamps.
-   Use a maximum number of simulation events per load.
-   Do not bypass boss gates.
-   Do not advance through enemies that cannot be defeated.
-   Handle save corruption with a safe fallback.
-   Test very large elapsed times.

### Determinism

Use a seeded random number generator or injectable random source in
tests. This makes bugs reproducible and helps compare active and offline
calculations.

------------------------------------------------------------------------

## 10. Save system

### Save principles

-   Version the save format.
-   Save stable IDs, not scene paths as identity.
-   Save item instances and rolled affixes.
-   Save timestamp in a consistent format (Unix time is suitable).
-   Validate loaded values.
-   Keep a backup or previous valid save where practical.
-   Do not save transient animation state.

### Save data categories

-   Save version.
-   Last saved timestamp.
-   Depth and layer progress.
-   Player level and XP.
-   Resources.
-   Inventory and equipment.
-   Upgrade levels.
-   Talent allocations.
-   Boss unlock/defeat state.
-   Current biome, pass number and route taken; unlocked biomes; Route
    Preference (including "Stay in this biome").
-   Settings.

### Migration

When save schema changes: - Add a version number. - Write explicit
migration steps. - Never silently reinterpret old fields. - Test loading
a previous-version save.

------------------------------------------------------------------------

## 11. UI architecture

Use a main scene with a persistent HUD and panels that open/close over
the shaft.

Suggested panel components: - GearPanel. - TalentsPanel. -
UpgradesPanel. - WorkshopPanel. - MapPanel. - OfflineSummaryPanel. -
BossPanel.

UI rules: - UI requests actions from services/controllers. - UI reads
state through clear signals or state accessors. - UI does not calculate
item stats or upgrade costs. - Tooltips explain stats and affixes. -
Panels should not pause idle simulation unless the design explicitly
requires it. - Ensure UI scaling and minimum window size are tested.

------------------------------------------------------------------------

## 12. Debug and development tools

Create a development-only debug panel early.

Useful controls: - Set depth. - Add gold and ores. - Set player level. -
Add XP. - Generate item by slot and rarity. - Spawn regular enemy. -
Unlock/start boss. - Set Dig Power and Dig Speed. - Simulate 1 minute /
1 hour / 8 hours offline. - Reset local save.

Debug tools must be disabled or inaccessible in release builds. They
must not be required for normal gameplay.

------------------------------------------------------------------------

## 13. Testing strategy

Test pure logic independently of scenes wherever possible.

### Mining tests

-   Block health decreases correctly.
-   Block breaks at zero health.
-   Exactly one drop resolution occurs per block.
-   Depth increments correctly.
-   Dig Speed and Dig Power have distinct effects.

### Combat tests

-   Attack timers resolve correctly.
-   Armour and damage calculations are consistent.
-   Enemy death awards rewards exactly once.
-   Mining resumes after combat.
-   Unbeatable enemies block progress.

### Loot tests

-   Rarity probabilities sum to valid values.
-   Affix slot restrictions are enforced.
-   Generated item values are within configured ranges.
-   Item instances survive save/load.

### Progression tests

-   XP thresholds work at level boundaries.
-   Level-up points are awarded exactly once.
-   Talent modifiers affect the correct stat.
-   Upgrade costs and purchases are validated.

### Offline tests

-   Zero elapsed time grants no progress.
-   Negative elapsed time is handled safely.
-   Offline cap is applied.
-   Boss gates stop progress.
-   Results are reproducible with a fixed seed.
-   Offline route choices at Junctions match the active-play chooser.

### Tunnel Map tests

-   The same seed generates the same map; different layers differ.
-   Generator rules hold (no identical neighbours, a Calm Passage per
    row).
-   The chooser is deterministic and respects Lantern range and
    switches.
-   Block mix per section matches biome x Trait weights.
-   Route state survives save/load; an older save migrates to a valid
    position.
-   Soak test crosses several Junctions and keeps pace near the target.
-   Offline and active formulas agree.

------------------------------------------------------------------------

## 14. Performance and scalability

The game is idle and mostly deterministic. It should not need hundreds
of active scene nodes to represent thousands of metres.

-   Keep only the visible shaft blocks instantiated.
-   Reuse or recycle visual block nodes if necessary.
-   Do not instantiate every historical block.
-   Keep loot and combat simulation data separate from visual scenes.
-   Batch offline progression.
-   Avoid per-frame polling for systems that can use timers or events.
-   Profile before optimising.

------------------------------------------------------------------------

## 15. Godot-specific implementation guidance

-   Confirm exact Godot 4.x version before using APIs.
-   Use `CharacterBody2D`, `Area2D`, `Sprite2D`, `AnimatedSprite2D`,
    `TileMapLayer` and other 2D nodes only where they are actually
    needed.
-   Use `Resource` for reusable data definitions.
-   Use `PackedScene` for visual entities.
-   Use signals for decoupled local events.
-   Keep autoloads few and purposeful.
-   Set pixel-art texture filtering to nearest where appropriate.
-   Avoid mixing 2D and 3D nodes in the new project's core scene tree.
-   Do not introduce a plugin or framework without explaining why it is
    needed.

------------------------------------------------------------------------

## 16. Claude coding rules

Claude must:

1.  Inspect before editing.
2.  Ask before major architectural changes.
3.  Work in small, testable milestones.
4.  Avoid rewriting working systems without evidence.
5.  Keep simulation independent from presentation.
6.  Use typed GDScript and clear naming.
7.  Prefer small classes with one responsibility.
8.  Avoid giant manager scripts.
9.  Keep balance values out of UI and avoid scattered magic numbers.
10. Use Resources for content definitions.
11. Add tests for formulas and progression boundaries.
12. Run the project after scene or script changes when possible.
13. Report exact files changed and any untested assumptions.
14. Never claim a feature is complete if it is only a placeholder.
15. Preserve the 3D project unchanged.

### Definition of done for a milestone

A milestone is complete only when: - The requested behaviour works in
the running game. - No new parse errors are present. - Relevant logic
tests pass, or manual test steps are documented. - Save/load works if
the milestone touches persistent data. - The user can play the result. -
Remaining limitations are clearly listed.

------------------------------------------------------------------------

## 17. First implementation task for Claude

Before creating the 2D game systems, ask Claude to perform an
inspection-only task:

> Inspect the existing Groundblaster 3D Godot project. Do not modify any
> files. Identify the Godot version, project structure, autoloads, main
> scenes, and the implementations of stats/modifiers, items, item
> generation, rarity, affixes, loot tables, XP/leveling, talents,
> passives and saving. For each system, list the relevant files,
> dependencies on 3D nodes or presentation, and whether it can be reused
> unchanged, adapted or rewritten. Then propose a safe migration plan
> for a separate Groundblaster 2D project. Do not implement the
> migration until I approve the plan.

After reviewing that report, start Milestone 1 from the Game Design
Document.
