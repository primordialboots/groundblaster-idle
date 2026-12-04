# Groundblaster Idle (2D)

A 2D side-view idle mining RPG built in **Godot 4.7** (GDScript, GL Compatibility renderer).
Design documents live in [`docs/`](docs/) and are the source of truth.

## Status

Milestone 1 (shaft prototype): the miner digs automatically, breaks Dirt,
Copper Ore and Iron Ore blocks, collects Gold, Copper and Iron, and depth
increases. Placeholder art only. No saving yet (planned for the start of Milestone 2).

## Running

1. Open the folder in Godot 4.7.x (Project Manager > Import > `project.godot`).
2. Press F5. The main scene is `scenes/main/Main.tscn`.
3. Press **F3** for the debug panel (debug builds only): add resources, set depth,
   change Dig Power / Dig Speed, and speed up time.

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
| `autoload/` | `EventBus` (global events), `GameState` (current run state) |
| `scripts/data/` | Resource classes for content: blocks, layers, loot, resources, base stats |
| `scripts/mining/` | Pure mining rules: `MiningService`, `MiningRun`, `BlockSelector`, `BlockState` |
| `scripts/stats/`, `scripts/economy/`, `scripts/state/`, `scripts/util/` | Miner stats, wallet, run state, seeded RNG |
| `scenes/` | Presentation only: main, shaft, miner, effects, HUD, debug panel |
| `resources/` | `.tres` content: tune values here, not in code |
| `tests/` | Headless logic tests and the soak test |

Rule of thumb: simulation code never depends on scenes or animation; scenes only
present what the simulation decided (TECHNICAL_DESIGN §5.1).

## Conventions

- Dig Speed is expressed as **hits per second** (`dig_hits_per_second`).
- Pixel-art world space is 640x360, shown at an integer x3 scale; UI is at native 1920x1080.
- Content ids (`id` fields) are stable string ids and match the `.tres` file name.
