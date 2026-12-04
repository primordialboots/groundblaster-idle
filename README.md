# Groundblaster Idle (2D)

A 2D side-view idle mining RPG built in **Godot 4.7** (GDScript, GL Compatibility renderer).
Design documents live in [`docs/`](docs/) and are the source of truth.

## Status

- Milestone 1 (shaft prototype): the miner digs automatically, breaks Dirt,
  Copper Ore and Iron Ore blocks, collects Gold, Copper and Iron, and depth increases.
- Milestone 2 (mining progression): Dig Power and Dig Speed upgrades with
  data-driven costs, an Upgrades panel (**U**), and saving (autosave every 30 s,
  on purchase and on quit).
- Milestone 3 (combat): a Cave Slime interrupts mining every few metres and is
  fought automatically; XP and level-ups; the Burrowing Golem guards the gate at
  100 m and you choose when to fight it; beating it opens the Stone Depths.
  Losing a fight costs nothing: the miner recovers for a few seconds.
  Placeholder art only.

Saves live in Godot's `user://save.json` (with a `.bak` of the previous save).

## Running

1. Open the folder in Godot 4.7.x (Project Manager > Import > `project.godot`).
2. Press F5. The main scene is `scenes/main/Main.tscn`.
3. Press **U** for upgrades and **F3** for the debug panel (debug builds only):
   add resources, set depth, change base Dig Power / Dig Speed, speed up time,
   save now or reset the save.

## Tests

Logic tests (no scenes, no plugins):

```sh
godot --headless --path . --import          # first time only, registers class names
godot --headless --path . -s tests/run_tests.gd
```

Unattended soak test (simulates 30 minutes in a few seconds):

```sh
godot --headless --path . --fixed-fps 60 res://tests/soak/SoakTest.tscn
```

Both exit with code 0 on success.

## Layout

| Path | Contents |
| --- | --- |
| `autoload/` | `EventBus` (global events), `GameState` (current run state), `SaveManager` (save/load/autosave) |
| `scripts/data/` | Resource classes for content: blocks, layers, loot, resources, base stats |
| `scripts/mining/` | Pure mining rules: `MiningService`, `MiningRun`, `BlockSelector`, `BlockState` |
| `scripts/stats/` | Miner stats, stat modifiers and the single stat formula (`StatCalculator`) |
| `scripts/progression/` | `UpgradeService` (purchases, upgrade modifiers) and `XpService` (XP, level-ups) |
| `scripts/combat/` | Pure combat rules: `CombatService` (damage, armor, difficulty preview), `CombatEncounter` (timers, life) |
| `scripts/run/` | `RunSimulation`: the run state machine (mining, combat, recovering, boss gate) |
| `scripts/save/` | Versioned save schema, migrations and file I/O |
| `scripts/economy/`, `scripts/state/`, `scripts/util/` | Wallet, run state, seeded RNG |
| `scenes/` | Presentation only: main, shaft, miner, effects, HUD, debug panel |
| `resources/` | `.tres` content: tune values here, not in code |
| `tests/` | Headless logic tests and the soak test |

Rule of thumb: simulation code never depends on scenes or animation; scenes only
present what the simulation decided (TECHNICAL_DESIGN §5.1).

## Conventions

- Dig Speed is expressed as **hits per second** (`dig_hits_per_second`).
- Stat order: `(base + flat) * (1 + sum of %) * product of multipliers` (TECHNICAL_DESIGN §5.3).
- Armor: `damage_taken = damage * K / (K + armor)`, K = 100 (`resources/balance/combat_balance.tres`).
- Time advances in fixed 0.05 s simulation steps; animations only follow the simulation.
- Upgrade cost per line: `round(base_amount * growth ^ (level - start_level))`, set in `resources/upgrades/*.tres`.
- Pixel-art world space is 640x360, shown at an integer x3 scale; UI is at native 1920x1080.
- Content ids (`id` fields) are stable string ids and match the `.tres` file name.
